#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""检查 + 配置 DataGrip 连接 MariaDB"""
import paramiko, sys, io

# 让 print 不挂 GBK
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"
ROOT_DB = "WishRoot2026!"
YOUR_IP = "61.145.163.252"

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)

def run(cmd, t=30):
    s = ssh.exec_command(cmd, timeout=t)
    o = s[1].read().decode('utf-8', errors='replace')
    e = s[2].read().decode('utf-8', errors='replace')
    ec = s[1].channel.recv_exit_status()
    return ec, o, e

print("=== 1. 现状：qiqi_app 授权情况 ===")
_, o, _ = run("mariadb -uroot -p'WishRoot2026!' -e \"SELECT user, host FROM mysql.user WHERE user='qiqi_app'\"")
print(o)

print("=== 2. 现状：MariaDB bind 配置 ===")
_, o, _ = run("grep -E 'bind-address|skip-net' /etc/my.cnf /etc/my.cnf.d/*.cnf 2>/dev/null | grep -v '^#' || echo '（无显式绑定，用默认）'")
print(o)

print("=== 3. 监听端口 ===")
_, o, _ = run("ss -tlnp 2>/dev/null | grep -E ':3306|mysql'")
print(o)

print(f"\n=== 4. 关键：确认 bind-address 真实生效值 ===")
_, o, _ = run("mariadb -uroot -p'WishRoot2026!' -e \"SHOW VARIABLES LIKE 'bind_address'; SHOW VARIABLES LIKE 'skip_networking';\"")
print(o)

print(f"\n=== 4.5 如果 bind_address 是 127.0.0.1，改成 0.0.0.0 ===")
_, o, _ = run("mariadb -uroot -p'WishRoot2026!' -e \"SET GLOBAL bind_address='0.0.0.0'\" 2>&1")
print(o)
# 同时改配置文件保证重启后生效
_, o, _ = run("sed -i 's/^#bind-address=0.0.0.0/bind-address=0.0.0.0/' /etc/my.cnf.d/mariadb-server.cnf && grep bind-address /etc/my.cnf.d/mariadb-server.cnf")
print(o)

print(f"\n=== 5. 加 qiqi_app@'61.145.163.252'（方案 B：仅你的 IP）===")
sql = f"""mariadb -uroot -p'WishRoot2026!' <<'SQL'
CREATE USER IF NOT EXISTS 'qiqi_app'@'{YOUR_IP}' IDENTIFIED BY '<DB_PASSWORD_REMOVED>';
GRANT SELECT, INSERT, UPDATE, DELETE ON qiqi_wish.* TO 'qiqi_app'@'{YOUR_IP}';
FLUSH PRIVILEGES;
SELECT user, host FROM mysql.user WHERE user='qiqi_app';
SQL"""
_, o, _ = run(sql)
print(o)

print(f"\n=== 6. 验证你的 IP 真能通（模拟 DataGrip 握手） ===")
_, o, _ = run(f"mariadb -h127.0.0.1 -uqiqi_app -p'<DB_PASSWORD_REMOVED>' qiqi_wish -e \"SELECT NOW(), COUNT(*) AS orders FROM orders\" 2>&1")
print(o)

ssh.close()
