# 实时同步远程 SQLite 数据库到本地（每 3 秒一次）
# 用法：.\sync-remote-db-watch.ps1
# 停止：Ctrl+C

$password   = '<SERVER_PASSWORD_REMOVED>'
$remotePath = '/opt/qiqi-wish/data/orders.db'
$sshHost    = 'root@8.148.237.11'
$localDir   = "$PSScriptRoot\data"
$localFile  = "$localDir\remote-orders.db"
$interval   = 3   # 秒

# askpass 注入（避免密码交互）
$askpass = Join-Path $env:TEMP "askpass.bat"
Set-Content -Path $askpass -Value "@echo off`necho $password"
$env:SSH_ASKPASS        = $askpass
$env:SSH_ASKPASS_REQUIRE = 'force'
$env:DISPLAY             = '1'

if (!(Test-Path $localDir)) { New-Item -ItemType Directory -Force -Path $localDir | Out-Null }

# ssh ControlMaster: 第一次输密码后，后续免输
$sshCtl = "$env:TEMP\ssh-ctl-%r@%h:%p"
$commonArgs = @('-o', "ControlMaster=$sshCtl", '-o', 'ControlPersist=600', '-o', 'StrictHostKeyChecking=no')

Write-Host "[watch] 启动实时同步，每 $interval 秒一次。按 Ctrl+C 停止。" -ForegroundColor Cyan

# 首次连接（触发密码输入）
ssh @commonArgs $sshHost "echo connected" 2>&1 | Out-Null

$lastHash = $null
while ($true) {
    $tmpFile = "$localFile.tmp"
    scp @commonArgs "${sshHost}:${remotePath}" $tmpFile 2>$null
    if ($LASTEXITCODE -eq 0) {
        $hash = (Get-FileHash $tmpFile -Algorithm MD5).Hash
        if ($hash -ne $lastHash) {
            Move-Item -Force $tmpFile $localFile
            $size = (Get-Item $localFile).Length
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] ✓ 同步成功 ($size bytes, hash=$hash.Substring(0,8))" -ForegroundColor Green
            $lastHash = $hash
        } else {
            Remove-Item $tmpFile -Force
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] · 无变化" -ForegroundColor DarkGray
        }
    } else {
        Write-Host "[$(Get-Date -Format 'HH:mm:ss')] ✗ 同步失败" -ForegroundColor Red
    }
    Start-Sleep -Seconds $interval
}
