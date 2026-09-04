# 琪琪许愿铺（手机 PWA）

这是一个可安装到手机桌面的情侣点单应用。前端和 API 由同一个 Node 服务提供，所以部署后手机访问 `https://你的域名` 即可使用；不需要把 API 地址写成 `localhost`。

## 手机上安装

- Android：在 Chrome 打开网址，菜单中选择“安装应用”或“添加到主屏幕”。
- iPhone：在 Safari 打开网址，点击分享按钮，再选择“添加到主屏幕”。

安装后会以独立 App 窗口运行。允许通知后，打开的 App 即使切到后台也会每 15 秒检查一次新订单并提示；完全关闭后需要服务器 Web Push（VAPID）才能做到系统级唤醒推送。

## 部署到 Linux 服务器

1. 将项目上传到服务器；安装 Docker 与 Docker Compose。
2. 在项目根目录创建 `.env`，按 `.env.example` 填写 SMTP 和收件邮箱。`.env` 不应上传到 Git。
3. 执行：

   ```bash
   docker compose up -d --build
   ```

4. 用 Nginx 或 Caddy 将域名的 HTTPS 请求反向代理到 `127.0.0.1:3001`。PWA、Service Worker 与浏览器通知在生产环境需要 HTTPS。

订单数据存储在 Docker volume `qiqi_orders` 的 SQLite 数据库中，重建容器不会丢失。

## API

- `GET /api/orders` 获取订单
- `POST /api/orders` 创建订单并发邮件
- `PATCH /api/orders/:id` 修改状态或留言
- `DELETE /api/orders/:id` 删除订单
