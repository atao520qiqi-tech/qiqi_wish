#!/usr/bin/env python3
"""Re-install Docker properly"""
import sys
import time
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"

ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)
print("[OK] SSH connected\n")

def run(cmd, t=300):
    print(f"\n>>> {cmd[:100]}{'...' if len(cmd)>100 else ''}")
    try:
        i, o, e = ssh.exec_command(cmd, timeout=t)
        out = o.read().decode('utf-8', errors='replace')
        err = e.read().decode('utf-8', errors='replace')
        ec = o.channel.recv_exit_status()
        if out: print(out[-2000:])
        if err: print("STDERR:", err[-1000:])
        return out, err, ec
    except Exception as ex:
        print(f"ERROR: {ex}")
        return '', str(ex), -1

# 1. Install Docker
print("=" * 50)
print("Installing Docker...")
print("=" * 50)
run("dnf install -y docker docker-compose-plugin 2>&1 | tail -10", 300)

# 2. Start Docker service
print("\n" + "=" * 50)
print("Starting Docker...")
print("=" * 50)
run("systemctl start docker", 30)
run("systemctl enable docker", 30)
time.sleep(3)

# 3. Verify docker is available
print("\n" + "=" * 50)
print("Verifying Docker...")
print("=" * 50)
out, err, ec = run("which docker", 10)
print(f"which docker: {out.strip()}")
out, err, ec = run("docker --version", 10)
print(f"docker --version: {out.strip()}")

# 4. Check status
run("systemctl status docker --no-pager | head -10", 10)

# 5. Now build
print("\n" + "=" * 50)
print("Building Docker Image...")
print("=" * 50)
out, err, ec = run("cd /opt/qiqi-wish && docker compose build 2>&1", 300)
if "error" in (out + err).lower() and "successfully" not in out.lower():
    print("BUILD ERRORS:")
    print(out[-1500:])
else:
    print(out[-500:])

# 6. Start
print("\n" + "=" * 50)
print("Starting service...")
print("=" * 50)
run("cd /opt/qiqi-wish && docker compose up -d 2>&1", 30)
time.sleep(8)

# 7. Check status
print("\n" + "=" * 50)
print("Service Status:")
print("=" * 50)
run("cd /opt/qiqi-wish && docker compose ps", 10)
run("cd /opt/qiqi-wish && docker compose logs --tail=20", 10)

# 8. Test
print("\n" + "=" * 50)
print("Test Connectivity:")
print("=" * 50)
out, _, _ = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://127.0.0.1:3001/ --connect-timeout 5", 15)
print(f"Local: {out.strip()}")
out, _, _ = run("curl -s http://127.0.0.1:3001/api/orders", 10)
print(f"API: {out.strip()}")

# 9. External test
print("\n" + "=" * 50)
print("External Test:")
print("=" * 50)
out, err, _ = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://" + HOST + ":3001/ --connect-timeout 5", 15)
if "000" in out or "refused" in err.lower():
    print(f"[X]  External NOT reachable (security group may not be open)")
    print(f"     Local result: {out.strip()}")
    print(f"     Error: {err.strip()}")
else:
    print(f"[OK] External: {out.strip()}")

ssh.close()
print("\n" + "=" * 50)
print("DONE")
print("=" * 50)
