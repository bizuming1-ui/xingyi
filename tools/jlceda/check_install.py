#!/usr/bin/env python3
"""星驿 CU 69.0 · 独立复核 (Python,只用标准库,只读)

Install-JlcEda.ps1 说“装好了”之后,用另一门语言、另一套代码再核对一遍,不信自己:
  * easyeda-api 必须有 references/_quick-reference.md,且里面能解析出 API 条目 (星驿引擎就是按这个格式读的)
  * easyeda-cli 必须有 SKILL.md,front-matter 的 name 要和目录名一致
  * 没有“多套一层”的嵌套目录 (官方 README 警告的常见错误)
  * 有 .xy-install.json 安装记录 (没有 = 手动安装,只提示,不算错)
  * 69.0:easyeda-cli 的官方探测脚本 scripts/detect-easyeda-cli.(ps1|sh) 在位 (缺了只提示,不算错);
         easyeda-api 的 API 条目数一并报告 (引擎的文档索引就是读它)

用法:  python3 tools/jlceda/check_install.py [--home DIR] [--json]
退出码: 0 全部通过   1 有缺失或损坏
"""
import argparse
import json
import os
import re
import sys

SKILLS = {
    "easyeda-api": "references/_quick-reference.md",
    "easyeda-cli": "SKILL.md",
}
ROOTS = [(".claude", "claude"), (".agents", "agents"), (".codex", "codex"), (".config/opencode", "opencode")]
API_LINE = re.compile(r"^- \*\*\w+\*\*: `(.+)`\s*$")
CLASS_LINE = re.compile(r"^## (\w+)\s*$")


def front_name(path):
    try:
        with open(path, encoding="utf-8") as f:
            head = f.read(4000)
    except OSError:
        return None
    m = re.match(r"^---\s*\n(.*?)\n---", head, re.S)
    if not m:
        return None
    n = re.search(r"^name:\s*(\S+)\s*$", m.group(1), re.M)
    return n.group(1) if n else None


def count_api_entries(path):
    """和引擎 EDA-DocIndex 相同的读法:`## 类名` 之后的 `- **方法**: `签名``"""
    n, cls = 0, ""
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            m = CLASS_LINE.match(line)
            if m:
                cls = m.group(1)
                continue
            if cls and API_LINE.match(line):
                n += 1
    return n


def check(home):
    rows = []
    for rel, rid in ROOTS:
        root = os.path.join(home, rel, "skills")
        if not os.path.isdir(os.path.join(home, rel)):
            continue
        for name, required in SKILLS.items():
            d = os.path.join(root, name)
            if not os.path.isdir(d):
                if rid in ("claude", "agents"):
                    rows.append(dict(skill=name, target=rid, state="missing", detail="目录不存在"))
                continue
            problems = []
            note = ""
            if not os.path.isfile(os.path.join(d, required)):
                nested = [x for x in os.listdir(d) if os.path.isfile(os.path.join(d, x, required))]
                problems.append("缺少 " + required + (" (多套了一层: " + nested[0] + "/)" if nested else ""))
            else:
                if name == "easyeda-api":
                    k = count_api_entries(os.path.join(d, required))
                    if k < 50:
                        problems.append("API 速查表只解析出 %d 条 (引擎需要 `## 类` + `- **方法**: `签名``)" % k)
                    else:
                        note = "API 条目 %d" % k
                else:
                    fn = front_name(os.path.join(d, "SKILL.md"))
                    if fn != name:
                        problems.append("SKILL.md 的 name=%r 与目录名 %r 不一致" % (fn, name))
                    sd = os.path.join(d, "scripts")
                    if not any(os.path.isfile(os.path.join(sd, x)) for x in ("detect-easyeda-cli.ps1", "detect-easyeda-cli.sh")):
                        note = "没有官方探测脚本 scripts/detect-easyeda-cli.* (不影响星驿,只影响别的 Agent)"
            marker = os.path.isfile(os.path.join(d, ".xy-install.json"))
            state = "broken" if problems else ("ok" if marker else "manual")
            rows.append(dict(skill=name, target=rid, state=state, detail="; ".join(problems) or (("安装记录在" if marker else "手动安装 (可用)") + (" · " + note if note else "")), path=d))
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--home", default=os.path.expanduser("~"))
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    rows = check(a.home)
    bad = [r for r in rows if r["state"] in ("missing", "broken")]
    have_api = any(r["skill"] == "easyeda-api" and r["state"] in ("ok", "manual") for r in rows)
    have_cli = any(r["skill"] == "easyeda-cli" and r["state"] in ("ok", "manual") for r in rows)
    if a.json:
        print(json.dumps(dict(ok=not bad and have_api and have_cli, rows=rows), ensure_ascii=False, indent=2))
    else:
        for r in rows:
            print("[%-7s] %-12s %-8s %s" % (r["state"], r["skill"], r["target"], r["detail"]))
        print("结论:", "通过" if (not bad and have_api and have_cli) else "未通过")
    return 0 if (not bad and have_api and have_cli) else 1


if __name__ == "__main__":
    sys.exit(main())
