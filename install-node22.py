#!/usr/bin/env python3
"""Install Node.js 22 from NodeSource"""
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
        if out: print(out[-1500:])
        if err and ec != 0: print("STDERR:", err[-800:])
        return out, err, ec
    except Exception as ex:
        print(f"ERROR: {ex}")
        return '', str(ex), -1

# Stop service
print("=== Stop service ===")
run("systemctl stop qiqi-wish", 10)

# 1. Install Node.js 22 via NodeSource
print("\n=== Installing Node.js 22 ===")
run("dnf remove -y nodejs npm 2>&1 | tail -3", 60)
run("dnf clean all", 30)

# Try NodeSource
print("\n>>> Try NodeSource repository...")
run("curl -fsSL https://rpm.nodesource.com/setup_22.x -o /tmp/nodesetup.sh", 60)
out, err, ec = run("bash /tmp/nodesetup.sh 2>&1 | tail -10", 120)
print(out[-500:])

out, err, ec = run("dnf install -y nodejs 2>&1 | tail -5", 240)
print(out[-1000:])

# Verify
print("\n=== Verify Node version ===")
out, err, ec = run("node --version; npm --version", 10)
print(f"Node: {out.strip()}")

# If still v20, try alternative
if "v22" not in out:
    print("\n=== Try: download binary directly ===")
    # Download Node 22 binary
    run("cd /opt && curl -fsSL https://nodejs.org/dist/v22.11.0/node-v22.11.0-linux-x64.tar.xz -o node22.tar.xz", 120)
    run("cd /opt && tar -xJf node22.tar.xz", 30)
    run("ln -sf /opt/node-v22.11.0-linux-x64/bin/node /usr/local/bin/node", 5)
    run("ln -sf /opt/node-v22.11.0-linux-x64/bin/npm /usr/local/bin/npm", 5)
    run("ln -sf /opt/node-v22.11.0-linux-x64/bin/npx /usr/local/bin/npx", 5)
    out, err, ec = run("node --version; npm --version", 10)
    print(f"Node after binary install: {out.strip()}")

# 2. Restart service
print("\n=== Restart service ===")
run("systemctl daemon-reload", 10)
run("systemctl start qiqi-wish", 30)
time.sleep(3)

# 3. Status
print("\n=== Status ===")
run("systemctl status qiqi-wish --no-pager | head -10", 10)
run("journalctl -u qiqi-wish --no-pager -n 10", 10)

# 4. Test
print("\n=== Test ===")
out, err, ec = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://127.0.0.1:3001/ --connect-timeout 5", 15)
print(f"Local: {out.strip()}")
out, err, ec = run("curl -s http://127.0.0.1:3001/api/orders", 10)
print(f"API: {out.strip()}")

ssh.close()
