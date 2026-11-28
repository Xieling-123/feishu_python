这份 README 为你量身定制。它不仅是一份使用说明，更是一份**含金量极高的“工程化部署指南”**，完整记录了你今天从零打通 CI/CD 的全过程。面试官如果看到这份 README，绝对会给你加分。

你可以直接新建一个 `README.md` 文件，把下面的内容复制进去。

---

# 🐍 飞书多维表格 Python 运行器 (WebAssembly 版)

基于飞书多维表格 OpenAPI 与 Pyodide (WebAssembly) 开发的前端插件，允许用户在浏览器端直接运行 Python 脚本进行数据处理，无需任何后端服务器计算资源。

## 🛠️ 核心技术栈

*   **前端框架**: Vite + Vanilla JS
*   **运行环境**: Pyodide (WebAssembly)
*   **容器化**: Docker (Multi-stage Build)
*   **CI/CD**: GitHub Actions
*   **云服务器**: 腾讯云 CVM (Ubuntu 22.04)
*   **Web 服务器**: Nginx (Alpine)

## 🏗️ 自动化部署架构图

本项目的核心在于实现了**完全自动化的 CI/CD 流水线**，告别了传统的“本地打包 -> 手动上传”的落后模式：

```text
[本地开发 (git push)] ──> [GitHub 仓库 (main 分支)]
                                 │
                                 ▼ (触发 GitHub Actions)
[GitHub 云端虚拟机] ───(SSH 免密)──> [腾讯云服务器]
        │                                 │
        ├── 1. 拉取最新源码               ├── 1. 接收源码 (rsync)
        ├── 2. 配置 SSH 密钥              ├── 2. 自动执行 Docker Build
        └── 3. 同步代码到服务器 (rsync)    └── 3. 启动 Nginx 容器 (端口 80)
```

---

## 🚀 部署指南 (从零开始)

### 第一步：服务器环境准备 (腾讯云 Ubuntu)

假设你已经购买了一台云服务器，并配置好了安全组（放行 TCP:22 和 TCP:80）。

**1. 安装 Docker 与 Docker Compose**
```bash
# 更新软件源
sudo apt-get update && sudo apt-get install -y ca-certificates curl gnupg

# 添加腾讯云 Docker 镜像源 GPG 密钥
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://mirrors.cloud.tencent.com/docker-ce/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# 配置镜像源
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.cloud.tencent.com/docker-ce/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 安装 Docker 及 Compose 插件
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
```

**2. 配置 Docker 国内镜像加速 (关键！解决拉取超时问题)**
由于国内网络直连 Docker Hub 极易超时，必须配置加速器：
```bash
sudo mkdir -p /etc/docker
sudo tee /etc/docker/daemon.json <<-'EOF'
{
  "registry-mirrors": [
    "https://docker.1ms.run",
    "https://mirror.ccs.tencentyun.com"
  ]
}
EOF

sudo systemctl daemon-reload
sudo systemctl restart docker
```

**3. 赋予当前用户 Docker 权限**
```bash
sudo usermod -aG docker ubuntu
```
*(执行后需退出 SSH 重新登录或重启服务器生效)*

**4. 释放 80 端口**
如果服务器自带了 Nginx，请关闭它，把端口留给 Docker 容器：
```bash
sudo systemctl stop nginx
sudo systemctl disable nginx
```

---

### 第二步：配置 GitHub Actions 自动化流水线

在你的 GitHub 仓库中，进入 `Settings` -> `Secrets and variables` -> `Actions`，添加以下三个机密变量：

| 变量名 | 值 | 说明 |
| :--- | :--- | :--- |
| `SERVER_IP` | `你的服务器公网IP` | 例如：121.4.104.205 |
| `SERVER_USER` | `ubuntu` | 服务器用户名 |
| `SSH_PRIVATE_KEY` | `你的.pem私钥文件全部内容` | 包含 `-----BEGIN...` 和 `-----END...` |

---

### 第三步：触发自动化部署

当你的本地代码修改完毕后，只需执行以下命令推送代码：

```bash
git add .
git commit -m "feat: 更新功能"
git push origin main
```

推送成功后，前往 GitHub 仓库的 **Actions** 页面，即可看到工作流自动运行。约 30 秒后，在浏览器访问 `http://你的服务器公网IP` 即可看到最新上线的应用。

---

## 📦 核心配置文件解析

### 1. `Dockerfile` (多阶段构建)
采用 `node:18-alpine` 作为构建环境，最终产物塞入极轻量的 `nginx:alpine`，极大减少了最终镜像的体积。

### 2. `docker-compose.yml`
一键管理容器生命周期，配置了端口映射 (`80:80`) 和自动重启 (`restart: always`)，确保服务器重启后网站依然能自动恢复。

### 3. `.github/workflows/deploy.yml`
核心流水线：拉取代码 -> 配置 SSH 免密 -> `rsync` 同步代码 -> 远程触发 `docker compose up -d --build`。

---

## ⚠️ 踩坑避雷指南 (FAQ)

1.  **本地推送代码极慢，报错 `Failed to connect to github.com port 443`？**
    *   **原因**：WSL 环境下的本地代理配置异常，或直连被墙。
    *   **解决**：建议在 Windows 的 Git Bash 中执行 `git push`，或为 Git 配置正确的代理端口（如 `git config --global http.proxy http://127.0.0.1:7877`）。
2.  **GitHub Actions 报错 `exit code 127`？**
    *   **原因**：服务器未安装 `docker` 或 `rsync` 命令。
    *   **解决**：登录服务器重新安装缺失依赖。
3.  **构建镜像时卡住并提示 `i/o timeout`？**
    *   **原因**：从 Docker Hub 拉取 `node:18-alpine` 或 `nginx:alpine` 网络超时。
    *   **解决**：必须配置 Docker 国内镜像加速器，或直接在 Dockerfile 的 `FROM` 指令中加上国内前缀（如 `docker.1ms.run/node:18-alpine`）。
4.  **容器启动失败，提示 `port is already allocated`？**
    *   **原因**：宿主机的 80 端口被系统自带的 Nginx 或其他服务占用。
    *   **解决**：执行 `sudo systemctl stop nginx` 释放端口。

---

## 📄 开源协议

MIT License