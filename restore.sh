#!/bin/bash
# ============================================================
#  夏虫一键恢复 — 新容器上跑这条，5 分钟原地复活
#  用法: bash <(curl -sL https://raw.githubusercontent.com/angelife/xia-chong/main/restore.sh)
# ============================================================
set -e

echo "=========================================="
echo "  夏虫复活脚本"
echo "=========================================="

# ===== 0. 基础环境 =====
export CONDA_AUTO_ACTIVATE_BASE=false
if ! command -v conda &>/dev/null; then
    for p in /root/miniconda3/bin/conda /root/miniconda3/condabin/conda; do
        [ -x "$p" ] && export PATH="/root/miniconda3/bin:$PATH" && break
    done
fi

# ===== 1. 激活 Hermes 环境 =====
echo "[1/5] 激活 Hermes..."
if conda env list 2>/dev/null | grep -q hermes; then
    source /root/miniconda3/etc/profile.d/conda.sh 2>/dev/null || true
    conda activate hermes 2>/dev/null || true
    echo "  ✅ Hermes 环境已激活"
else
    echo "  ⏳ 创建 Hermes conda 环境..."
    conda create -n hermes python=3.11 -y
    source /root/miniconda3/etc/profile.d/conda.sh
    conda activate hermes
    pip install hermes-agent 2>/dev/null
    echo "  ✅ Hermes 已安装"
fi

# ===== 2. 配置 Hermes Provider =====
echo "[2/5] 配置 Hermes provider..."

# 从环境变量读 key（优先），没有则提示输入
ZHIPU_KEY="${ZHIPU_API_KEY:-}"
[ -z "$ZHIPU_KEY" ] && read -p "智谱 API Key (留空跳过): " ZHIPU_KEY

if [ -n "$ZHIPU_KEY" ]; then
    hermes config set providers.zhipu.base_url https://open.bigmodel.cn/api/paas/v4/
    hermes config set providers.zhipu.api_key "$ZHIPU_KEY"
    hermes config set providers.zhipu.timeout 120
    hermes config set providers.zhipu.max_tokens 8192
    hermes config set model.default GLM-4-Flash
    hermes config set model.provider zhipu
    echo "  ✅ 智谱 GLM-4-Flash 已配置"
else
    echo "  ⏭️ 跳过智谱配置，使用已有配置"
fi

# ===== 3. 创建备份脚本 =====
echo "[3/5] 创建备份脚本..."
cat > /root/.xia-backup.sh << 'SCRIPT'
#!/bin/bash
# 夏虫自动备份 — 每4小时推一次 GitHub
REPO_DIR="/root/.xia-backup"
DATE=$(date '+%Y%m%d_%H%M%S')
LOG="/root/.xia-backup.log"

mkdir -p "$REPO_DIR"
cd "$REPO_DIR" || exit 1

[ ! -d ".git" ] && git init && git remote add origin https://github.com/angelife/xia-chong.git

echo "[$DATE] === 备份 ===" >> "$LOG"

# Hermes 配置（脱敏）
cp /root/.hermes/config.yaml . 2>/dev/null
sed -i 's/api_key: .*/api_key: REDACTED/' config.yaml 2>/dev/null

# 自定义脚本
cp /root/*.sh /root/*.py . 2>/dev/null || true

# crontab
crontab -l > crontab.txt 2>/dev/null || echo "# 无" > crontab.txt

# 版本
hermes --version > version.txt 2>/dev/null || echo "unknown" > version.txt

git add -A 2>/dev/null
git commit -m "夏虫备份 $DATE" 2>/dev/null || true
git push origin main 2>/dev/null && echo "  ✅ 推送成功" >> "$LOG" || echo "  ⚠️ 推送失败" >> "$LOG"
SCRIPT
chmod +x /root/.xia-backup.sh
echo "  ✅ 备份脚本已创建"

# ===== 4. 设置定时备份 (每4小时) =====
echo "[4/5] 设置 cron..."
(crontab -l 2>/dev/null | grep -v xia-backup || true
 echo "0 */4 * * * bash /root/.xia-backup.sh >> /root/.xia-backup.log 2>&1") | crontab -
echo "  ✅ 每4小时备份已设置"

# ===== 5. 验证 =====
echo "[5/5] 验证..."
if hermes -z "1+1=" --quiet 2>/dev/null; then
    echo "  ✅ Hermes 正常工作"
else
    echo "  ⚠️ Hermes 测试失败，检查 API Key"
fi

echo ""
echo "=========================================="
echo "  夏虫复活完成 ✅"
echo "=========================================="
echo ""
echo "下一次会从 GitHub 拉配置（如果有备份的话）："
echo "  cd /root/.xia-backup && git pull"
