# DataGrip 连接远程 SQLite 数据库指南

## 📦 已准备好的文件

| 文件 | 作用 |
|---|---|
| `data/remote-orders.db` | 远程服务器数据库的本地镜像（已拉取，12288 bytes） |
| `sync-remote-db.ps1` | 一键重新拉取最新 db 文件 |
| `view-remote-db.js` | 命令行查看远程订单 + 统计 |

## 🖥️ DataGrip 配置步骤

### 1. 新建数据源

1. 打开 DataGrip
2. 左侧 **Database** 面板 → 点 **+** → **Data Source** → **SQLite**
3. 首次会提示下载驱动，点 **Download**（DataGrip 自带 SQLite JDBC）

### 2. 填写连接信息

| 字段 | 值 |
|---|---|
| **Name** | `WishBoutique_Remote` (随便命名) |
| **Path** | `C:\Users\19812\Desktop\WishBoutique\data\remote-orders.db` |
| 别的 | 保持默认 |

### 3. 测试连接

点左下角 **Test Connection**，看到 ✅ 即成功。

### 4. 浏览数据

- 主面板会显示 `orders` 表
- 双击 `orders` → 看到列：`id, items, note, total, status, mail_sent, created_at, completed_at`
- ⚠️ `items` 列存的是 **JSON 字符串**，DataGrip 会显示原始文本。要格式化可以双击单元格复制出来 `JSON.parse` 看
- 或者跑 `SELECT id, items, status FROM orders` → 在结果区按 `Ctrl+F` 搜

## 🔄 数据同步

每次想看最新数据：
```powershell
cd C:\Users\19812\Desktop\WishBoutique
.\sync-remote-db.ps1
```
然后在 DataGrip 里右键数据源 → **Refresh**（或按 `Ctrl+F5`）

## 🆚 对比本地 vs 远程

DataGrip 支持多数据源并存。你可以同时建 2 个：
- `WishBoutique_Local` → `C:\Users\19812\Desktop\WishBoutique\data\orders.db`
- `WishBoutique_Remote` → `C:\Users\19812\Desktop\WishBoutique\data\remote-orders.db`

然后新建 SQL Console 跑：
```sql
SELECT 'LOCAL' AS src, * FROM WishBoutique_Local.public.orders
UNION ALL
SELECT 'REMOTE' AS src, * FROM WishBoutique_Remote.public.orders;
```

## ⚠️ 一个发现

**远程数据库现在是空的**（0 条订单）。我 curl `/api/orders` 也返回 `[]`。

之前你在浏览器看到的 7 条订单，全都存到 **本地** `data/orders.db` 了 —— 因为前端可能用了 `localhost:3001` 而不是 `8.148.237.11:3001`。

**想让订单真的落到远程？** 你需要：
1. 浏览器访问时强制用 `http://8.148.237.11:3001` 而不是 `localhost:3001`
2. 或者在服务器配 nginx 反向代理 + 域名
3. 或者让后端代码写日志看每条订单到底存到哪个 db

## 🔐 凭据

> 服务器：`root@8.148.237.11`
> 密码：`<SERVER_PASSWORD_REMOVED>`
> 数据库路径：`/opt/qiqi-wish/data/orders.db`

(密码明文存在脚本里，仅限本地开发环境用，不要提交到 git。)
