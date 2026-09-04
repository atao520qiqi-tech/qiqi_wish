# 用 SSH_ASKPASS 注入密码，避免被卡住
# 用法：.\sync-remote-db.ps1

$password   = '<SERVER_PASSWORD_REMOVED>'
$remotePath = '/opt/qiqi-wish/data/orders.db'
$sshHost    = 'root@8.148.237.11'
$localDir   = "$PSScriptRoot\data"
$localFile  = "$localDir\remote-orders.db"

# 1. 写一个临时 askpass 脚本
$askpass = Join-Path $env:TEMP "askpass.bat"
Set-Content -Path $askpass -Value "@echo off`necho $password"

# 2. 注入到 scp
$env:SSH_ASKPASS        = $askpass
$env:SSH_ASKPASS_REQUIRE = 'force'
$env:DISPLAY             = '1'

# 3. 确保目录存在
if (!(Test-Path $localDir)) { New-Item -ItemType Directory -Force -Path $localDir | Out-Null }

Write-Host "[sync] 正在从 ${sshHost}:${remotePath} 拉取..." -ForegroundColor Cyan
scp -o StrictHostKeyChecking=no "${sshHost}:${remotePath}" $localFile
if ($LASTEXITCODE -eq 0) {
    $size = (Get-Item $localFile).Length
    Write-Host "[sync] 成功 → $localFile ($size bytes)" -ForegroundColor Green
} else {
    Write-Host "[sync] 失败" -ForegroundColor Red
}
