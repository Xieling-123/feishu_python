#!/bin/bash
set -e

# =================================================================
# ⚙️ 第一部分：基础配置区
# =================================================================
SERVER_IP="121.4.104.205"
SERVER_USER="ubuntu"
SSH_KEY="$HOME/first_lianjie.pem"
GITHUB_REPO="https://github.com/Xieling-123/feishu_python.git"

cd "$(dirname "$0")"

# =================================================================
# 📦 第二部分：本地编译与打包
# =================================================================
echo ""
echo "====================================================="
echo "📦 [1/5] 正在执行本地打包..."
echo "====================================================="
mkdir -p .temp
TEMP="$PWD/.temp" TMP="$PWD/.temp" npm run build
rm -rf .temp

echo ""
echo "====================================================="
echo "📁 [2/5] 正在同步更新纯净部署目录 bushu..."
echo "====================================================="
rm -rf bushu
mkdir -p bushu
cp -r dist/index.html dist/assets bushu/

if [ -d "dist/pyodide" ]; then
    cp -r dist/pyodide bushu/
elif [ -d "pyodide" ]; then
    cp -r pyodide bushu/
fi

# =================================================================
# 💾 第三部分：智能备份源码到 main 分支
# =================================================================
echo ""
echo "====================================================="
echo "💾 [3/5] 正在备份源码到 GitHub (main 分支)..."
echo "====================================================="

# 检查是否初始化了 git，没初始化就初始化
if [ ! -d ".git" ]; then
    echo "🔧 未检测到 Git 仓库，正在初始化..."
    git init
    git remote add origin $GITHUB_REPO
fi

# 强制确保当前分支名为 main
git branch -M main

git add .
if ! git diff-index --quiet HEAD --; then
    git commit -m "chore: 自动备份源码 $(date '+%Y-%m-%d %H:%M:%S')"
else
    echo "ℹ️ 没有文件变动，跳过 commit 步骤。"
fi

# 确保推送到 main 分支
git push -u origin main
echo "✅ 源码已成功更新至 main 分支！"

# =================================================================
# ☁️ 第四部分：部署到腾讯云服务器
# =================================================================
echo ""
echo "====================================================="
echo "☁️ [4/5] 正在部署网页到腾讯云服务器 ($SERVER_IP)..."
echo "====================================================="
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ 错误：找不到 SSH 私钥文件 $SSH_KEY"
    exit 1
fi

scp -i "$SSH_KEY" -r ./bushu/* $SERVER_USER@$SERVER_IP:/tmp/

echo ""
echo "🔑 准备覆盖服务器旧文件，请输入腾讯云服务器的 sudo 密码："
ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "
    sudo rm -rf /var/www/html/index.html /var/www/html/assets
    sudo mv /tmp/index.html /tmp/assets /var/www/html/
    if [ -d /tmp/pyodide ]; then
        sudo rm -rf /var/www/html/pyodide
        sudo mv /tmp/pyodide /var/www/html/
    fi
    echo '✅ 腾讯云服务器部署完成！'
"

# =================================================================
# 🚀 第五部分：发布网页到 gh-pages
# =================================================================
echo ""
echo "====================================================="
echo "🚀 [5/5] 正在发布网页产物到 GitHub Pages (gh-pages 分支)..."
echo "====================================================="
for port in 7877 7890 7897 10809 10808; do
  if curl -s --connect-timeout 1 "http://127.0.0.1:$port" >/dev/null 2>&1 || netstat -ano 2>/dev/null | grep -q "127.0.0.1:$port"; then
    echo "🌐 检测到本地代理端口 $port，已自动配置 Git 走代理加速..."
    export HTTP_PROXY="http://127.0.0.1:$port"
    export HTTPS_PROXY="http://127.0.0.1:$port"
    break
  fi
done

npx gh-pages -d bushu -m "update deploy: $(date '+%Y-%m-%d %H:%M:%S')" -r $GITHUB_REPO

echo ""
echo "====================================================="
echo "✅ 全部流程执行完毕！"
echo "🔗 腾讯云访问地址: http://$SERVER_IP"
echo "====================================================="