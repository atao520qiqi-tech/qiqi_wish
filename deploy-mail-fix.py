#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
琪琪许愿铺 - 邮件收件人修复部署脚本
- 备份服务器现有 .env 与 server/index.js
- 上传新版 server/index.js（接单/完成邮件发琪琪邮箱）
- 在服务器 .env 中追加/更新 QIQUI_NOTIFY_TO=qiqi-email@example.com（保留其他所有配置）
- 重启服务（自动识别 systemd qiqi-wish 或 docker compose）
- 验证服务状态、日志、API
用法: python deploy-mail-fix.py
"""
import sys
import time
from pathlib import Path
from paramiko import SSHClient, AutoAddPolicy

HOST = "8.148.237.11"
USER = "root"
PASS = "<SERVER_PASSWORD_REMOVED>"
LOCAL = Path(r"C:\Users\19812\Desktop\WishBoutique")
REMOTE_DIR = "/opt/qiqi-wish"
QIQUI_MAIL = "qiqi-email@example.com"
STAMP = time.strftime("%Y%m%d-%H%M%S")


def section(m):
    print(f"\n{'='*56}\n  {m}\n{'='*56}", flush=True)


def ok(m):
    print(f"  [OK] {m}", flush=True)


def info(m):
    print(f"  [..] {m}", flush=True)


def warn(m):
    print(f"  [!]  {m}", flush=True)


def run(ssh, cmd, timeout=120):
    try:
        _i, o, e = ssh.exec_command(cmd, timeout=timeout)
        out = o.read().decode("utf-8", errors="replace")
        err = e.read().decode("utf-8", errors="replace")
        ec = o.channel.recv_exit_status()
        return out, err, ec
    except Exception as ex:
        return "", str(ex), -1


def main():
    section("Step 0: SSH 连接")
    ssh = SSHClient()
    ssh.set_missing_host_key_policy(AutoAddPolicy())
    ssh.connect(HOST, 22, USER, PASS, timeout=15)
    ok(f"已连接 {USER}@{HOST}")

    # ---------- Step 1: 摸底 ----------
    section("Step 1: 服务器现状")
    out, _, _ = run(ssh, "node --version 2>/dev/null; echo ---; "
                         "systemctl is-active qiqi-wish 2>/dev/null || echo no-systemd; "
                         "echo ---; docker ps --format '{{.Names}}' 2>/dev/null || echo no-docker; "
                         "echo ---; ls -la /opt/qiqi-wish/ 2>/dev/null || echo NO_DIR")
    print(out)

    use_systemd = "active" in run(ssh, "systemctl is-active qiqi-wish 2>/dev/null")[0]
    use_docker = "qiqi-wish-app" in run(ssh, "docker ps --format '{{.Names}}' 2>/dev/null")[0]
    info(f"部署方式: systemd={use_systemd}, docker={use_docker}")

    # ---------- Step 2: 备份 ----------
    section("Step 2: 备份现有文件")
    run(ssh, f"cp -a {REMOTE_DIR}/.env {REMOTE_DIR}/.env.bak-{STAMP} 2>/dev/null; "
             f"cp -a {REMOTE_DIR}/server/index.js {REMOTE_DIR}/server/index.js.bak-{STAMP} 2>/dev/null")
    out, _, _ = run(ssh, f"ls -la {REMOTE_DIR}/.env.bak-{STAMP} {REMOTE_DIR}/server/index.js.bak-{STAMP}")
    print(out)
    ok("备份完成")

    # ---------- Step 3: 更新 .env（保留现有配置，只加/改 QIQUI_NOTIFY_TO）----------
    section("Step 3: 更新 .env")
    sftp = ssh.open_sftp()
    env_path = f"{REMOTE_DIR}/.env"
    try:
        with sftp.file(env_path, "r") as f:
            env_content = f.read().decode("utf-8")
        ok("已读取服务器现有 .env")
    except IOError:
        warn("服务器无 .env，将基于本地 .env 创建")
        env_content = (LOCAL / ".env").read_text(encoding="utf-8")

    lines = env_content.splitlines()
    new_lines, found = [], False
    for line in lines:
        if line.strip().startswith("QIQUI_NOTIFY_TO="):
            new_lines.append(f"QIQUI_NOTIFY_TO={QIQUI_MAIL}")
            found = True
        else:
            new_lines.append(line)
    if not found:
        # 在 ORDER_NOTIFY_TO 行后面插入，保持分组清晰
        final = []
        for line in new_lines:
            final.append(line)
            if line.strip().startswith("ORDER_NOTIFY_TO="):
                final.append(f"# 琪琪（女友）邮箱：男友接单/完成后的通知发到这里")
                final.append(f"QIQUI_NOTIFY_TO={QIQUI_MAIL}")
        new_lines = final
    new_env = "\n".join(new_lines).rstrip("\n") + "\n"
    with sftp.file(env_path, "w") as f:
        f.write(new_env)
    ok(f".env 已更新（QIQUI_NOTIFY_TO={QIQUI_MAIL}）")

    # 打印脱敏后的 .env 供核对
    print("  --- .env 当前内容（密码脱敏）---")
    for line in new_env.splitlines():
        if line.strip().startswith(("SMTP_PASS=", "DB_PASS=")) and "=" in line and line.split("=", 1)[1].strip():
            k = line.split("=", 1)[0]
            print(f"  {k}=********")
        else:
            print("  " + line)

    # ---------- Step 4: 上传新 server/index.js ----------
    section("Step 4: 上传新版 server/index.js")
    local_index = LOCAL / "server" / "index.js"
    sftp.put(str(local_index), f"{REMOTE_DIR}/server/index.js")
    sftp.close()
    ok("server/index.js 已上传")
    out, _, _ = run(ssh, f"node --check {REMOTE_DIR}/server/index.js && echo SYNTAX_OK")
    if "SYNTAX_OK" not in out:
        warn("远端语法检查失败，回滚!")
        run(ssh, f"cp -a {REMOTE_DIR}/server/index.js.bak-{STAMP} {REMOTE_DIR}/server/index.js")
        print(out)
        sys.exit(1)
    ok("远端语法检查通过")

    # ---------- Step 5: 重启服务 ----------
    section("Step 5: 重启服务")
    if use_systemd:
        out, err, ec = run(ssh, "systemctl restart qiqi-wish && systemctl is-active qiqi-wish", 60)
        print(out or err)
        ok("systemd 服务已重启" if "active" in out else "服务状态异常，请检查日志")
    elif use_docker:
        out, err, ec = run(ssh, f"cd {REMOTE_DIR} && docker compose up -d --build 2>&1 | tail -5", 300)
        print(out or err)
        ok("docker 服务已重建")
    else:
        warn("未识别到 systemd/docker 服务，尝试直接重启 node 进程")
        run(ssh, "pkill -f 'node server/index.js' 2>/dev/null; sleep 1; "
                 f"cd {REMOTE_DIR} && nohup node server/index.js > /opt/qiqi-wish/server.log 2>&1 &", 15)
        ok("已尝试 nohup 启动")
    time.sleep(6)

    # ---------- Step 6: 验证 ----------
    section("Step 6: 验证")
    if use_systemd:
        out, _, _ = run(ssh, "journalctl -u qiqi-wish --no-pager -n 20")
        print("--- 服务日志 ---")
        print(out)
    out, _, _ = run(ssh, "ss -tlnp | grep 3001 || echo NOT_LISTENING")
    print("端口监听:", out.strip())
    out, _, _ = run(ssh, "curl -s -o /dev/null -w 'HTTP_%{http_code}' http://127.0.0.1:3001/ --connect-timeout 5")
    print("本机首页:", out.strip())
    out, _, _ = run(ssh, "curl -s http://127.0.0.1:3001/api/stats --connect-timeout 5")
    print("API /api/stats:", out.strip()[:200])
    out, _, _ = run(ssh, "curl -s -o /dev/null -w 'HTTP_%{http_code}' http://8.148.237.11:3001/ --connect-timeout 6")
    print("外网访问:", out.strip())

    ssh.close()
    section("部署完成")
    print(f"  备份文件: .env.bak-{STAMP} / server/index.js.bak-{STAMP}（位于 {REMOTE_DIR}）")
    print(f"  下次男友接单时，邮件将发送至: {QIQUI_MAIL}")


if __name__ == "__main__":
    main()
