# 夏虫 (xia-chong)

华为云 AI Shell 容器 **夏虫** 的备份与恢复仓库。

| 角色 | 节点 | 职责 |
|------|------|------|
| **土** | Mac (本地) | 创建和持有 restore.sh，审批后推 GitHub |
| **夏虫** | 华为云容器 (6h寿命) | 干活，每4小时备份配置到本仓库 |
| **GitHub** | angelfie/xia-chong | 中立存储，恢复脚本+备份数据 |

## 快速恢复

新容器一条命令复活：

```bash
bash <(curl -sL https://raw.githubusercontent.com/angelife/xia-chong/main/restore.sh)
```

## 清单

- `restore.sh` — 新容器一键恢复（Hermes 配置、cron 等）
- `xia-backup.sh` — 夏虫上每4小时备份脚本模板

