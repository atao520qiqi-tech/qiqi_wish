# SSH 自动化部署脚本
# 用法: powershell -ExecutionPolicy Bypass -File ssh-deploy.ps1

param(
    [string]$Host = "8.148.237.11",
    [string]$User = "root",
    [string]$Pass = "<SERVER_PASSWORD_REMOVED>",
    [string]$LocalProject = "C:\Users\19812\Desktop\WishBoutique"
)

$ErrorActionPreference = "Stop"

# ---------- SSH 连接工具 ----------
function New-SSHConnection {
    Add-Type -Path "$env:ProgramFiles\PowerShell\7\libraries\SSH.NET.dll" -ErrorAction SilentlyContinue
    try {
        $script:ssh = New-Object Renci.SshNet.SshClient($Host, 22, $User, $Pass)
        $script:ssh.Connect()
        Write-Host "✅ SSH 已连接" -ForegroundColor Green
        return $true
    } catch {
        # 尝试加载 GAC 版本
        try {
            $dll = [System.Reflection.Assembly]::LoadWithPartialName("Renci.SshNet")
            $script:ssh = New-Object Renci.SshNet.SshClient($Host, 22, $User, $Pass)
            $script:ssh.Connect()
            Write-Host "✅ SSH 已连接 (GAC)" -ForegroundColor Green
            return $true
        } catch {
            return $false
        }
    }
}

function Invoke-SSH {
    param([string]$Cmd)
    try {
        $result = $script:ssh.CreateCommand($Cmd).Execute()
        return $result
    } catch {
        Write-Host "❌ 命令失败: $Cmd" -ForegroundColor Red
        Write-Host "  错误: $_" -ForegroundColor Red
        return $null
    }
}

function Invoke-SSHOutput {
    param([string]$Cmd)
    $cmdObj = $script:ssh.CreateCommand($Cmd)
    $async = $cmdObj.BeginExecute()
    $reader = New-Object System.IO.StreamReader($cmdObj.OutputStream)
    $output = ""
    while (-not $async.IsCompleted -or -not $reader.EndOfStream) {
        if (-not $reader.EndOfStream) { $output += $reader.ReadToEnd() }
        Start-Sleep -Milliseconds 100
    }
    $output += $reader.ReadToEnd()
    $cmdObj.EndExecute($async)
    if ($cmdObj.Error) { Write-Host "⚠️ stderr: $($cmdObj.Error)" -ForegroundColor Yellow }
    return $output
}

function Write-Step {
    param([string]$Msg)
    Write-Host "" -ForegroundColor Cyan
    Write-Host "━━ $Msg ━━" -ForegroundColor Cyan
}

# ---------- 主流程 ----------
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  琪琪许愿铺 · 服务器一键部署" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. SSH 连接
Write-Step "Step 1: 连接服务器 $Host"
if (-not (New-SSHConnection)) {
    Write-Host "❌ SSH 连接失败（检查网络或密码）" -ForegroundColor Red
    exit 1
}

# 2. 检查 Docker
Write-Step "Step 2: 检查并安装 Docker"
$dockerCheck = Invoke-SSH "which docker"
if (-not $dockerCheck) {
    Write-Host "📦 安装 Docker..." -ForegroundColor Yellow
    Invoke-SSH "dnf install -y docker docker-compose-plugin 2>&1 | tail -5"
    Invoke-SSH "systemctl start docker"
    Invoke-SSH "systemctl enable docker"
    Write-Host "✅ Docker 已安装" -ForegroundColor Green
} else {
    Write-Host "✅ Docker 已存在: $dockerCheck" -ForegroundColor Green
}

# 3. 创建目录
Write-Step "Step 3: 创建项目目录"
Invoke-SSH "mkdir -p /opt/qiqi-wish"
Write-Host "✅ 目录已创建: /opt/qiqi-wish" -ForegroundColor Green

# 4. 上传项目文件（通过 base64 编码传输，避免 scp 密码问题）
Write-Step "Step 4: 上传项目文件"
$files = @(
    @{path="$LocalProject\index.html"; dest="/opt/qiqi-wish/index.html"},
    @{path="$LocalProject\src\app.js"; dest="/opt/qiqi-wish/src/app.js"},
    @{path="$LocalProject\src\style.css"; dest="/opt/qiqi-wish/src/style.css"},
    @{path="$LocalProject\public\sw.js"; dest="/opt/qiqi-wish/public/sw.js"},
    @{path="$LocalProject\public\manifest.webmanifest"; dest="/opt/qiqi-wish/public/manifest.webmanifest"},
    @{path="$LocalProject\server\index.js"; dest="/opt/qiqi-wish/server/index.js"},
    @{path="$LocalProject\package.json"; dest="/opt/qiqi-wish/package.json"}
)

