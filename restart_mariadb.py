#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""重启 MariaDB 让 bind_address 生效"""
import paramiko, sys, io, time
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

HOST="8.148.237.11"; USER="root"; PASS="<SERVER_PASSWORD_REMOVED>"

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)

def run(cmd, t=30):
    s = ssh.exec_command(cmd, timeout=t)
    o = s[1].read().decode('utf-8', errors='replace')
    e = s[2].read().decode('utf-8', errors='replace')
    ec = s[1].channel.recv_exit_status()
    return ec, o, e

# 1. 确认配置文件已改
_, o, _ = run("grep -E '^bind-address' /etc/my.cnf.d/mariadb-server.cnf")
print("bind 配置：", o.strip() or "（未生效行）")

# 2. 重启 MariaDB
print("\n=== 重启 MariaDB ===")
_, o, _ = run("systemctl restart mariadb 2>&1")
print(o)
time.sleep(3)

# 3. 看状态 + 端口
_, o, _ = run("systemctl is-active mariadb")
print(f"服务状态：{o.strip()}")
_, o, _ = run("ss -tlnp 2>/dev/null | grep 3306")
print(f"监听端口：{o.strip()}")

# 4. 验证 bind_address
_, o, _ = run("mariadb -uroot -p'WishRoot2026!' -e \"SHOW VARIABLES LIKE 'bind_address'\"")
print(f"\n生效后 bind_address：\n{o}")

# 5. 从服务器本机用 qiqi_app@127.0.0.1 验证还能用（保证 Node 后端不挂）
_, o, _ = run("mariadb -h127.0.0.1 -uqiqi_app -p'<DB_PASSWORD_REMOVED>' qiqi_wish -e 'SELECT COUNT(*) AS c FROM orders'")
print(f"\n本机 app 用户：{o.strip()}")

# 6. 后端进程是否还活着（重启 mariadb 不应该影响 node，但要确认）
_, o, _ = run("pgrep -fa 'node server/index.js' | grep -v pgrep || echo 'NODE_DIED'")
print(f"Node 进程：{o.strip()}")

# 7. API 还能用
_, o, _ = run("curl -s http://127.0.0.1:3001/api/orders | head -c 200")
print(f"\nAPI 测试：{o}")

ssh.close()
