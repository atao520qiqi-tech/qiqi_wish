# 琪琪许愿铺 · 远程服务器数据库连接指南

> **服务器信息**
> - 地址：`8.148.237.11:3001`
> - 项目目录：`/opt/qiqi-wish`
> - 容器名：`qiqi-wish-app`
> - 数据库：SQLite (`node:sqlite`)，文件位于容器内 `/app/data/orders.db`

---

## 1. 部署架构说明

### Docker 部署拓扑

```
宿主机 (8.148.237.11)
└── Docker Engine
    └── qiqi-wish-app 容器 (node:22-alpine)
        └── /app/data/orders.db  ← SQLite 数据库文件
    └── qiqi_orders 命名数据卷  ← Docker 管理的持久化卷
```

### 关键配置

**`docker-compose.yml`（服务器上）：**

```yaml
services:
  app:
    build: .
    container_name: qiqi-wish-app
    restart: unless-stopped
    env_file: .env
    ports:
      - "127.0.0.1:3001:3001"
    volumes:
      - qiqi_orders:/app/data        ← 关键：数据卷挂载

volumes:
  qiqi_orders:                       ← Docker 命名卷
```

> ⚠️ **重要**：数据库文件在 **Docker 命名数据卷** 中，不是直接绑定到宿主机的文件系统。要访问它，需要通过容器或 Docker 卷命令。

### API 接口（已在运行）

| 方法 | 路径 | 说明 |
|------|------|------|
| `GET` | `/api/orders` | 获取所有订单 |
| `POST` | `/api/orders` | 创建新订单 |
| `PATCH` | `/api/orders/:id` | 更新订单状态 |
| `DELETE` | `/api/orders/:id` | 删除订单 |

---

## 2. 三种连接远程 SQLite 数据库的方案

### ✅ 方案 A：通过 SSH 隧道 + 本地 sqlite3 工具（推荐用于查询）

**原理**：把服务器端口通过 SSH 隧道映射到本地，然后用本地 sqlite3 直接连接。

**前置条件**：
- Windows 安装了 SQLite3（`winget install sqlite` 或从 https://www.sqlite.org/download.html 下载）
- SSH 访问服务器（密码或密钥）

#### 步骤 1：建立 SSH 隧道

打开 PowerShell（管理员），运行：

```powershell
# 方式 1：如果你有 SSH key
ssh -L 13333:127.0.0.1:3001 root@8.148.237.11 -N

# 方式 2：如果用密码（需要先安装 sshpass 或用其他方式）
# 推荐使用 SSH key 认证更安全
```

> 💡 `-L 13333:127.0.0.1:3001` 意思是：把远程服务器的 3001 端口映射到本地的 13333 端口

#### 步骤 2：下载数据库文件到本地

打开**另一个** PowerShell 窗口：

```powershell
# 通过 API 下载数据库文件（转换为 JSON 格式）
# 先用后面的 view-remote-db.js 脚本导出数据

# 或者直接用 curl 测试 API：
curl -s http://localhost:13333/api/orders
```

**更直接的方法** — 从容器内复制数据库文件：

```powershell
# SSH 到服务器后执行：
ssh root@8.148.237.11

# 在服务器上：
docker cp qiqi-wish-app:/app/data/orders.db ./orders.db
# 然后可以 SFTP 下载，或者 base64 编码后复制到剪贴板
docker exec qiqi-wish-app cat /app/data/orders.db | base64 | tr -d '\n'
```

#### 步骤 3：本地用 sqlite3 查看

```powershell
# 在本地 Windows 上（需要先安装 sqlite3）：
sqlite3 orders.db

# 进入 sqlite3 后：
sqlite> .tables
sqlite> .schema orders
sqlite> SELECT * FROM orders;
sqlite> SELECT status, COUNT(*) FROM orders GROUP BY status;
```

#### 完整示例（PowerShell）

```powershell
# ===== SSH 隧道方式 =====
# 终端 1：建立隧道（保持运行）
ssh -L 13333:127.0.0.1:3001 root@8.148.237.11 -N

# 终端 2：测试 API
curl -s http://localhost:13333/api/orders | ConvertFrom-Json | ConvertTo-Json

# 终端 2：用 sqlite3 直接查看（需要从服务器下载 db 文件）
# 从容器复制到宿主机：
# (在服务器上) docker cp qiqi-wish-app:/app/data/orders.db /tmp/orders.db
# 然后本地下载后：
sqlite3 orders.db "SELECT * FROM orders ORDER BY id DESC;"
```

---

### ✅ 方案 B：通过 API 查询（最简单，无需 SSH）

