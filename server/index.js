/**
 * 琪琪许愿铺后端 - 使用 MariaDB / MySQL
 */
const http = require('http');
const fs   = require('fs');
const path = require('path');
const url  = require('url');
const tls  = require('tls');
const mysql = require('mysql2/promise');

// --- .env 加载 ---
const root = path.join(__dirname, '..');
const envFile = path.join(root, '.env');
if (fs.existsSync(envFile)) {
  for (const line of fs.readFileSync(envFile, 'utf8').split(/\r?\n/)) {
    const i = line.indexOf('=');
    if (i > 0 && !process.env[line.slice(0, i)]) {
      process.env[line.slice(0, i)] = line.slice(i + 1);
    }
  }
}

// --- DB 连接池 ---
const pool = mysql.createPool({
  host:               process.env.DB_HOST     || '127.0.0.1',
  port:               Number(process.env.DB_PORT || 3306),
  user:               process.env.DB_USER     || 'qiqi_app',
  password:           process.env.DB_PASS || '',
  database:           process.env.DB_NAME     || 'qiqi_wish',
  waitForConnections: true,
  connectionLimit:    10,
  queueLimit:         0,
  charset:            'utf8mb4',
  timezone:           '+08:00',
  dateStrings:        false,
});

// 启动时建表（防御性，幂等）—— 需 root 权限，建表已在部署时完成，这里跳过
async function ensureSchema() {
  // 表已在部署时通过 root 创建，这里只验证连接
  const conn = await pool.getConnection();
  try {
    await conn.query('SELECT 1');

    // stats 单行表（id=1）：存累计心愿数 + 项目起始日
    // 应用账号可能无 CREATE 权限，失败就忽略（用 root 账号手工建）
    try {
      await conn.query(`
        CREATE TABLE IF NOT EXISTS stats (
          id INT PRIMARY KEY,
          total_wishes BIGINT DEFAULT 0,
          dev_start_date DATE,
          first_wish_at DATETIME,
          updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
      `);
      await conn.query(`INSERT IGNORE INTO stats (id, total_wishes, dev_start_date) VALUES (1, 0, '2026-09-04')`);
    } catch (e) {
      // 应用账号无 CREATE 权限是正常的，stats 表需要 root 预先建
      console.warn('[db] stats table setup skipped (need root):', e.code || e.message);
    }
  } finally {
    conn.release();
  }
  console.log('[db] connected ok');
}

// --- 行映射（数据库 snake_case -> API camelCase，items 解析）---
function row(r) {
  if (!r) return null;
  let items = r.items;
  try { items = JSON.parse(items); } catch (e) { items = []; }
  return {
    id: r.id,
    items,
    note: r.note,
    total: Number(r.total),
    status: r.status,
    mailSent: Boolean(r.mail_sent),
    createdAt: r.created_at instanceof Date ? r.created_at.toISOString() : r.created_at,
    completedAt: r.completed_at ? (r.completed_at instanceof Date ? r.completed_at.toISOString() : r.completed_at) : null,
  };
}

// --- 邮件（用 nodemailer，更稳定 + 详细日志）---
let _transporter = null;
function getTransporter() {
  if (_transporter) return _transporter;
  if (!process.env.SMTP_USER || !process.env.SMTP_PASS || !process.env.ORDER_NOTIFY_TO) return null;
  const nodemailer = require('nodemailer');
  _transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST || 'smtp.qq.com',
    port: Number(process.env.SMTP_PORT || 465),
    secure: true,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS, // 邮箱授权码（不是登录密码）
    },
    tls: { rejectUnauthorized: false },
  });
  console.log(`[mail] transporter ready: ${process.env.SMTP_USER} -> ${process.env.ORDER_NOTIFY_TO} via ${process.env.SMTP_HOST}:${process.env.SMTP_PORT}`);
  return _transporter;
}

async function sendMail(subject, text, to) {
  const t = getTransporter();
  if (!t) {
    console.warn('[mail] skipped (SMTP env not set)');
    return false;
  }
  // 收件人：默认发男友邮箱（新心愿通知）；状态流转通知（已接单/已完成）传琪琪邮箱
  const recipient = to || process.env.ORDER_NOTIFY_TO;
  try {
    const info = await t.sendMail({
      from: `"琪琪许愿铺 💌" <${process.env.SMTP_USER}>`,
      to:   recipient,
      subject,
      text,
      headers: { 'X-Priority': '1' },
    });
    console.log(`[mail] sent to ${recipient}: ${info.messageId} (accepted=${(info.accepted||[]).length}, rejected=${(info.rejected||[]).length})`);
    if ((info.rejected || []).length) console.warn('[mail] rejected by server:', info.rejected);
    return true;
  } catch (e) {
    console.error('[mail] send failed:', e.message);
    if (e.response) console.error('[mail] server response:', e.response);
    if (e.code) console.error('[mail] error code:', e.code);
    return false;
  }
}

