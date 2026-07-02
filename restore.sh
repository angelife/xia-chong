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
# 关闭 conda 自动激活（以免干扰）
export CONDA_AUTO_ACTIVATE_BASE=false
# 如果 conda 命令不可用，手动找
if ! command -v conda &>/dev/null; then
    for p in /root/miniconda3/bin/conda /root/miniconda3/condabin/conda; do
        [ -x "$p" ] && export PATH="/root/miniconda3/bin:$PATH" && break
    done
fi

# ===== 1. 激活 Hermes 环境 =====
echo "[1/5] 激活 Hermes..."
if conda env list 2>/dev/null | grep -q hermes; then
    source /root/miniconda3/etc/profile.d/conda.sh
    conda activate hermes
    echo "  ✅ Hermes 环境已激活"
else
    echo "  ⏳ 创建 Hermes conda 环境..."
    conda create -n hermes python=3.11 -y
    source /root/miniconda3/etc/profile.d/conda.sh
    conda activate hermes
    pip install hermes-agent
    echo "  ✅ Hermes 已安装"
fi

# ===== 2. 配置 Hermes Provider =====
echo "[2/5] 配置 Hermes provider..."

# 智谱（主 provider）
hermes config set providers.zhipu.base_url https://open.bigmodel.cn/api/paas/v4/
hermes config set providers.zhipu.api_key "61eb1fcded4a4d35bca7cd6b58e681f3.ES96EvmPJXfQSLaC"
hermes config set providers.zhipu.timeout 120
hermes config set providers.zhipu.max_tokens 8192
hermes config set model.default GLM-4-Flash
hermes config set model.provider zhipu
echo "  ✅ 智谱 GLM-4-Flash 已配置"

# 讯飞（ask 命令用）
echo "  ⏳ 配置讯飞 ask 命令..."
cat > /usr/local/bin/ask << 'ASKSCRIPT'
#!/bin/bash
# 调用讯飞星辰模型（免费额度）
MODEL="${1:-xop35qwen2b}"
shift 2>/dev/null || true
QUERY="$*"
if [ -z "$QUERY" ]; then
    read -r QUERY
fi
curl -s "https://maas-api.cn-huabei-1.xf-yun.com/v2/chat/completions" \
    -H "Authorization: Bearer 074bcc86c4939819c952862a180f1929:YTA4ZTczYjE4YTcxYzQ4NjExMmFjNzNh" \
    -d "{\"model\":\"$MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"$QUERY\"}]}" \
    | python3 -c "import sys,json; print(json.load(sys.stdin).get('choices',[{}])[0].get('message',{}).get('content',''))" 2>/dev/null
ASKSCRIPT
chmod +x /usr/local/bin/ask

# ===== 3. 创建备份脚本 =====
echo "[3/5] 创建备份脚本..."
cat > /root/.xia-backup.sh << 'SRIPT'
#!/bin/bash
# 夏虫自动备份 — 每4小时推一次 GitHub
# 由土同学负责推送到 GitHub 仓库
REPO_DIR="/root/.xia-backup"
DATE=$(date '+%Y%m%d_%H%M%S')
LOG="/root/.xia-backup.log"

mkdir -p "$REPO_DIR"
cd "$REPO_DIR" || exit 1

# 初始化仓库（首次）
[ ! -d ".git" ] && git init && git remote add origin https://github.com/angelife/xia-chong.git

echo "[$DATE] === 备份 ===" >> "$LOG"

# Hermes 配置（脱敏后推送，不要泄露 key）
cp /root/.hermes/config.yaml . 2>/dev/null
sed -i 's/api_key: .*/api_key: REDACTED/g' config.yaml 2>/dev/null

# 自定义脚本
cp /root/*.sh /root/*.py . 2>/dev/null || true

# 当前 crontab
crontab -l > crontab.txt 2>/dev/null || echo "# 无" > crontab.txt

# 版本信息
hermes --version > version.txt 2>/dev/null || echo "unknown" > version.txt

# 提交并推送
git add -A 2>/dev/null
git commit -m "夏虫备份 $DATE" 2>/dev/null || true
git push origin main 2>/dev/null && echo "推送成功" >> "$LOG" || echo "推送失败（网络问题）" >> "$LOG"
SRIPT
chmod +x /root/.xia-backup.sh

# ===== 4. 设置定时备份 (每4小时) =====
echo "[4/5] 设置 cron 定时备份..."
(crontab -l 2>/dev/null | grep -v xia-backup || true
 echo "0 */4 * * * bash /root/.xia-backup.sh >> /root/.xia-backup.log 2>&1") | crontab -
echo "  ✅ 每4小时备份已设置"

# ===== 5. 验证 =====
echo "[5/5] 验证 Hermes..."
echo "  Provider: $(hermes config get model.provider 2>/dev/null || echo zhipu)"
echo "  Model:    $(hermes config get model.default 2>/dev/null || echo GLM-4-Flash)"
if hermes -z "你好，一句话介绍你自己" --quiet 2>/dev/null; then
    echo "  ✅ Hermes 测试通过"
else
    echo "  ⚠️ Hermes 测试失败（可能是网络/API key 问题）"
    echo "     手动测试: conda activate hermes && hermes -z '你好'"
fi

echo ""
echo "=========================================="
echo "  夏虫复活完成 ✅"
echo "=========================================="
echo "用法:"
echo "  conda activate hermes"
echo "  hermes -z '问题'"
echo "  ask xop35qwen2b 你的问题"
echo ""
echo "备份每4小时自动推 GitHub"
