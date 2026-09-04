#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""部署新版本到服务器并重启"""
import os, sys, json, subprocess, time
from pathlib import Path
import paramiko

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"
LOCAL = Path(r"C:\Users\19812\Desktop\WishBoutique")
REMOTE_DIR = "/opt/qiqi-wish"

# 需要上传的文件
FILES = [
    ("server/index.js",   "server/index.js"),
    ("package.json",      "package.json"),
    (".env",              ".env"),
]

def run(ssh, cmd, timeout=120):
    print(f"\n>>> {cmd}")
    stdin, stdout, stderr = ssh.exec_command(cmd, timeout=timeout)
    out = stdout.read().decode('utf-8', errors='replace')
    err = stderr.read().decode('utf-8', errors='replace')
    ec = stdout.channel.recv_exit_status()
    if out.strip(): print(out.strip())
    if err.strip(): print("[stderr]", err.strip())
    return ec, out, err

def main():
    print("="*60)
    print("  部署新版本（MariaDB 后端）")
    print("="*60)

    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    ssh.connect(HOST, 22, USER, PASS, timeout=15)
    print("[OK] SSH 连接成功")

    # 1. 上传文件
    print("\n=== 1. 上传文件 ===")
    sftp = ssh.open_sftp()
    for local_rel, remote_rel in FILES:
        local = LOCAL / local_rel
        remote = f"{REMOTE_DIR}/{remote_rel}"
        sftp.put(str(local), remote)
        print(f"  [OK] {local_rel} -> {remote}")
    sftp.close()

    # 2. 安装 mysql2（用淘宝镜像，避开 npm 国外超时）
    print("\n=== 2. 安装 mysql2 依赖（淘宝镜像） ===")
    ec, out, err = run(ssh, f"cd {REMOTE_DIR} && npm config set registry https://registry.npmmirror.com && npm install mysql2 --omit=dev --no-audit --no-fund 2>&1 | tail -10", timeout=180)
    if ec != 0:
        print("[X] npm install 失败，尝试本地打包上传")
        sys.exit(1)

    # 3. 杀掉旧 node 进程
    print("\n=== 3. 杀掉旧进程 ===")
    ec, out, _ = run(ssh, "pgrep -f 'node server/index.js' | xargs -r kill -9 2>&1; sleep 1; pgrep -fa 'node server' || echo 'no node process'")
    print(f"  kill exit={ec}")

    # 4. 用 systemd-run 启动（彻底脱离 shell）
    print("\n=== 4. 启动新进程 ===")
    # 写启动脚本
    start_script = """#!/bin/bash
cd /opt/qiqi-wish
exec node server/index.js
"""
    sftp = ssh.open_sftp()
    with sftp.file("/opt/qiqi-wish/start.sh", "w") as f:
        f.write(start_script)
    sftp.chmod("/opt/qiqi-wish/start.sh", 0o755)
    sftp.close()
    print("  [OK] 写入 /opt/qiqi-wish/start.sh")

    # 用一个独立的 channel 跑启动命令，chmod 后立刻关掉（不等 stdout）
    transport = ssh.get_transport()
    chan = transport.open_session(timeout=5)
    chan.settimeout(3)
    chan.exec_command("setsid /opt/qiqi-wish/start.sh </dev/null >/var/log/qiqi-wish.log 2>&1 &")
    # 关键：不要 read()，立刻关闭
    chan.close()
    time.sleep(4)

    # 检查进程
    ec, out, _ = run(ssh, "pgrep -fa 'node server/index.js' | grep -v pgrep || echo 'NOT RUNNING'", timeout=10)
    if 'NOT RUNNING' in out:
        print("[X] 进程没启动！查看日志：")
        run(ssh, "cat /var/log/qiqi-wish.log 2>&1")
        sys.exit(1)
    print(f"[OK] 进程已起: {out.strip()}")

    # 5. 等启动，验证
    print("\n=== 5. 等待启动 + 验证 ===")
    time.sleep(3)
    ec, out, _ = run(ssh, "tail -10 /var/log/qiqi-wish.log 2>&1")
    print("--- 日志 ---")
    print(out)

    # 6. 内网测试
    print("\n=== 6. 内网 API 测试 ===")
    ec, out, _ = run(ssh, "curl -s http://127.0.0.1:3001/api/orders | head -c 500")
    print(f"  GET /api/orders → exit={ec}")
    print(f"  body: {out}")

    # 7. 外网测试
    print("\n=== 7. 外网 API 测试（8.148.237.11） ===")
    try:
        r = subprocess.run(
            ["curl", "-s", "-o", "-", "-w", "\nHTTP_%{http_code}", "http://8.148.237.11:3001/api/orders"],
            capture_output=True, text=True, timeout=15
        )
        print(r.stdout[:500])
        if "HTTP_200" not in r.stdout:
            print("[!] 外网不通，可能需要阿里云安全组开放 3001")
    except Exception as e:
        print(f"[!] 外网测试失败: {e}")

    ssh.close()
    print("\n[OK] 部署完成")

if __name__ == "__main__":
    main()
