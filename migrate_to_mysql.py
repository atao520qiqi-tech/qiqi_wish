#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""迁移 orders.db → MariaDB"""
import json, subprocess, sys, os
from pathlib import Path

# 参数
HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"
DB_USER = "qiqi_app"
DB_PASS = "<DB_PASSWORD_REMOVED>"
ROOT_PASS = "WishRoot2026!"
DB_NAME = "qiqi_wish"
LOCAL_DB = Path(r"C:\Users\19812\Desktop\WishBoutique\data\remote-orders.db")
LOCAL_JSON = Path(r"C:\Users\19812\Desktop\WishBoutique\data\orders-export.json")

def run_remote(ssh, cmd, timeout=120):
    """执行远程命令，返回 (stdout, exitcode)"""
    stdin, stdout, stderr = ssh.exec_command(cmd, timeout=timeout)
    out = stdout.read().decode('utf-8', errors='replace')
    ec = stdout.channel.recv_exit_status()
    return out, ec

def main():
    # 1. paramiko 直连（避免 ssh 编码问题）
    import paramiko
    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    ssh.connect(HOST, 22, USER, PASS, timeout=15)
    print("[OK] SSH 连接成功")

    # 2. 建表（用 root）
    sql_schema = f"""mariadb -uroot -p'{ROOT_PASS}' {DB_NAME} <<'SQL'
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  items TEXT NOT NULL,
  note TEXT,
  total DECIMAL(10,2) DEFAULT 0,
  status VARCHAR(32) DEFAULT '待实现',
  mail_sent TINYINT DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  completed_at DATETIME NULL,
  INDEX idx_status (status),
  INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
SHOW TABLES;
SQL"""
    out, _ = run_remote(ssh, sql_schema)
    print(out)

    # 3. 读取 SQLite 数据
    if not LOCAL_DB.exists():
        print("[SKIP] 没有 orders.db")
        return
    print(f"[..] 读取 {LOCAL_DB}")
    # 路径用 forward slash + JSON 转义，避免 node 字符串解析问题
    db_path_js = json.dumps(str(LOCAL_DB).replace('\\', '/'))
    code = (
        "const {DatabaseSync} = require('node:sqlite');\n"
        f"const db = new DatabaseSync({db_path_js});\n"
        "console.log(JSON.stringify(db.prepare('SELECT * FROM orders ORDER BY id').all()));"
    )
    r = subprocess.run(["node", "-e", code], capture_output=True, text=True, encoding='utf-8')
    if r.returncode != 0:
        print(f"[X] node 失败: {r.stderr}")
        sys.exit(1)
    rows = json.loads(r.stdout)
    print(f"[OK] 读到 {len(rows)} 条")
    LOCAL_JSON.write_text(json.dumps(rows, ensure_ascii=False), encoding='utf-8')

    if not rows:
        print("[OK] 空表")
        return

    # 4. 生成 INSERT
    def esc(s):
        return s.replace("'", "''") if s else ''

    def to_dt(s):
        if not s: return 'NULL'
        s = s.replace('T', ' ').split('.')[0]
        return f"'{s}'"

    inserts = []
    for r in rows:
        items_str = json.dumps(r['items'], ensure_ascii=False)
        sql = f"""INSERT INTO orders (id,items,note,total,status,mail_sent,created_at,completed_at) VALUES (
  {r['id']},
  '{esc(items_str)}',
  '{esc(r.get('note',''))}',
  {r.get('total',0)},
  '{esc(r.get('status','待实现'))}',
  {r.get('mail_sent',0)},
  {to_dt(r.get('created_at'))},
  {to_dt(r.get('completed_at'))}
);"""
        inserts.append(sql)

    sql_import = f"""mariadb -h127.0.0.1 -u{DB_USER} -p'{DB_PASS}' {DB_NAME} <<'SQL'
{chr(10).join(inserts)}
SELECT COUNT(*) AS imported FROM orders;
SELECT id, total, status, LEFT(items, 40) AS preview, created_at FROM orders ORDER BY id;
SQL"""

    print(f"[..] 导入 {len(rows)} 条...")
    out, _ = run_remote(ssh, sql_import)
    print(out)

    ssh.close()
    print("\n[OK] 迁移完成")

if __name__ == "__main__":
    main()
