#!/bin/bash
# ============================================================
#  夏虫备份脚本 — 每 4 小时跑一次，推配置到 GitHub
#
#  用法: 放在 /root/.xia-backup.sh，cron 自动执行
#  手动: bash /root/.xia-backup.sh
#
#  恢复脚本: https://github.com/angelife/xia-chong
# ============================================================
REPO_DIR="/root/.xia-backup"
DATE=$(date '+%Y%m%d_%H%M%S')
LOG="/root/.xia-backup.log"

mkdir -p "$REPO_DIR"
cd "$REPO_DIR" || exit 1

# 首次使用需要初始化
if [ ! -d ".git" ]; then
    git init
    git remote add origin https://github.com/angelife/xia-chong.git
    echo "[$DATE] 首次初始化仓库" >> "$LOG"
fi

echo "[$DATE] === 夏虫备份 ===" >> "$LOG"

# 1. Hermes 配置（脱敏）
cp /root/.hermes/config.yaml . 2>/dev/null
sed -i 's/api_key: .*/api_key: REDACTED/' config.yaml 2>/dev/null

# 2. 自定义脚本
cp /root/*.sh /root/*.py . 2>/dev/null || true

# 3. 当前 crontab
crontab -l > crontab.txt 2>/dev/null || echo "# 无定时任务" > crontab.txt

# 4. 版本信息
{
    echo "备份时间: $DATE"
    echo "Hermes: $(hermes --version 2>/dev/null || echo 'unknown')"
    echo "系统: $(uname -a 2>/dev/null)"
} > info.txt

# 5. 提交并推送
git add -A 2>/dev/null
git commit -m "夏虫备份 $DATE" 2>/dev/null || true
git push origin main 2>/dev/null && echo "  ✅ 推送成功" >> "$LOG" || echo "  ⚠️ 推送失败" >> "$LOG"
