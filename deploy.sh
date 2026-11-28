#!/bin/bash
set -e

# =================================================================
# 🌟 脚本说明：
# 这是一个一键自动化部署脚本，运行后会自动完成以下 5 件事：
# 1. 编译打包前端代码 (npm run build)
# 2. 整理纯净的部署产物 (提取到 bushu 目录)
# 3. 将最新源码备份到 GitHub 的 main 分支
# 4. 将网页产物部署到你的腾讯云服务器 (国内极速访问)
# 5. 将网页产物发布到 GitHub 的 gh-pages 分支 (海外备份)
# =================================================================

# =================================================================
# ⚙️ 第一部分：基础配置区（请根据你的实际情况修改）
# =================================================================
SERVER_IP="121.4.104.205"           # 你的腾讯云公网 IP
SERVER_USER="ubuntu"                # 服务器登录用户名
SSH_KEY="$HOME/first_lianjie.pem"   # 本地 SSH 私钥的绝对路径
GITHUB_REPO="https://github.com/Xieling-123/feishu_python.git" # 你的仓库地址

# 确保脚本在当前目录下执行
cd "$(dirname "$0")"


# =================================================================
# 📦 第二部分：本地编译与产物打包
# =================================================================
echo ""
echo "====================================================="
echo "📦 [1/5] 正在执行本地打包 (npm run build)..."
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
# 复制构建产物
cp -r dist/index.html dist/assets bushu/

# 智能检测是否需要打包 Pyodide
if [ -d "dist/pyodide" ]; then
    cp -r dist/pyodide bushu/
    echo "✅ 检测到 dist/pyodide，已打包。"
elif [ -d "pyodide" ]; then
    cp -r pyodide bushu/
    echo "✅ 检测到根目录 pyodide，已打包。"
else
    echo "ℹ️ 未检测到本地 pyodide 文件夹，前端将请求服务器已有的 /pyodide/ 目录。"
fi


# =================================================================
# 💾 第三部分：备份源码到 GitHub (main 分支)
# =================================================================
echo ""
echo "====================================================="
echo "💾 [3/5] 正在备份源码到 GitHub (main 分支)..."
echo "====================================================="
git add .

# 检查是否有文件变动，如果没有变动则跳过 commit，防止脚本报错退出
if ! git diff-index --quiet HEAD --; then
    git commit -m "chore: 自动备份源码 $(date '+%Y-%m-%d %H:%M:%S')"
else
    echo "ℹ️ 没有文件变动，跳过 commit 步骤。"
fi

# 推送到 main 分支（请确保本地分支已经是 main）
git push origin main
echo "✅ 源码已成功更新至 main 分支！"


# =================================================================
# ☁️ 第四部分：部署到腾讯云服务器
# =================================================================
echo ""
echo "====================================================="
echo "☁️ [4/5] 正在部署网页到腾讯云服务器 ($SERVER_IP)..."
echo "====================================================="
# 检查私钥是否存在
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ 错误：找不到 SSH 私钥文件 $SSH_KEY，请检查配置区路径！"
    exit 1
fi

# 1. 把 bushu 里的所有东西静默传到服务器的 /tmp/ 目录
echo "⏳ 正在传输文件到服务器..."
scp -i "$SSH_KEY" -r ./bushu/* $SERVER_USER@$SERVER_IP:/tmp/

# 2. 远程登录服务器执行文件移动（注意：这里会要求你输入服务器的 sudo 密码）
echo ""
echo "🔑 准备覆盖服务器旧文件，请输入腾讯云服务器的 sudo 密码："
ssh -i "$SSH_KEY" $SERVER_USER@$SERVER_IP "
    # 只删除旧的 index 和 assets，保留你在服务器上下载的 pyodide 目录
    sudo rm -rf /var/www/html/index.html /var/www/html/assets
    # 把新文件挪过去
    sudo mv /tmp/index.html /tmp/assets /var/www/html/
    # 如果本地也打包了 pyodide，就顺便覆盖更新服务器上的
    if [ -d /tmp/pyodide ]; then
        sudo rm -rf /var/www/html/pyodide
        sudo mv /tmp/pyodide /var/www/html/
    fi
    echo '✅ 腾讯云服务器部署完成！'
"


# =================================================================
# 🚀 第五部分：发布网页到 GitHub Pages (gh-pages 分支)
# =================================================================
echo ""
echo "====================================================="
echo "🚀 [5/5] 正在发布网页产物到 GitHub Pages (gh-pages 分支)..."
echo "====================================================="
# 自动检测本地代理端口（解决国内 GitHub 推送慢的问题）
for port in 7877 7890 7897 10809 10808; do
  if curl -s --connect-timeout 1 "http://127.0.0.1:$port" >/dev/null 2>&1 || netstat -ano 2>/dev/null | grep -q "127.0.0.1:$port"; then
    echo "🌐 检测到本地代理端口 $port，已自动配置 Git 走代理加速..."
    export HTTP_PROXY="http://127.0.0.1:$port"
    export HTTPS_PROXY="http://127.0.0.1:$port"
    break
  fi
done

# 使用 gh-pages 工具推送 bushu 文件夹
npx gh-pages -d bushu -m "update deploy: $(date '+%Y-%m-%d %H:%M:%S')" -r $GITHUB_REPO

# =================================================================
# 🎉 全部完成
# =================================================================
echo ""
echo "====================================================="
echo "✅ 全部流程执行完毕！"
echo "🔗 腾讯云访问地址: http://$SERVER_IP"
echo "🔗 GitHub Pages 地址: https://Xieling-123.github.io/feishu_python/"
echo "====================================================="