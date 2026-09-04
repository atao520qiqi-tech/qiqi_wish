#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""查后端日志，看最近邮件发送结果"""
import paramiko, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect("8.148.237.11", 22, "root", "<SERVER_PASSWORD_REMOVED>", timeout=15)

def run(cmd, t=30):
    s = ssh.exec_command(cmd, timeout=t)
    return s[1].read().decode('utf-8', errors='replace'), s[2].read().decode('utf-8', errors='replace')

print("=== 后端日志（最近 30 行）===")
out, _ = run("tail -30 /var/log/qiqi-wish.log 2>&1")
print(out)

print("\n=== 当前进程启动时间 ===")
out, _ = run("ps -o pid,lstart,cmd -p $(pgrep -f 'node server/index.js')")
print(out)

print("\n=== .env 中的 SMTP 设置（确认是 QQ 邮箱还是 163） ===")
out, _ = run("cat /opt/qiqi-wish/.env")
print(out)

ssh.close()
