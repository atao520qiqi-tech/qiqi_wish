#!/usr/bin/env python3
"""Install Docker using Aliyun mirror"""
import sys, time
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"

ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)
print("[OK] SSH connected\n")

def run(cmd, t=300):
    print(f"\n>>> {cmd[:80]}{'...' if len(cmd)>80 else ''}")
    try:
        i, o, e = ssh.exec_command(cmd, timeout=t)
        out = o.read().decode('utf-8', errors='replace')
        err = e.read().decode('utf-8', errors='replace')
        ec = o.channel.recv_exit_status()
        if out: print(out[-2000:])
        if err and ec != 0: print("STDERR:", err[-1000:])
        return out, err, ec
    except Exception as ex:
        print(f"ERROR: {ex}")
        return '', str(ex), -1

print("=" * 50)
print("Method 1: Install docker via dnf repo")
print("=" * 50)

# Check if docker repo exists
out, err, ec = run("dnf repolist 2>&1 | head -20", 30)
print(out)

# Try installing docker with explicit package name
print("\n=== Try 'podman-docker' or 'docker-ce' ===")
run("dnf search docker 2>&1 | head -20", 60)

# Use Aliyun Docker installation script
print("\n" + "=" * 50)
print("Method 2: Use Aliyun mirror script")
print("=" * 50)

# Download and run Aliyun docker install script
run("curl -fsSL https://get.docker.com -o /tmp/get-docker.sh", 60)
run("bash /tmp/get-docker.sh --mirror Aliyun 2>&1 | tail -20", 300)

# Try starting docker
print("\n=== Starting Docker ===")
run("systemctl daemon-reload", 30)
run("systemctl enable --now docker", 30)
time.sleep(3)

# Verify
out, err, ec = run("which docker; docker --version 2>&1", 10)
print(f"\nDocker check: {out}")

if "Docker version" in out:
    print("[OK] Docker installed successfully!")
else:
    # Try alternative: install via dnf with --nobest
    print("\n=== Fallback: install via dnf with --nobest ===")
    run("dnf install -y docker --nobest 2>&1 | tail -10", 300)
    run("systemctl enable --now docker", 30)
    time.sleep(3)
    out, err, ec = run("which docker; docker --version 2>&1", 10)
    print(f"Docker check: {out}")

ssh.close()
