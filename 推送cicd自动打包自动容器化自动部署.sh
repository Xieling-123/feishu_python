#!/bin/bash
set -e

# 自动导航到脚本所在目录
cd "$(dirname "$0")"

echo "🚀 正在准备推送到 GitHub (自动处理代理)..."

# 1. 获取 Windows 宿主机 IP (WSL 专属)
WIN_IP=$(ip route show | grep -i default | awk '{ print $3}')

# 2. 如果有获取到 IP，则设置 Git 代理走 7877 端口
if [ -n "$WIN_IP" ]; then
    echo "🌐 检测到 WSL 环境，自动配置 Git 走 Windows 代理 ($WIN_IP:7877)..."
    git config --global http.proxy "http://$WIN_IP:7877"
    git config --global https.proxy "http://$WIN_IP:7877"
else
    echo "💻 未检测到 WSL 环境，直接使用本地网络推送..."
fi

# 3. 提交并推送
git add .
if ! git diff-index --quiet HEAD --; then
    git commit -m "ci: 自动部署更新 $(date '+%Y-%m-%d %H:%M:%S')"
else
    echo "ℹ️ 没有代码变动，直接尝试推送。"
fi

git push origin main

# 4. 推送完成后清理代理，防止影响以后 Git 操作
echo "🧹 清理 Git 代理配置..."
git config --global --unset http.proxy || true
git config --global --unset https.proxy || true

echo "====================================================="
echo "🎉 推送成功！请前往 GitHub 仓库的 [Actions] 页面查看部署进度。"
echo "====================================================="

# bash "/mnt/c/Users/20503/Downloads/新建文件夹 (2)/推送cicd自动打包自动容器化自动部署.sh"