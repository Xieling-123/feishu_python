#!/bin/bash
set -e

# =================================================================
# ⚙️ 第一部分：基础配置区（请确保路径正确）
# =================================================================
SERVER_IP="121.4.104.205"
SERVER_USER="ubuntu"
SSH_KEY="$HOME/first_lianjie.pem"
GITHUB_REPO="https://github.com/Xieling-123/feishu_python.git"

# 服务器上存放项目源码的目录（Docker 会在里面构建和运行）
REMOTE_DIR="/opt/feishu_python"

cd "$(dirname "$0")"

# =================================================================
# 💾 第二部分：备份源码到 GitHub (main 分支)
# =================================================================
echo ""
echo "====================================================="
echo "💾 [1/4] 正在备份源码到 GitHub (main 分支)..."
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
echo "☁️ [2/4] 正在将纯净源码同步到腾讯云服务器..."
echo "====================================================="

# 确保服务器上的目标文件夹存在
ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "mkdir -p $REMOTE_DIR"

# 使用 rsync 同步，排除不需要传的文件（node_modules 几百兆千万别传！）
rsync -avz -e "ssh -i $SSH_KEY" \
    --exclude 'node_modules' \
    --exclude '.git' \
    --exclude 'dist' \
    --exclude 'bushu' \
    ./ $SERVER_USER@$SERVER_IP:$REMOTE_DIR/

echo "✅ 源码已同步至服务器 $REMOTE_DIR"

# =================================================================
# 🐳 第四部分：在服务器上构建 Docker 镜像并启动
# =================================================================
echo ""
echo "====================================================="
echo "🐳 [3/4] 正在服务器上构建 Docker 镜像并启动容器..."
echo "====================================================="
echo "🔑 请输入腾讯云服务器的 sudo 密码以执行 Docker 命令："

ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "
    cd $REMOTE_DIR
    # 清理旧的容器
    sudo docker compose down || true
    # 重新构建镜像并后台启动
    sudo docker compose up -d --build
    echo '✅ Docker 部署完成！'
"

# =================================================================
# 🚀 第五部分：发布网页产物到 GitHub Pages (可选备份)
# =================================================================
# 如果用了 Docker，通常不需要 gh-pages 了，如果你还想保留，可以取消注释
# echo ""
# echo "====================================================="
# echo "🚀 [4/4] 正在发布网页产物到 GitHub Pages (gh-pages 分支)..."
# echo "====================================================="
# npm run build
# npx gh-pages -d dist -m "update deploy: $(date '+%Y-%m-%d %H:%M:%S')" -r $GITHUB_REPO

echo ""
echo "====================================================="
echo "✅ 全部流程执行完毕！"
echo "🔗 腾讯云访问地址: http://$SERVER_IP"
echo "====================================================="