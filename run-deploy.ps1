# 琪琪许愿铺 - SSH 自动化部署
param(
    [string]$Host = "8.148.237.11",
    [string]$User = "root",
    [string]$Pass = "<SERVER_PASSWORD_REMOVED>",
    [string]$LocalProject = "C:\Users\19812\Desktop\WishBoutique"
)

$ErrorActionPreference = "Continue"

function Step { param($m) Write-Host ""; Write-Host ("=" * 50) -ForegroundColor Cyan; Write-Host "  $m" -ForegroundColor Cyan; Write-Host ("=" * 50) -ForegroundColor Cyan }
function OK { param($m) Write-Host "  [OK] $m" -ForegroundColor Green }
function INFO { param($m) Write-Host "  [..] $m" -ForegroundColor Yellow }
function ERR { param($m) Write-Host "  [X] $m" -ForegroundColor Red }

function SSHCmd {
    param($Cmd, $Wait = 15)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "ssh"
    $psi.Arguments = "-o StrictHostKeyChecking=no -o ConnectTimeout=15 ${User}@${Host} `"$Cmd`""
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.WorkingDirectory = $env:TEMP
    $p = [System.Diagnostics.Process]::Start($psi)
    Start-Sleep -Milliseconds 600
    if (!$p.HasExited) { $p.StandardInput.WriteLine($Pass); $p.StandardInput.Close() }
    $p.WaitForExit($Wait * 1000)
    $stdout = $p.StandardOutput.ReadToEnd()
    $exit = $p.ExitCode
    return @{out = $stdout; exit = $exit}
}

# ---- MAIN ----
Write-Host ("=" * 50) -ForegroundColor Cyan
Write-Host "  琪琪许愿铺 - 服务器一键部署" -ForegroundColor Cyan
Write-Host "  目标: $User@$Host" -ForegroundColor Gray
Write-Host ("=" * 50) -ForegroundColor Cyan

# Step 0: 网络测试
Step "Step 0: 网络连通性"
try {
    $ping = Test-Connection -ComputerName $Host -Count 2 -Quiet -ErrorAction Stop
    if ($ping) { OK "服务器可达" } else { ERR "服务器不可达"; exit 1 }
} catch {
    ERR "无法连接: $_"; exit 1
}

# Step 1: 创建目录 + 检查 Docker
Step "Step 1: SSH 连接 + Docker"
$r = SSHCmd "mkdir -p /opt/qiqi-wish"
$r = SSHCmd "docker --version"
if ($r.out -match "Docker version") {
    OK "Docker 已安装: $($r.out.Trim())"
} else {
    INFO "安装 Docker..."
    SSHCmd "dnf install -y docker docker-compose-plugin"
    SSHCmd "systemctl start docker"
    SSHCmd "systemctl enable docker"
    OK "Docker 已安装"
}

# Step 2: 目录结构
Step "Step 2: 创建目录结构"
SSHCmd "mkdir -p /opt/qiqi-wish/src /opt/qiqi-wish/public /opt/qiqi-wish/static /opt/qiqi-wish/server"
OK "目录已创建"

# Step 3: 上传文件
Step "Step 3: 上传项目文件"

$files = @(
    "$LocalProject\index.html|/opt/qiqi-wish/index.html",
    "$LocalProject\src\app.js|/opt/qiqi-wish/src/app.js",
    "$LocalProject\src\style.css|/opt/qiqi-wish/src/style.css",
    "$LocalProject\public\sw.js|/opt/qiqi-wish/public/sw.js",
    "$LocalProject\public\manifest.webmanifest|/opt/qiqi-wish/public/manifest.webmanifest",
    "$LocalProject\server\index.js|/opt/qiqi-wish/server/index.js",
    "$LocalProject\package.json|/opt/qiqi-wish/package.json"
)

foreach ($f in $files) {
    $local = ($f -split '\|')[0]
    $remote = ($f -split '\|')[1]
    if (-not (Test-Path $local)) {
        ERR "不存在: $local"; continue
    }
    $bytes = [IO.File]::ReadAllBytes($local)
    $b64 = [Convert]::ToBase64String($bytes)
    $r = SSHCmd "echo '$b64' | base64 -d > $remote"
    OK "$remote"
}

# 上传 logo
$logo = "$LocalProject\android\app\src\main\res\drawable\logo.png"
if (Test-Path $logo) {
    $bytes = [IO.File]::ReadAllBytes($logo)
    $b64 = [Convert]::ToBase64String($bytes)
    SSHCmd "echo '$b64' | base64 -d > /opt/qiqi-wish/static/logo.png"
    OK "static/logo.png"
}

# Step 4: 写入配置
Step "Step 4: 写入 Dockerfile / docker-compose.yml / .env"

# Dockerfile
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(@"
FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
"@))
SSHCmd "echo '$b64' | base64 -d > /opt/qiqi-wish/Dockerfile"
OK "Dockerfile"

# docker-compose.yml
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(@"
services:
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
"@))
SSHCmd "echo '$b64' | base64 -d > /opt/qiqi-wish/docker-compose.yml"
OK "docker-compose.yml"

# .env
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(@"
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
QIQUI_NOTIFY_TO=
PORT=3001
"@))
SSHCmd "echo '$b64' | base64 -d > /opt/qiqi-wish/.env"
OK ".env"

# Step 5: 构建
Step "Step 5: 构建 Docker 镜像"
INFO "正在构建（需要 2-3 分钟）..."
SSHCmd "cd /opt/qiqi-wish; docker compose build" 180
OK "镜像构建完成"

# Step 6: 启动
Step "Step 6: 启动服务"
SSHCmd "cd /opt/qiqi-wish; docker compose up -d"
Start-Sleep 8
OK "服务已启动"

# Step 7: 验证
Step "Step 7: 验证服务状态"
$r = SSHCmd "cd /opt/qiqi-wish; docker compose ps"
Write-Host $r.out
$r = SSHCmd "cd /opt/qiqi-wish; docker compose logs --tail=10"
Write-Host $r.out

# Step 8: 本地测试
Step "Step 8: 本地连通性测试"
$r = SSHCmd "curl -s -o /dev/null -w HTTP_%{http_code} http://127.0.0.1:3001/"
OK "本地: $($r.out)"
$r = SSHCmd "curl -s http://127.0.0.1:3001/api/orders"
OK "API: $($r.out)"

# Step 9: 外网测试
Step "Step 9: 外网连通性测试"
$r = SSHCmd "curl -s -o /dev/null -w HTTP_%{http_code} http://${Host}:3001/ --connect-timeout 5" 10
if ($r.out -match "HTTP_000|Connection refused|timeout") {
    ERR "外网不可达（需开放安全组 3001 端口）"
    ERR "阿里云控制台 → ECS → 安全组 → 入方向 → 添加 3001/TCP"
} else {
    OK "外网连通: $($r.out)"
}

Write-Host ""
Write-Host ("=" * 50) -ForegroundColor Green
Write-Host "  部署完成！" -ForegroundColor Green
Write-Host ("=" * 50) -ForegroundColor Green
Write-Host ""
Write-Host "  服务地址: http://8.148.237.11:3001" -ForegroundColor Yellow
