#!/usr/bin/env python3
"""Deploy without Docker - direct Node.js + systemd"""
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
    print(f"\n>>> {cmd[:90]}{'...' if len(cmd)>90 else ''}")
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
print("Setup: Direct Node.js + systemd (no Docker)")
print("=" * 50)

# Check Node version
out, err, ec = run("node --version; npm --version", 10)
print(f"Node: {out.strip()}")

# 1. Install Node 22 if needed
if "v22" not in out and "v20" not in out and "v18" not in out:
    print("\nInstalling Node.js 22...")
    run("dnf install -y nodejs npm --nobest 2>&1 | tail -3", 180)

# 2. Stop and remove any docker-compose setup
print("\n=== Cleanup ===")
run("systemctl stop qiqi-wish 2>&1 || true", 10)
run("rm -f /etc/systemd/system/qiqi-wish.service", 10)

# 3. Check /opt/qiqi-wish has all files
print("\n=== Files ===")
run("ls -la /opt/qiqi-wish/ /opt/qiqi-wish/server/ /opt/qiqi-wish/src/ /opt/qiqi-wish/public/", 10)

# 4. Remove Docker files
run("rm -f /opt/qiqi-wish/Dockerfile /opt/qiqi-wish/docker-compose.yml", 10)

# 5. Create systemd service
print("\n=== Creating systemd service ===")
service = """[Unit]
Description=WishBoutique Node Server
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/qiqi-wish
ExecStart=/usr/bin/node server/index.js
Restart=always
RestartSec=5
EnvironmentFile=/opt/qiqi-wish/.env
Environment=NODE_ENV=production

[Install]
WantedBy=multi-user.target
"""

# Write service file via SFTP
from io import BytesIO
sftp = ssh.open_sftp()
with sftp.file("/etc/systemd/system/qiqi-wish.service", "w") as f:
    f.write(service)
print("[OK] Service file created")
sftp.close()

# 6. Reload systemd
run("systemctl daemon-reload", 10)
run("systemctl enable qiqi-wish", 10)

# 7. Start service
print("\n=== Starting service ===")
run("systemctl start qiqi-wish", 30)
time.sleep(3)

# 8. Check status
print("\n=== Service Status ===")
run("systemctl status qiqi-wish --no-pager | head -15", 10)

# 9. Check logs
print("\n=== Logs ===")
run("journalctl -u qiqi-wish --no-pager -n 15", 10)

# 10. Test
print("\n=== Test ===")
out, err, ec = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://127.0.0.1:3001/ --connect-timeout 5", 15)
print(f"Local: {out.strip()}")
out, err, ec = run("curl -s http://127.0.0.1:3001/api/orders", 10)
print(f"API: {out.strip()}")

# 11. External test
print("\n=== External Test ===")
out, err, ec = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://" + HOST + ":3001/ --connect-timeout 5", 15)
print(f"External: {out.strip()}")

# 12. Check if port is listening
print("\n=== Port check ===")
out, err, ec = run("ss -tlnp 2>/dev/null | grep 3001 || netstat -tlnp 2>/dev/null | grep 3001", 10)
print(f"Port 3001: {out.strip() or 'NOT LISTENING'}")

ssh.close()
print("\n" + "=" * 50)
print("DONE")
print("=" * 50)
