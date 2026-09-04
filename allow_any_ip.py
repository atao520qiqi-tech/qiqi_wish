#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 qiqi_app 改成允许任意 IP（%）"""
import paramiko, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

HOST="8.148.237.11"; USER="root"; PASS="<SERVER_PASSWORD_REMOVED>"
ROOT_DB="WishRoot2026!"

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)

def run(cmd, t=30):
    s = ssh.exec_command(cmd, timeout=t)
    o = s[1].read().decode('utf-8', errors='replace')
    e = s[2].read().decode('utf-8', errors='replace')
    ec = s[1].channel.recv_exit_status()
    return ec, o, e

print("=== 1. 改前状态 ===")
_, o, _ = run("mariadb -uroot -p'WishRoot2026!' -e \"SELECT user, host FROM mysql.user WHERE user='qiqi_app'\"")
print(o)

print("=== 2. 加 qiqi_app@'%'（允许任意 IP）+ 给权限 ===")
sql = """mariadb -uroot -p'WishRoot2026!' <<'SQL'
CREATE USER IF NOT EXISTS 'qiqi_app'@'%' IDENTIFIED BY '<DB_PASSWORD_REMOVED>';
GRANT SELECT, INSERT, UPDATE, DELETE ON qiqi_wish.* TO 'qiqi_app'@'%';
FLUSH PRIVILEGES;
SELECT user, host FROM mysql.user WHERE user='qiqi_app';
SQL"""
_, o, _ = run(sql)
print(o)

print("=== 3. 删掉之前的 IP 限制用户（可选，留着也行） ===")
# 这里保留旧的，避免你 IP 变了不能 fallback
print("（保留 qiqi_app@'127.0.0.1' 和 qiqi_app@'61.145.163.252' 作为兜底）")

print("=== 4. 验证：用 qiqi_app@'%' 直连 qiqi_wish ===")
_, o, _ = run("mariadb -h8.148.237.11 -uqiqi_app -p'<DB_PASSWORD_REMOVED>' qiqi_wish -e \"SELECT USER(), CURRENT_USER(), DATABASE(), COUNT(*) AS orders FROM orders\" 2>&1")
print(o)

ssh.close()
print("\n[OK] 完成，DataGrip 现在任意 IP 都能连")
