
---

## CU 45.1 —— 主从集群版(同一份脚本,自动成为主机 / 从机 / 单机)

* 安装:每台电脑在 PowerShell 7 整块粘贴根目录的 `computer use`。
* 配对:主机输入 `/cluster init` 得到配对码;从机输入 `/cluster join <配对码>`;`/cluster nodes` 查看。
* 使用:只对主机下一个需求。直接点名也行:"在主机…,在从机…"——按规则立即分派,不额外调用 LLM;复杂、带依赖的需求由 DeepSeek 拆分。
* 命令:`/cluster` `/cluster who` `/cluster nodes` `/all` `/on <电脑名>` `/par` `/solo` `/test45`。`CU45=off` 完全等于 44.0。
* 没有配对码 = 单机 = 44.0 原样,不开任何网络端口。
* 详见 `cu45/README-CU45.md`。
