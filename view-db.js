// 一键查看本地 SQLite 数据库
const { DatabaseSync } = require('node:sqlite');
const path = require('path');

const db = new DatabaseSync(path.join(__dirname, 'data', 'orders.db'));

console.log('========================================');
console.log('📋 数据库表结构');
console.log('========================================');
const tables = db.prepare("SELECT sql FROM sqlite_master WHERE type='table'").all();
tables.forEach(t => console.log(t.sql + '\n'));

console.log('========================================');
console.log('🛒 所有订单（共 ' + db.prepare('SELECT COUNT(*) AS c FROM orders').get().c + ' 条）');
console.log('========================================');
const orders = db.prepare('SELECT * FROM orders ORDER BY id DESC').all().map(r => ({
  ...r,
  items: JSON.parse(r.items),
  mail_sent: Boolean(r.mail_sent)
}));
console.log(JSON.stringify(orders, null, 2));

console.log('\n========================================');
console.log('📊 状态统计');
console.log('========================================');
const stats = db.prepare("SELECT status, COUNT(*) AS count FROM orders GROUP BY status").all();
stats.forEach(s => console.log(`  ${s.status}：${s.count} 条`));