# 创建目录结构
Invoke-SSH "mkdir -p /opt/qiqi-wish/src /opt/qiqi-wish/public /opt/qiqi-wish/server"

$failedFiles = @()
foreach ($f in $files) {
    if (-not (Test-Path $f.path)) {
        Write-Host "⚠️ 跳过（不存在）: $($f.path)" -ForegroundColor Yellow
        continue
    }
    $content = Get-Content $f.path -Raw -Encoding UTF8
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($content))
    # 写入 base64 内容到远程
    $remoteCmd = "echo '$encoded' | base64 -d > $($f.dest)"
    $result = Invoke-SSH $remoteCmd
    if ($LASTEXITCODE -eq 0 -or -not $result) {
        Write-Host "  ✅ $($f.path)" -ForegroundColor Gray
    } else {
        Write-Host "  ❌ $($f.path)" -ForegroundColor Red
        $failedFiles += $f.path
    }
}

# 额外：复制 logo.png
$logoPath = "$LocalProject\android\app\src\main\res\drawable\logo.png"
if (Test-Path $logoPath) {
    $logoBytes = [IO.File]::ReadAllBytes($logoPath)
    $encoded = [Convert]::ToBase64String($logoBytes)
    Invoke-SSH "mkdir -p /opt/qiqi-wish/static"
    Invoke-SSH "echo '$encoded' | base64 -d > /opt/qiqi-wish/static/logo.png"
    Write-Host "  ✅ logo.png" -ForegroundColor Gray
}

# 5. 写入部署文件
Write-Step "Step 5: 生成 Dockerfile / docker-compose.yml / .env"

$dockerfile = @"
FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
"@

$compose = @"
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
"@

$envFile = @"
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
QIQUI_NOTIFY_TO=
PORT=3001
"@

function Upload-Text {
    param($content, $dest)
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($content))
    Invoke-SSH "echo '$encoded' | base64 -d > $dest"
}

Upload-Text $dockerfile "/opt/qiqi-wish/Dockerfile"
Upload-Text $compose "/opt/qiqi-wish/docker-compose.yml"
Upload-Text $envFile "/opt/qiqi-wish/.env"
Write-Host "✅ 部署文件已写入" -ForegroundColor Green

# 6. 构建并启动
Write-Step "Step 6: 构建 Docker 镜像"
Write-Host "   这可能需要 2-3 分钟..." -ForegroundColor Yellow
$buildResult = Invoke-SSHOutput "cd /opt/qiqi-wish && docker compose build 2>&1"
if ($buildResult -match "Successfully built|error|Error") {
    if ($buildResult -match "error|Error") {
        Write-Host "⚠️ 构建输出: $($buildResult[-5..-1] -join '')" -ForegroundColor Yellow
    } else {
        Write-Host "✅ 构建成功" -ForegroundColor Green
    }
}

Write-Step "Step 7: 启动服务"
Invoke-SSH "cd /opt/qiqi-wish && docker compose up -d"
Start-Sleep 5

# 7. 验证
Write-Step "Step 8: 验证服务状态"
$psResult = Invoke-SSHOutput "cd /opt/qiqi-wish && docker compose ps 2>&1"
Write-Host $psResult

$logsResult = Invoke-SSHOutput "cd /opt/qiqi-wish && docker compose logs --tail=10 2>&1"
Write-Host $logsResult

# 本地测试
Write-Step "Step 9: 测试本地连通"
$localTest = Invoke-SSHOutput "curl -s -o /dev/null -w 'HTTP %{http_code}' http://127.0.0.1:3001/ 2>&1"
Write-Host "  本地: $localTest" -ForegroundColor Cyan

$apiTest = Invoke-SSHOutput "curl -s http://127.0.0.1:3001/api/orders 2>&1"
Write-Host "  API: $apiTest" -ForegroundColor Cyan

# 关闭 SSH
$script:ssh.Disconnect()
Write-Host "" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "✅ 服务器部署完成！" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "📡 下一步：开放安全组 3001 端口后，在本机测试：" -ForegroundColor Yellow
Write-Host '   curl -s -o /dev/null -w "HTTP状态: %{http_code}`n" http://8.148.237.11:3001/' -ForegroundColor White
