# SSH 环境探测 + 安装 MySQL 的脚本

$askpass = Join-Path $env:TEMP "askpass.bat"
Set-Content -Path $askpass -Value "@echo off`necho <SERVER_PASSWORD_REMOVED>"

$env:SSH_ASKPASS        = $askpass
$env:SSH_ASKPASS_REQUIRE = 'force'
$env:DISPLAY             = '1'

$SSH = "C:\Windows\System32\OpenSSH\ssh.exe"
$SSH_ARGS = @("-o", "StrictHostKeyChecking=no", "root@8.148.237.11")

function Run-Remote([string]$cmd) {
    & $SSH @SSH_ARGS $cmd
    if ($LASTEXITCODE -ne 0) { Write-Host "[exit=$LASTEXITCODE]" -ForegroundColor Red }
}

Write-Host "=== 1. 检查已有 mysql/mariadb ===" -ForegroundColor Cyan
Run-Remote "which mysqld mysql mariadb 2>&1"
Run-Remote "ls /usr/sbin/mysqld /usr/bin/mysql /usr/bin/mariadb 2>&1"
Run-Remote "rpm -qa 2>/dev/null | grep -iE 'mysql|mariadb' | head -5"

Write-Host "`n=== 2. 监听端口 ===" -ForegroundColor Cyan
Run-Remote "ss -tlnp 2>/dev/null || netstat -tlnp 2>/dev/null | head -20"

Write-Host "`n=== 3. /opt/qiqi-wish 内容 ===" -ForegroundColor Cyan
Run-Remote "ls -la /opt/qiqi-wish/ 2>&1"

Write-Host "`n=== 4. 后端是否在跑 ===" -ForegroundColor Cyan
Run-Remote "ps aux 2>/dev/null | grep -E 'node|qiqi' | grep -v grep | head -5"

Write-Host "`n=== 5. 系统版本 ===" -ForegroundColor Cyan
Run-Remote "cat /etc/os-release 2>&1 | head -8"
Run-Remote "uname -a"
