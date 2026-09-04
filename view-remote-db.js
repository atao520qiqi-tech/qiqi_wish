// 一键查看远程服务器 SQLite 数据库内容
// 先运行 sync-remote-db.ps1 获取最新 .db 文件
const { DatabaseSync } = require('node:sqlite');
const path = require('path');

const dbPath = path.join(__dirname, 'data', 'remote-orders.db');
const db = new DatabaseSync(dbPath);

console.log('☁️  远程服务器 /opt/qiqi-wish/data/orders.db');
console.log('========================================');

const count = db.prepare('SELECT COUNT(*) AS c FROM orders').get().c;
console.log(`📦 共 ${count} 条订单`);
console.log('----------------------------------------');

const orders = db.prepare('SELECT * FROM orders ORDER BY id DESC').all().map(r => ({
  ...r,
  items: JSON.parse(r.items),
  mail_sent: Boolean(r.mail_sent)
}));
console.log(JSON.stringify(orders, null, 2));

console.log('\n📊 状态统计');
console.log('----------------------------------------');
db.prepare('SELECT status, COUNT(*) AS count FROM orders GROUP BY status').all()
  .forEach(s => console.log(`  ${s.status || '(空)'}：${s.count} 条`));
