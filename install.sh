#!/bin/bash
# 琪琪许愿铺 - 一键安装（本地 + Docker）
# 用法：bash install.sh
# 提示：脚本会提示输入项目代码的复制路径

set -e

APP_DIR="/opt/qiqi-wish"
echo "============================================"
echo "  琪琪许愿铺 · 服务器安装向导"
echo "============================================"

# 检查 root 权限
if [ "$EUID" -ne 0 ]; then
    echo "❌ 请用 root 用户运行：sudo bash install.sh"
    exit 1
fi

# 1. 安装 Docker
echo ""
echo "[1/5] 安装 Docker（如果未安装）..."
if ! command -v docker &> /dev/null; then
    if command -v dnf &> /dev/null; then
        dnf install -y docker docker-compose-plugin
    elif command -v yum &> /dev/null; then
        yum install -y docker docker-compose-plugin
    else
        apt-get update && apt-get install -y docker.io docker-compose-plugin
    fi
    systemctl start docker
    systemctl enable docker
fi
echo "✅ Docker: $(docker --version)"

# 2. 创建项目目录
echo ""
echo "[2/5] 准备项目目录：$APP_DIR"
mkdir -p "$APP_DIR"
echo "✅ 目录已创建"

# 3. 生成部署文件
echo ""
echo "[3/5] 生成部署文件..."

# Dockerfile
cat > "$APP_DIR/Dockerfile" << 'DOCKERFILE_EOF'
FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
DOCKERFILE_EOF

# docker-compose.yml
cat > "$APP_DIR/docker-compose.yml" << 'COMPOSE_EOF'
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
COMPOSE_EOF

# .env 模板
cat > "$APP_DIR/.env" << 'ENV_EOF'
# 邮件通知（可不填，留空则不发邮件）
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
# 琪琪（女友）邮箱：男友接单/完成后的通知发到这里；留空则回退到上面的 ORDER_NOTIFY_TO
QIQUI_NOTIFY_TO=

# 服务端口
PORT=3001
ENV_EOF

echo "✅ Dockerfile、docker-compose.yml、.env 已生成"

# 4. 复制项目代码
echo ""
echo "[4/5] 上传项目代码..."
echo ""
echo "📋 请选择以下任一方式上传代码："
echo ""
echo "  方法 A：scp 上传（推荐）"
echo "    在本机 PowerShell 中执行："
echo "    scp -r C:/Users/19812/Desktop/WishBoutique/index.html C:/Users/19812/Desktop/WishBoutique/server C:/Users/19812/Desktop/WishBoutique/public C:/Users/19812/Desktop/WishBoutique/src root@8.148.237.11:/opt/qiqi-wish/"
echo ""
echo "  方法 B：手动逐文件创建"
echo "    在本服务器上继续运行：bash /opt/qiqi-wish/upload-helper.sh"
echo ""
echo "  方法 C：直接 git clone（如果项目已上传到 git）"
echo ""

# 5. 创建上传辅助脚本
cat > "$APP_DIR/upload-helper.sh" << 'UPLOAD_EOF'
#!/bin/bash
# 上传代码后，运行此脚本继续部署
echo "📂 当前目录文件："
ls -la
echo ""
echo "如果看到 index.html、server/、public/、src/ 等，说明代码已就绪"
echo ""
echo "下一步：bash /opt/qiqi-wish/deploy-app.sh"
UPLOAD_EOF

# 部署脚本
cat > "$APP_DIR/deploy-app.sh" << 'DEPLOY_EOF'
#!/bin/bash
set -e
cd /opt/qiqi-wish

echo "[1/3] 构建 Docker 镜像..."
docker compose build

echo ""
echo "[2/3] 启动服务..."
docker compose up -d

echo ""
echo "[3/3] 等待启动..."
sleep 5

echo ""
echo "============================================"
echo "  服务状态"
echo "============================================"
docker compose ps
echo ""
echo "============================================"
echo "  测试连通性"
echo "============================================"
echo "本机测试："
curl -s -o /dev/null -w "  http://127.0.0.1:3001/  → HTTP %{http_code}\n" http://127.0.0.1:3001/
curl -s -o /dev/null -w "  http://127.0.0.1:3001/api/orders  → HTTP %{http_code}\n" http://127.0.0.1:3001/api/orders
echo ""
echo "外网 IP："
curl -s -o /dev/null -w "  http://8.148.237.11:3001/  → HTTP %{http_code}\n" --connect-timeout 5 http://8.148.237.11:3001/ 2>&1 || echo "  ❌ 外网连接失败（检查安全组是否开放 3001 端口）"
echo ""
echo "============================================"
echo "  日志（最近 20 行）"
echo "============================================"
docker compose logs --tail=20
echo ""
echo "============================================"
echo "✅ 部署完成"
echo "============================================"
DEPLOY_EOF

chmod +x "$APP_DIR"/*.sh

echo ""
echo "============================================"
echo "✅ 部署文件已就绪"
echo "============================================"
echo ""
echo "📋 下一步："
echo ""
echo "1. 上传项目代码到服务器（在本地 PowerShell 执行）："
echo "   scp -r C:/Users/19812/Desktop/WishBoutique/index.html C:/Users/19812/Desktop/WishBoutique/server C:/Users/19812/Desktop/WishBoutique/public C:/Users/19812/Desktop/WishBoutique/src root@8.148.237.11:/opt/qiqi-wish/"
echo ""
echo "2. 回到服务器，执行："
echo "   bash /opt/qiqi-wish/deploy-app.sh"
echo ""
echo "============================================"