**原理**：服务器已有现成的 REST API，直接调用即可。

#### 使用 curl（PowerShell）

```powershell
# 获取所有订单
$orders = Invoke-RestMethod -Uri "http://8.148.237.11:3001/api/orders" -Method GET
$orders | ConvertTo-Json -Depth 10

# 查看统计
$orders | Group-Object status | ForEach-Object {
    Write-Host "$($_.Name): $($_.Count) 条"
}
Write-Host "总订单数: $($orders.Count)"
```

#### 使用 Python

```python
import requests
import json

API = "http://8.148.237.11:3001"

# 获取订单
orders = requests.get(f"{API}/api/orders").json()

print(f"总订单数: {len(orders)}")
print("\n状态统计:")
from collections import Counter
for status, count in Counter(o['status'] for o in orders).items():
    print(f"  {status}: {count} 条")

print("\n最新 5 条订单:")
for order in orders[:5]:
    print(json.dumps(order, indent=2, ensure_ascii=False))
```

#### 使用 Node.js（推荐）

直接运行项目根目录的 `view-remote-db.js`：

```powershell
node view-remote-db.js
```

---

### ✅ 方案 C：通过 Docker exec 进入容器

**适用场景**：需要直接操作数据库文件，或查看容器内部状态。

#### SSH 到服务器后执行

```bash
# 登录到服务器
ssh root@8.148.237.11

# 进入容器（交互式）
docker exec -it qiqi-wish-app sh

# 或者直接执行 sqlite3 命令
docker exec qiqi-wish-app sqlite3 /app/data/orders.db "SELECT * FROM orders;"

# 查看数据库文件信息
docker exec qiqi-wish-app ls -lh /app/data/

# 查看容器日志
docker logs qiqi-wish-app --tail 20
```

#### 导出数据库到宿主机

```bash
# 在服务器上
docker cp qiqi-wish-app:/app/data/orders.db /tmp/orders.db
# 然后可以通过 SFTP 下载，或者转换为 base64 在终端显示
```

#### 查看 Docker 卷的实际存储位置（可选）

```bash
# 查看卷信息
docker volume inspect wishboutique_qiqi_orders

# 输出示例：
# [
#     {
#         "Name": "wishboutique_qiqi_orders",
#         "Mountpoint": "/var/lib/docker/volumes/wishboutique_qiqi_orders/_data"
#     }
# ]
```

---

## 3. 常见问题

### Q1: 数据库是空的 `[]`，但 API 返回 200

可能原因：
1. **数据真的为空**：还没有创建过订单
2. **数据库文件不存在**：Docker 卷没有正确持久化
   - 检查：`docker exec qiqi-wish-app ls -la /app/data/`
   - 重建卷：`docker compose down -v && docker compose up -d`（会清空数据！）

### Q2: 外部无法访问 3001 端口

需要在阿里云控制台开放安全组：
1. ECS → 安全组 → 入方向 → 添加规则
2. 协议：TCP，端口：3001/3001，来源：0.0.0.0/0

### Q3: 如何备份数据库

```bash
# 在服务器上
docker cp qiqi-wish-app:/app/data/orders.db ./orders_backup_$(date +%Y%m%d).db
```

### Q4: 数据库权限问题

SQLite 需要写入权限。Docker 卷默认有正确的权限，但如果手动挂载：
```yaml
volumes:
  - /host/path:/app/data  # 宿主机路径必须有写入权限
```

---

## 4. 快速参考卡片

```powershell
# ===== 日常使用 =====
# 查看远程订单（推荐）
node view-remote-db.js

# 查看 API 返回
curl -s http://8.148.237.11:3001/api/orders

# ===== 服务器维护 =====
# SSH 到服务器
ssh root@8.148.237.11

# 查看容器状态
docker -C /opt/qiqi-wish ps

# 查看日志
docker -C /opt/qiqi-wish logs qiqi-wish-app --tail 50 -f

# 重启服务
docker -C /opt/qiqi-wish restart qiqi-wish-app

# 查看数据库文件
docker exec qiqi-wish-app ls -lh /app/data/

# 备份数据库
docker cp qiqi-wish-app:/app/data/orders.db ./backup_$(date +%Y%m%d).db
```

---

## 5. 相关文件

| 文件 | 说明 |
|------|------|
| `view-remote-db.js` | 通过 API 查看远程数据的脚本 |
| `view-db.js` | 查看本地 SQLite 数据库 |
| `docker-compose.yml` | Docker 编排配置 |
| `deploy.ps1` / `ssh-deploy.ps1` | 部署脚本 |
| `.env` | 环境配置（SMTP 等） |

---

*最后更新：2026-09-04*
