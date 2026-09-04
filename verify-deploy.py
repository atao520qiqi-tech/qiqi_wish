#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""排查 SMTP 变量来源：.env 文件 vs systemd 全局环境"""
from paramiko import SSHClient, AutoAddPolicy

ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
ssh.connect("8.148.237.11", 22, "root", "<SERVER_PASSWORD_REMOVED>", timeout=15)

def run(cmd):
    _i, o, e = ssh.exec_command(cmd, timeout=30)
    return o.read().decode("utf-8", "replace"), e.read().decode("utf-8", "replace"), o.channel.recv_exit_status()

print("### 1) .env 文件真实内容（含不可见字符, 密码脱敏）###")
out, _, _ = run("cat -A /opt/qiqi-wish/.env | sed -E 's/(SMTP_PASS=|DB_PASS=).+/\\1********/'")
print(out)
print("文件字节数:", run("wc -c < /opt/qiqi-wish/.env")[0].strip())

print("### 2) systemd 管理器全局环境（set-environment 会在这里）###")
out, _, _ = run("systemctl show-environment | grep -E 'SMTP|NOTIFY|QIQUI|DB_|PORT' || echo '(管理器环境中无相关变量)'")
print(out)

print("### 3) /etc/environment ###")
out, _, _ = run("cat /etc/environment 2>/dev/null || echo '(无)'")
print(out)

print("### 4) 是否有其他 EnvironmentFile/drop-in ###")
out, _, _ = run("ls -la /etc/systemd/system/qiqi-wish.service.d/ 2>/dev/null || echo '(无 drop-in 目录)'")
print(out)

ssh.close()
