# 安装 MariaDB（更轻量、原生支持、Aliyun Linux 3 友好）

$askpass = Join-Path $env:TEMP "askpass.bat"
Set-Content -Path $askpass -Value "@echo off`necho <SERVER_PASSWORD_REMOVED>"

$env:SSH_ASKPASS        = $askpass
$env:SSH_ASKPASS_REQUIRE = 'force'
$env:DISPLAY             = '1'

$SSH = "C:\Windows\System32\OpenSSH\ssh.exe"
$SSH_ARGS = @("-o", "StrictHostKeyChecking=no", "root@8.148.237.11")

function Run-Remote([string]$cmd, [int]$timeout = 60) {
    & $SSH @SSH_ARGS $cmd
    if ($LASTEXITCODE -ne 0) { Write-Host "[exit=$LASTEXITCODE]" -ForegroundColor Yellow }
}

Write-Host "=== 安装 mariadb-server ===" -ForegroundColor Cyan
Run-Remote "dnf install -y mariadb-server mariadb 2>&1 | tail -20" 300

Write-Host "`n=== 启动 + 开机自启 ===" -ForegroundColor Cyan
Run-Remote "systemctl enable --now mariadb 2>&1"
Run-Remote "systemctl status mariadb --no-pager -l 2>&1 | head -15"

Write-Host "`n=== 等待 3 秒初始化 ===" -ForegroundColor Cyan
Start-Sleep -Seconds 3

Write-Host "`n=== 版本 ===" -ForegroundColor Cyan
Run-Remote "mariadb --version"

Write-Host "`n=== 初始化数据库（设置 root 密码 + 删测试库） ===" -ForegroundColor Cyan
$initScript = @"
mariadb -uroot <<'SQL'
ALTER USER 'root'@'localhost' IDENTIFIED BY 'WishRoot2026!';
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.global_priv WHERE User='';
DELETE FROM mysql.db WHERE Db IN ('test','test\_%');
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS qiqi_wish CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
SHOW DATABASES;
SQL
"@
Run-Remote $initScript

Write-Host "`n=== 创建应用专用用户（让后端用，权限小） ===" -ForegroundColor Cyan
$userScript = @"
mariadb -uroot -p'WishRoot2026!' <<'SQL'
CREATE USER IF NOT EXISTS 'qiqi_app'@'127.0.0.1' IDENTIFIED BY '<DB_PASSWORD_REMOVED>';
GRANT SELECT, INSERT, UPDATE, DELETE ON qiqi_wish.* TO 'qiqi_app'@'127.0.0.1';
FLUSH PRIVILEGES;
SELECT user, host FROM mysql.user WHERE user='qiqi_app';
SQL
"@
Run-Remote $userScript

Write-Host "`n=== 用 app 用户登录验证 ===" -ForegroundColor Cyan
Run-Remote "mariadb -h127.0.0.1 -uqiqi_app -p'<DB_PASSWORD_REMOVED>' qiqi_wish -e 'SELECT NOW();' 2>&1"

Write-Host "`n=== MySQL 监听端口（应该是 0.0.0.0:3306） ===" -ForegroundColor Cyan
Run-Remote "ss -tlnp 2>/dev/null | grep -E '3306|mysql|maria'"
Run-Remote "cat /etc/my.cnf.d/mariadb-server.cnf 2>/dev/null | grep -E 'bind|skip-net' || echo '使用默认配置'"
