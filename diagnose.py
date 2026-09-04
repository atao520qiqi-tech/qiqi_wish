#!/usr/bin/env python3
"""Diagnose why container is not running"""
import sys
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"

ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)
print("[OK] SSH connected\n")

def run(cmd, t=30):
    try:
        i, o, e = ssh.exec_command(cmd, timeout=t)
        out = o.read().decode('utf-8', errors='replace')
        err = e.read().decode('utf-8', errors='replace')
        ec = o.channel.recv_exit_status()
        return out, err, ec
    except Exception as ex:
        return '', str(ex), -1

print("=== Directory listing ===")
out, err, _ = run("ls -la /opt/qiqi-wish/")
print(out)
print(err)

print("\n=== Docker compose ps (verbose) ===")
out, err, _ = run("cd /opt/qiqi-wish && docker compose ps -a")
print(out)
print(err)

print("\n=== Docker container ls ===")
out, err, _ = run("docker ps -a")
print(out)

print("\n=== Docker images ===")
out, err, _ = run("docker images")
print(out)

print("\n=== Docker compose logs ===")
out, err, _ = run("cd /opt/qiqi-wish && docker compose logs --tail=30")
print(out)
print(err)

print("\n=== Dockerfile content ===")
out, err, _ = run("cat /opt/qiqi-wish/Dockerfile")
print(out)

print("\n=== package.json ===")
out, err, _ = run("cat /opt/qiqi-wish/package.json")
print(out)

print("\n=== server/index.js exists? ===")
out, err, _ = run("ls -la /opt/qiqi-wish/server/")
print(out)

ssh.close()
