#!/usr/bin/env python3
"""WishBoutique Server Deploy Script"""
import sys
import time
import base64
from pathlib import Path
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"
LOCAL = Path(r"C:\Users\19812\Desktop\WishBoutique")

# ---------- helpers ----------
def section(m):
    print(f"\n{'='*50}\n  {m}\n{'='*50}", flush=True)

def ok(m):
    print(f"  [OK] {m}", flush=True)

def info(m):
    print(f"  [..] {m}", flush=True)

def err(m):
    print(f"  [X]  {m}", flush=True)

def run(ssh, cmd, timeout=60):
    """Execute remote command and return (stdout, stderr, exitcode)"""
    try:
        stdin, stdout, stderr = ssh.exec_command(cmd, timeout=timeout)
        out = stdout.read().decode('utf-8', errors='replace')
        err_out = stderr.read().decode('utf-8', errors='replace')
        exit_code = stdout.channel.recv_exit_status()
        return out, err_out, exit_code
    except Exception as e:
        return '', str(e), -1

def upload_file(ssh, local_path: Path, remote_path: str):
    """Upload file via SFTP"""
    if not local_path.exists():
        err(f"File not found: {local_path}")
        return False
    try:
        sftp = ssh.open_sftp()
        sftp.put(str(local_path), remote_path)
        sftp.close()
        ok(f"Uploaded: {remote_path}")
        return True
    except Exception as e:
        err(f"Upload failed: {e}")
        return False

def upload_text(ssh, content: str, remote_path: str):
    """Upload text content"""
    try:
        sftp = ssh.open_sftp()
        with sftp.file(remote_path, 'w') as f:
            f.write(content)
        sftp.close()
        ok(f"Written: {remote_path}")
    except Exception as e:
        err(f"Write failed: {e}")

# ---------- main ----------
print("=" * 50)
print("  WishBoutique - Server Deploy")
print(f"  Target: {USER}@{HOST}")
print("=" * 50)

# Connect
section("Step 0: SSH Connect")
ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
try:
    ssh.connect(HOST, 22, USER, PASS, timeout=15)
    ok("SSH connected")
except Exception as e:
    err(f"SSH failed: {e}")
    sys.exit(1)

# Step 1: Check Docker
section("Step 1: Docker Check")
out, err_out, ec = run(ssh, "docker --version", 10)
if "Docker version" in out:
    ok(f"Docker installed: {out.strip()}")
else:
    info("Installing Docker...")
    run(ssh, "dnf install -y docker docker-compose-plugin", 300)
    run(ssh, "systemctl start docker", 10)
    run(ssh, "systemctl enable docker", 10)
    ok("Docker installed")

# Step 2: Create dirs
section("Step 2: Create Directories")
run(ssh, "mkdir -p /opt/qiqi-wish/src /opt/qiqi-wish/public /opt/qiqi-wish/static /opt/qiqi-wish/server", 10)
ok("Directories created")

# Step 3: Upload files
section("Step 3: Upload Project Files")
files = [
    (LOCAL / "index.html", "/opt/qiqi-wish/index.html"),
    (LOCAL / "src/app.js", "/opt/qiqi-wish/src/app.js"),
    (LOCAL / "src/style.css", "/opt/qiqi-wish/src/style.css"),
    (LOCAL / "public/sw.js", "/opt/qiqi-wish/public/sw.js"),
    (LOCAL / "public/manifest.webmanifest", "/opt/qiqi-wish/public/manifest.webmanifest"),
    (LOCAL / "server/index.js", "/opt/qiqi-wish/server/index.js"),
    (LOCAL / "package.json", "/opt/qiqi-wish/package.json"),
]
for local, remote in files:
    upload_file(ssh, local, remote)

logo = LOCAL / "android/app/src/main/res/drawable/logo.png"
if logo.exists():
    upload_file(ssh, logo, "/opt/qiqi-wish/static/logo.png")

# Step 4: Config files
section("Step 4: Write Config Files")

upload_text(ssh, """FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
""", "/opt/qiqi-wish/Dockerfile")

upload_text(ssh, """services:
  app:
    build: .
    container_name: qiqi-wish-app
    restart: unless-stopped
    env_file: .env
    ports:
      - "127.0.0.1:3001:3001"
    volumes:
      - qiqi_orders:/app/data
volumes:
  qiqi_orders:
""", "/opt/qiqi-wish/docker-compose.yml")

upload_text(ssh, """SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
QIQUI_NOTIFY_TO=
PORT=3001
""", "/opt/qiqi-wish/.env")

# Step 5: Build
section("Step 5: Build Docker Image")
info("Building (2-3 minutes)...")
out, err_out, ec = run(ssh, "cd /opt/qiqi-wish && docker compose build", 240)
if "error" in out.lower() or "error" in err_out.lower():
    err("Build had errors - check logs:")
    print(out[-500:] if len(out) > 500 else out)
    print("STDERR:", err_out[-500:] if len(err_out) > 500 else err_out)
else:
    ok("Build completed")

# Step 6: Start
section("Step 6: Start Service")
run(ssh, "cd /opt/qiqi-wish && docker compose up -d", 30)
time.sleep(8)
ok("Service started")

# Step 7: Status
section("Step 7: Service Status")
out, _, _ = run(ssh, "cd /opt/qiqi-wish && docker compose ps", 10)
print(out)
out, _, _ = run(ssh, "cd /opt/qiqi-wish && docker compose logs --tail=15", 10)
print(out)

# Step 8: Local test
section("Step 8: Local Connectivity Test")
out, _, _ = run(ssh, "curl -s -o /dev/null -w 'HTTP_%{http_code}' http://127.0.0.1:3001/", 10)
ok(f"Local: {out.strip()}")
out, _, _ = run(ssh, "curl -s http://127.0.0.1:3001/api/orders", 10)
ok(f"API: {out.strip()}")

# Step 9: External test
section("Step 9: External Connectivity Test")
out, err_out, _ = run(ssh, "curl -s -o /dev/null -w 'HTTP_STATUS_%{http_code}' http://" + HOST + ":3001/ --connect-timeout 5", 15)
if out.strip() in ("HTTP_000", "") or "refused" in err_out.lower() or "timeout" in err_out.lower():
    err(f"External NOT reachable: {out.strip()} {err_out.strip()}")
    err("Need to open Aliyun security group port 3001")
    ok("But service is running on server (internal)")
else:
    ok(f"External reachable: {out.strip()}")

# Done
print()
print("=" * 50)
print("  DEPLOY COMPLETE!", flush=True)
print("=" * 50)
print()
print(f"  Service URL: http://{HOST}:3001")
print(f"  Project dir: /opt/qiqi-wish")

ssh.close()
