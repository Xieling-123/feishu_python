#!/bin/bash
# 注意：去掉了 set -e，改为手动捕获错误，确保代理能被清理

# =================================================================
# 1. 核心防呆：自动修复 .gitignore，防止把垃圾文件传上去
# =================================================================
if [ ! -f ".gitignore" ]; then
    touch .gitignore
fi

# 确保这几个文件夹被 Git 忽略（如果没写就追加）
for dir in "node_modules/" "dist/" "bushu/"; do
    if ! grep -qxF "$dir" .gitignore; then
        echo "$dir" >> .gitignore
    fi
done

# =================================================================
# 2. 代理清理钩子（无论脚本成功还是失败，都会执行清理）
# =================================================================
cleanup_proxy() {
    echo "🧹 正在清理当前项目的 Git 代理配置..."
    git config --local --unset http.proxy 2>/dev/null || true
    git config --local --unset https.proxy 2>/dev/null || true
}
# 捕获脚本退出信号（无论是正常结束、报错还是按 Ctrl+C），强制执行清理
trap cleanup_proxy EXIT

# 自动导航到脚本所在目录
cd "$(dirname "$0")"
echo "📂 当前目录: $(pwd)"

# =================================================================
# 3. 动态配置代理 (仅针对当前仓库生效)
# =================================================================
echo "🚀 正在准备推送到 GitHub..."
WIN_IP=$(ip route show | grep -i default | awk '{ print $3}')

if [ -n "$WIN_IP" ]; then
    echo "🌐 检测到 WSL 环境，自动配置 Git 走 Windows 代理 ($WIN_IP:7877)..."
    # 使用 --local 仅作用于当前项目，不污染全局
    git config --local http.proxy "http://$WIN_IP:7877"
    git config --local https.proxy "http://$WIN_IP:7877"
else
    echo "💻 未检测到 WSL 环境，直接使用本地网络推送..."
fi

# =================================================================
# 4. 清理历史缓存幽灵 & 提交推送
# =================================================================
echo "🧼 正在清理可能残留的 Git 缓存 (修复子模块报错)..."
git rm -r --cached . >/dev/null 2>&1 || true

echo "📦 正在添加文件并提交..."
git add .

if ! git diff-index --quiet HEAD --; then
    git commit -m "ci: 自动部署更新 $(date '+%Y-%m-%d %H:%M:%S')"
else
    echo "ℹ️ 没有代码变动，跳过 commit。"
fi

echo "☁️ 正在推送到 GitHub main 分支..."
# 执行推送，如果失败，记录下来以便提示用户
if git push origin main; then
    echo "====================================================="
    echo "🎉 推送成功！请前往 GitHub 仓库的 [Actions] 页面查看部署进度。"
    echo "====================================================="
else
    echo "====================================================="
    echo "❌ 推送失败！请检查网络或查看上方报错。"
    echo "====================================================="
    # 这里虽然会以错误码退出，但 trap 已经帮你清理了代理
    exit 1
fi