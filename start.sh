#!/bin/bash
# 启动后端并验证

set -e

cd /opt/qiqi-wish

echo "============================================"
echo "  启动后端服务"
echo "============================================"

# 检查文件是否齐全
if [ ! -f "server/index.js" ]; then
    echo "❌ 错误：找不到 server/index.js"
    echo "请先把项目代码上传到 /opt/qiqi-wish/"
    exit 1
fi

if [ ! -f "index.html" ]; then
    echo "❌ 错误：找不到 index.html"
    echo "请先把项目代码上传到 /opt/qiqi-wish/"
    exit 1
fi

echo "✅ 项目文件齐全"

# 构建镜像
echo ""
echo "[1/3] 构建 Docker 镜像..."
docker compose build

echo ""
echo "[2/3] 启动服务..."
docker compose up -d

echo ""
echo "[3/3] 等待启动..."
sleep 5

# 检查状态
echo ""
echo "============================================"
echo "  服务状态"
echo "============================================"
docker compose ps

echo ""
echo "============================================"
echo "  测试连通性（本地）"
echo "============================================"
curl -s -o /dev/null -w "HTTP 状态码: %{http_code}\n" http://127.0.0.1:3001/ || echo "❌ 本地连接失败"

echo ""
echo "============================================"
echo "  测试 API"
echo "============================================"
curl -s http://127.0.0.1:3001/api/orders && echo "（空订单列表 = 成功）"

echo ""
echo "============================================"
echo "  查看日志（最近 20 行）"
echo "============================================"
docker compose logs --tail=20

echo ""
echo "============================================"
echo "✅ 部署完成！"
echo ""
echo "📡 接下来："
echo "  1. 在阿里云安全组开放 3001 端口（测试用）"
echo "  2. 或配置 Nginx/Caddy 做 HTTPS 反向代理"
echo "  3. APP 内配置 API 地址为 http://8.148.237.11:3001"
echo "============================================"