// --- 工具 ---
function body(req) {
  return new Promise((resolve, reject) => {
    let out = '';
    req.on('data', d => out += d);
    req.on('end', () => { try { resolve(JSON.parse(out || '{}')); } catch (e) { reject(e); } });
  });
}

const types = {
  '.html': 'text/html; charset=utf-8',
  '.js':   'application/javascript',
  '.css':  'text/css',
  '.png':  'image/png',
  '.webmanifest': 'application/manifest+json',
};

// --- HTTP 路由 ---
http.createServer(async (req, res) => {
  const { pathname } = url.parse(req.url);
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }

  try {
    // GET /api/orders
    if (req.method === 'GET' && pathname === '/api/orders') {
      const [rows] = await pool.query('SELECT * FROM orders ORDER BY id DESC');
      res.setHeader('Content-Type', 'application/json');
      return res.end(JSON.stringify(rows.map(row)));
    }

    // GET /api/item-stats  （每个商品本周被许愿的次数，按 item.id 聚合 qty；本周一 00:00 起算，+08:00）
    if (req.method === 'GET' && pathname === '/api/item-stats') {
      // 计算本周一 00:00:00（+08:00）
      const cnMs = Date.now() + 8 * 3600 * 1000;
      const cn = new Date(cnMs);
      const day = cn.getUTCDay(); // 0=周日,1=周一
      const diff = day === 0 ? 6 : day - 1;
      const monday = new Date(cnMs - diff * 86400000);
      monday.setUTCHours(0, 0, 0, 0);
      const weekStart = monday.toISOString().slice(0, 19).replace('T', ' ');
      const [rows] = await pool.query(
        "SELECT items FROM orders WHERE status != '已取消' AND created_at >= ?",
        [weekStart]
      );
      const map = {};
      for (const r of rows) {
        let arr = r.items;
        try { arr = JSON.parse(arr); } catch (e) { arr = []; }
        for (const x of arr) {
          if (!x || !x.id) continue;
          map[x.id] = (map[x.id] || 0) + Number(x.qty || 0);
        }
      }
      res.setHeader('Content-Type', 'application/json');
      return res.end(JSON.stringify(map));
    }

    // GET /api/stats  （心愿次数 + 项目天数）
    if (req.method === 'GET' && pathname === '/api/stats') {
      try {
        const [rows] = await pool.query('SELECT total_wishes, dev_start_date, first_wish_at FROM stats WHERE id = 1');
        const r = rows[0] || { total_wishes: 0, dev_start_date: '2026-09-04', first_wish_at: null };
        // 计算项目天数（今天 - dev_start_date，+08:00 时区）
        let startStr = r.dev_start_date;
        if (startStr instanceof Date) {
          // 用本地化格式：YYYY-MM-DD（避免 UTC 偏移）
          const y = startStr.getFullYear();
          const m = String(startStr.getMonth() + 1).padStart(2, '0');
          const d = String(startStr.getDate()).padStart(2, '0');
          startStr = `${y}-${m}-${d}`;
        }
        const startParts = startStr.split('-');
        const start = new Date(Date.UTC(+startParts[0], +startParts[1] - 1, +startParts[2]));
        const today = new Date(Date.now() + 8 * 60 * 60 * 1000); // +8h
        const dayMs = 24 * 60 * 60 * 1000;
        const todayUTC = Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), today.getUTCDate());
        const devDay = Math.max(1, Math.floor((todayUTC - start.getTime()) / dayMs) + 1);
        // first_wish_at 也用 +08:00 转字符串
        let firstWishAt = r.first_wish_at;
        if (firstWishAt instanceof Date) {
          firstWishAt = new Date(firstWishAt.getTime() + 8 * 60 * 60 * 1000).toISOString().slice(0, 19).replace('T', ' ');
        }
        res.setHeader('Content-Type', 'application/json');
        return res.end(JSON.stringify({
          totalWishes: Number(r.total_wishes),
          devStartDate: startStr,
          devDay,
          firstWishAt
        }));
      } catch (e) {
        if (e.code === 'ER_NO_SUCH_TABLE' || e.errno === 1146) {
          res.setHeader('Content-Type', 'application/json');
          return res.end(JSON.stringify({ totalWishes: 0, devStartDate: '2026-09-04', devDay: 1, firstWishAt: null, _tableMissing: true }));
        }
        throw e;
      }
    }

    // POST /api/orders
    if (req.method === 'POST' && pathname === '/api/orders') {
      const o = await body(req);
      console.log(`[api] POST /api/orders items=${o.items?.length} total=${o.total}`);
      if (!Array.isArray(o.items) || !o.items.length) throw new Error('心愿单不能为空');
      const stamp = new Date();
      const lines = o.items.map(x => '• ' + x.name + ' × ' + x.qty).join('\n');
      let sent = false;
      try {
        sent = await sendMail(
          '💌 琪琪许愿铺｜新的心愿订单',
          '琪琪点了一份新的心愿：\n\n' + lines + '\n\n留言：' + (o.note || '没有留言') +
          '\n合计：¥' + (o.total || 0) +
          '\n下单时间：' + stamp.toLocaleString('zh-CN')
        );
      } catch (e) {
        console.error('邮件发送失败：', e.message);
      }

      // 显式分配 id（不依赖 AUTO_INCREMENT），避免数据库权限问题
      let newId;
      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();
        const [[m]] = await conn.query('SELECT MAX(id) AS m FROM orders FOR UPDATE');
        newId = (m?.m || 0) + 1;
        const [r] = await conn.query(
          'INSERT INTO orders (id, items, note, total, status, mail_sent, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          [newId, JSON.stringify(o.items), o.note || '', o.total || 0, '待实现', sent ? 1 : 0, stamp]
        );
        await conn.commit();
      } catch (e) {
        await conn.rollback();
        throw e;
      } finally {
        conn.release();
      }
      console.log(`[api] POST /api/orders -> id=${newId}`);
      // 心愿数 +1，首次许愿则记录 first_wish_at
      try {
        await pool.query(
          'UPDATE stats SET total_wishes = total_wishes + 1, first_wish_at = COALESCE(first_wish_at, ?) WHERE id = 1',
          [stamp]
        );
      } catch (e) { console.error('[stats]', e.message); }
      const [rows] = await pool.query('SELECT * FROM orders WHERE id = ?', [newId]);
      res.writeHead(201, { 'Content-Type': 'application/json' });
      return res.end(JSON.stringify(row(rows[0])));
    }

    // PATCH /api/orders/:id
    if (req.method === 'PATCH' && pathname.startsWith('/api/orders/')) {
      const id = pathname.split('/').pop();
      const o  = await body(req);
      const completedAt = o.completedAt ? new Date(o.completedAt) : null;
      const status      = o.status || null;
      console.log(`[api] PATCH /api/orders/${id} status=${status}`);
      await pool.query(
        'UPDATE orders SET status = COALESCE(?, status), completed_at = COALESCE(?, completed_at) WHERE id = ?',
        [status, completedAt, id]
      );
      if (o.note !== undefined) {
        await pool.query('UPDATE orders SET note = ? WHERE id = ?', [o.note, id]);
      }
      const [rows] = await pool.query('SELECT * FROM orders WHERE id = ?', [id]);
      if (!rows.length) { res.writeHead(404); return res.end(JSON.stringify({ error: '订单不存在' })); }

      // 状态流转：已接单 -> 通知琪琪；已完成 -> 通知琪琪
      // 收件人为琪琪邮箱（QIQUI_NOTIFY_TO），未配置时回退到 ORDER_NOTIFY_TO
      const qiqiMail = process.env.QIQUI_NOTIFY_TO || process.env.ORDER_NOTIFY_TO;
      try {
        if (status === '已接单') {
          await sendMail(
            '🎯 心愿已被接收｜琪琪许愿铺',
            `琪琪的心愿 #${id} 已被男朋友接收！\n他正在路上，请耐心等待 ♡\n\n接收时间：${new Date().toLocaleString('zh-CN')}`,
            qiqiMail
          );
        } else if (status === '已完成') {
          await sendMail(
            '✅ 心愿已完成｜琪琪许愿铺',
            `心愿 #${id} 已经完成兑现 ♡\n完成时间：${new Date().toLocaleString('zh-CN')}`,
            qiqiMail
          );
        }
      } catch (e) { console.error('[mail on update]', e.message); }

      res.setHeader('Content-Type', 'application/json');
      return res.end(JSON.stringify(row(rows[0])));
    }

    // DELETE /api/orders/:id
    if (req.method === 'DELETE' && pathname.startsWith('/api/orders/')) {
      const id = pathname.split('/').pop();
      await pool.query('DELETE FROM orders WHERE id = ?', [id]);
      res.writeHead(204);
      return res.end();
    }
  } catch (e) {
    console.error('[api error]', e);
    res.writeHead(400, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ error: e.message }));
  }

  // 静态文件（保持原逻辑）
  const served =
    pathname === '/sw.js' || pathname === '/manifest.webmanifest' ? '/public' + pathname :
    pathname === '/' ? '/index.html' :
    pathname;
  const safe  = path.normalize(served).replace(/^([.][.][\\/])+/, '');
  const file  = path.join(root, safe);
  if (!file.startsWith(root) || !fs.existsSync(file)) { res.writeHead(404); return res.end('Not found'); }
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(res);

}).listen(Number(process.env.PORT || 3001), '0.0.0.0', () => {
  console.log('琪琪许愿铺已启动，端口：' + (process.env.PORT || 3001));
  ensureSchema().catch(e => { console.error('[db init failed]', e); process.exit(1); });
});
