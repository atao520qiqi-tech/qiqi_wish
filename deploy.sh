#!/bin/bash
# 琪琪许愿铺 - 一键部署脚本
# 在阿里云服务器上以 root 身份运行

set -e

echo "============================================"
echo "  琪琪许愿铺 - 服务器部署脚本"
echo "============================================"

# 1. 检查系统
echo ""
echo "[1/7] 检查系统环境..."
if ! command -v dnf &> /dev/null && ! command -v apt-get &> /dev/null; then
    echo "❌ 错误：不支持的操作系统（需要 CentOS/RHEL 或 Ubuntu）"
    exit 1
fi
echo "✅ 系统检查通过"

# 2. 检查 Docker
echo ""
echo "[2/7] 检查 Docker..."
if ! command -v docker &> /dev/null; then
    echo "📦 正在安装 Docker..."
    if command -v dnf &> /dev/null; then
        dnf install -y docker docker-compose-plugin
    else
        apt-get update && apt-get install -y docker.io docker-compose-plugin
    fi
    systemctl start docker
    systemctl enable docker
    echo "✅ Docker 已安装"
else
    echo "✅ Docker 已存在"
fi

# 3. 检查 Docker Compose
echo ""
echo "[3/7] 检查 Docker Compose..."
if ! docker compose version &> /dev/null; then
    echo "📦 安装 docker-compose-plugin..."
    if command -v dnf &> /dev/null; then
        dnf install -y docker-compose-plugin
    fi
fi
echo "✅ Docker Compose 就绪"

# 4. 创建项目目录
echo ""
echo "[4/7] 创建项目目录..."
mkdir -p /opt/qiqi-wish
cd /opt/qiqi-wish
echo "✅ 项目目录：/opt/qiqi-wish"

# 5. 创建 .env 文件
echo ""
echo "[5/7] 配置环境变量..."
cat > /opt/qiqi-wish/.env << 'EOF'
# SMTP 邮件配置（发心愿订单通知）
# 留空则不发送邮件，只存数据库
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
# 琪琪（女友）邮箱：男友接单/完成后的通知发到这里；留空则回退到上面的 ORDER_NOTIFY_TO
QIQUI_NOTIFY_TO=

# 服务端口
PORT=3001
EOF
echo "⚠️  请编辑 /opt/qiqi-wish/.env 填入 SMTP 配置"
echo "✅ .env 文件已生成"

# 6. 创建 docker-compose.yml
echo ""
echo "[6/7] 生成 docker-compose.yml..."
cat > /opt/qiqi-wish/docker-compose.yml << 'EOF'
services:
  app:
    build: .
    container_name: qiqi-wish-app
    restart: unless-stopped
    env_file: .env
    ports:
      - "127.0.0.1:3001:3001"
    volumes:
      - qiqi_orders:/app/data
volumes:
  qiqi_orders:
EOF

# 7. 创建 Dockerfile（如果还没有）
cat > /opt/qiqi-wish/Dockerfile << 'EOF'
FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
EOF

# 复制项目文件（用户上传后执行）
echo "📂 请把项目文件上传到 /opt/qiqi-wish/"
echo "   然后执行：cd /opt/qiqi-wish && docker compose up -d --build"
echo ""
echo "✅ 部署脚本生成完毕"
