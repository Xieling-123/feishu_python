#!/bin/bash
set -e

# =================================================================
# 🛸 第零步：强制自动寻路（解决路径迷路问题）
# =================================================================
# 无论你在哪里运行，强制切到你的项目目录（完美兼容空格和中文）
cd "/mnt/c/Users/20503/Downloads/新建文件夹 (2)"
echo "📂 已自动切换到项目目录: $(pwd)"

# 检查并自动安装 rsync
if ! command -v rsync &> /dev/null; then
    echo "⏳ 未检测到 rsync，正在自动安装 (需要输入本机WSL密码)..."
    sudo apt update && sudo apt install rsync -y
fi

# 智能雷达：寻找私钥
KEY_NAME="first_lianjie.pem"
SSH_KEY=""
if [ -f "$HOME/$KEY_NAME" ]; then
    SSH_KEY="$HOME/$KEY_NAME"
elif [ -f "/home/xl/$KEY_NAME" ]; then
    SSH_KEY="/home/xl/$KEY_NAME"
elif [ -f "/mnt/c/Users/20503/Downloads/$KEY_NAME" ]; then
    SSH_KEY="/mnt/c/Users/20503/Downloads/$KEY_NAME"
elif [ -f "/c/Users/20503/Downloads/$KEY_NAME" ]; then
    SSH_KEY="/c/Users/20503/Downloads/$KEY_NAME"
elif [ -f "./$KEY_NAME" ]; then
    SSH_KEY="./$KEY_NAME"
else
    echo "❌ 彻底找不到私钥 $KEY_NAME！"
    exit 1
fi
echo "🔑 成功锁定私钥: $SSH_KEY"

# =================================================================
# ⚙️ 第一部分：基础配置区
# =================================================================
SERVER_IP="121.4.104.205"
SERVER_USER="ubuntu"
GITHUB_REPO="https://github.com/Xieling-123/feishu_python.git"
REMOTE_DIR="/opt/feishu_python"

# =================================================================
# 💾 第二部分：备份源码到 GitHub (main)
# =================================================================
echo ""
echo "====================================================="
echo "💾 [1/3] 正在备份源码到 GitHub (main 分支)..."
echo "====================================================="

if [ ! -d ".git" ]; then
    git init
    git remote add origin $GITHUB_REPO
fi
git branch -M main
git add .
if ! git diff-index --quiet HEAD --; then
    git commit -m "chore: 自动备份源码 $(date '+%Y-%m-%d %H:%M:%S')"
fi
git push -u origin main
echo "✅ 源码已成功更新至 main 分支！"

# =================================================================
# ☁️ 第三部分：同步源码到腾讯云服务器
# =================================================================
echo ""
echo "====================================================="
echo "☁️ [2/3] 正在将纯净源码同步到腾讯云服务器..."
echo "====================================================="

ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "sudo mkdir -p $REMOTE_DIR && sudo chown -R $SERVER_USER:$SERVER_USER $REMOTE_DIR"

rsync -avz -e "ssh -i $SSH_KEY" \
    --exclude 'node_modules' \
    --exclude '.git' \
    --exclude 'dist' \
    --exclude 'bushu' \
    ./ $SERVER_USER@$SERVER_IP:$REMOTE_DIR/

echo "✅ 源码已同步！"

# =================================================================
# 🐳 第四部分：在服务器上执行 Docker 自动化构建
# =================================================================
echo ""
echo "====================================================="
echo "🐳 [3/3] 正在服务器上构建 Docker 镜像并启动容器..."
echo "====================================================="
echo "🔑 准备覆盖服务器旧文件，请输入腾讯云服务器的 sudo 密码："

ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "
    cd $REMOTE_DIR
    sudo docker compose down || true
    sudo docker compose up -d --build
    echo '✅ Docker 部署完成！'
"

echo ""
echo "====================================================="
echo "🎉 全部完成！访问地址: http://$SERVER_IP"
echo "====================================================="


# bash "/mnt/c/Users/20503/Downloads/新建文件夹 (2)/deploy.sh"