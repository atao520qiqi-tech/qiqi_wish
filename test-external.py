#!/usr/bin/env python3
"""Test external connectivity and configure firewall"""
import sys
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"

ssh = SSHClient()
ssh.set_missing_host_key_policy(AutoAddPolicy())
ssh.connect(HOST, 22, USER, PASS, timeout=15)

def run(cmd, t=30):
    try:
        i, o, e = ssh.exec_command(cmd, timeout=t)
        out = o.read().decode('utf-8', errors='replace')
        err = e.read().decode('utf-8', errors='replace')
        ec = o.channel.recv_exit_status()
        return out, err, ec
    except Exception as ex:
        return '', str(ex), -1

print("=" * 50)
print("External Connectivity Test")
print("=" * 50)

# Test from server using its public IP
out, err, ec = run("curl -s -o /dev/null -w 'STATUS_%{http_code}' http://" + HOST + ":3001/ --connect-timeout 5", 15)
print(f"Server self-test (HTTP): {out.strip()}")

out, err, ec = run("curl -s http://" + HOST + ":3001/api/orders", 10)
print(f"Server self-test (API): {out.strip()}")

# Check listening ports
out, err, ec = run("ss -tlnp 2>/dev/null | grep -E ':(22|3001)'", 10)
print(f"\nListening ports:\n{out}")

# Check iptables
out, err, ec = run("iptables -L -n 2>&1 | head -20", 10)
print(f"\nFirewall (iptables):\n{out}")

# Try opening 3001 in firewall
out, err, ec = run("firewall-cmd --list-ports 2>&1; firewall-cmd --add-port=3001/tcp --permanent 2>&1; firewall-cmd --reload 2>&1", 10)
print(f"\nFirewall cmd: {out}")

# Test external from local
print("\n" + "=" * 50)
print("Test from this Windows machine:")
print("=" * 50)

import urllib.request
import socket

# DNS / IP resolution
try:
    ip = socket.gethostbyname(HOST)
    print(f"DNS resolved: {HOST} -> {ip}")
except Exception as e:
    print(f"DNS resolution failed: {e}")

# Test HTTP
try:
    req = urllib.request.urlopen(f"http://{HOST}:3001/", timeout=5)
    print(f"HTTP from local: {req.status}")
    print(f"Content (first 100 chars): {req.read(100).decode('utf-8', errors='replace')}")
except urllib.error.HTTPError as e:
    print(f"HTTP error: {e.code}")
except urllib.error.URLError as e:
    print(f"URL error: {e.reason}")
    print(">>> This is expected if Aliyun security group port 3001 is not open <<<")
except Exception as e:
    print(f"Error: {e}")

# Test API
try:
    req = urllib.request.urlopen(f"http://{HOST}:3001/api/orders", timeout=5)
    print(f"API from local: {req.read(200).decode('utf-8')}")
except Exception as e:
    print(f"API test failed: {e}")

ssh.close()
