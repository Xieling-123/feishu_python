# ==========================================
# 阶段一：构建前端产物 (Builder)
# ==========================================
# 修改：在官方镜像名前加上了国内镜像加速站前缀
FROM docker.1ms.run/node:18-alpine AS builder

WORKDIR /app

# 复制依赖文件并安装 (利用缓存)
COPY package.json package-lock.json* ./
RUN npm install

# 复制所有源码并打包
COPY . .
RUN npm run build

# ==========================================
# 阶段二：运行环境 (Runner)
# ==========================================
# 修改：同样加上国内镜像加速站前缀
FROM docker.1ms.run/nginx:alpine

# 移除 Nginx 默认的欢迎页
RUN rm -rf /usr/share/nginx/html/*

# 从阶段一拷贝打包好的产物
COPY --from=builder /app/dist /usr/share/nginx/html

# 暴露 80 端口
EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]