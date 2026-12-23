# ── Colab 第 1 个 Cell(运行时 → 更改运行时类型 → T4 GPU)──────────────────────────
# 从 GitHub 取最新的 colab 单元并在当前内核里运行(不要用 !python,否则 Colab Secrets 读不到)。
import urllib.request
_URL = "https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/colab"
_src = urllib.request.urlopen(urllib.request.Request(_URL, headers={"Cache-Control": "no-cache"}), timeout=60).read().decode("utf-8")
exec(compile(_src, "xingyi_colab", "exec"), {"__name__": "__main__"})
