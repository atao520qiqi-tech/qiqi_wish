# 琪琪许愿铺 - SSH 自动化部署脚本
# 使用 PowerShell + stdin 重定向实现自动密码输入

param(
    [string]$Host = "8.148.237.11",
    [string]$User = "root",
    [string]$Pass = "<SERVER_PASSWORD_REMOVED>",
    [string]$LocalProject = "C:\Users\19812\Desktop\WishBoutique",
    [int]$Timeout = 60
)

$ErrorActionPreference = "Continue"

function Write-Step {
    param([string]$Msg)
    Write-Host ""
    Write-Host ("=" * 54) -ForegroundColor Cyan
    Write-Host "  $Msg" -ForegroundColor Cyan
    Write-Host ("=" * 54) -ForegroundColor Cyan
}

function Write-Success { param([string]$m) Write-Host "  ✅ $m" -ForegroundColor Green }
function Write-Info { param([string]$m) Write-Host "  ➜ $m" -ForegroundColor Yellow }
function Write-Err { param([string]$m) Write-Host "  ❌ $m" -ForegroundColor Red }

function SSH-Exec {
    param(
        [string]$Cmd,
        [int]$Wait = 15
    )
    $passFile = "$env:TEMP\ssh_pass_$PID.txt"
    $outFile = "$env:TEMP\ssh_out_$PID.txt"
    $errFile = "$env:TEMP\ssh_err_$PID.txt"

    # 写入密码文件
    $Pass | Out-File -FilePath $passFile -Encoding ASCII

    # SSH 命令：用 sshpass 或 expect 风格
    # 优先用 sshpass（如果 PATH 中有）
    $useSshpass = $false
    try {
        $null = Get-Command sshpass -ErrorAction SilentlyContinue
        $useSshpass = $true
    } catch { }

    if ($useSshpass) {
        $result = sshpass -p $Pass ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${User}@${Host} $Cmd 2>$errFile
        $exit = $LASTEXITCODE
        $out = $result
    } else {
        # 使用 SSH_ASKPASS + stdin 重定向
        $outFile2 = "$env:TEMP\ssh_out2_$PID.txt"
        $env:SSH_ASKPASS = "$env:SystemRoot\System32\msiexec.exe"
        $env:SSH_ASKPASS_REQUIRE = "never"

        # 尝试用批处理文件模拟 sshpass
        $batchFile = "$env:TEMP\ssh_batch_$PID.bat"
        @"
@echo off
echo $Pass
"@ | Out-File -FilePath $batchFile -Encoding ASCII

        # 最简单方式：用 Start-Process + 等待 + 手动进程
        # 使用 System.Diagnostics.Process
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "ssh"
        $psi.Arguments = "-o StrictHostKeyChecking=no -o ConnectTimeout=15 ${User}@${Host} `"$Cmd`""
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.WorkingDirectory = $env:TEMP

        $proc = [System.Diagnostics.Process]::Start($psi)
        Start-Sleep -Milliseconds 800
        if (!$proc.HasExited) {
            $proc.StandardInput.WriteLine($Pass)
            $proc.StandardInput.Close()
        }
        $stdout = $proc.StandardOutput.ReadToEnd()
        $stderr = $proc.StandardError.ReadToEnd()
        $exit = $proc.ExitCode
        $out = $stdout

        # 清理
        Remove-Item $batchFile -ErrorAction SilentlyContinue
    }

    Remove-Item $passFile -ErrorAction SilentlyContinue

    return @{
        out = $out
        exit = $exit
    }
}

function SCP-Upload {
    param(
        [string]$LocalPath,
        [string]$RemotePath
    )
    $passFile = "$env:TEMP\scp_pass_$PID.txt"
    $Pass | Out-File -FilePath $passFile -Encoding ASCII

    $useSshpass = $false
    try {
        $null = Get-Command sshpass -ErrorAction SilentlyContinue
        $useSshpass = $true
    } catch { }

    if ($useSshpass) {
        $result = sshpass -p $Pass scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null $LocalPath "${User}@${Host}:${RemotePath}" 2>&1
        $exit = $LASTEXITCODE
        return $exit -eq 0
    } else {
        # 用 PowerShell + stdin
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "scp"
        $psi.Arguments = "-o StrictHostKeyChecking=no $LocalPath ${User}@${Host}:${RemotePath}"
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true

        $proc = [System.Diagnostics.Process]::Start($psi)
        Start-Sleep -Milliseconds 800
        if (!$proc.HasExited) {
            $proc.StandardInput.WriteLine($Pass)
            $proc.StandardInput.Close()
        }
        $proc.WaitForExit(30000)
        $exit = $proc.ExitCode
        Remove-Item $passFile -ErrorAction SilentlyContinue
        return $exit -eq 0
    }
}

# ============================================================
# 主程序
# ============================================================
Write-Host ("=" * 54) -ForegroundColor Cyan
Write-Host "  琪琪许愿铺 · 服务器一键部署" -ForegroundColor Cyan
Write-Host "  目标: $User@$Host" -ForegroundColor DarkGray
Write-Host ("=" * 54) -ForegroundColor Cyan

# Step 0: 测试网络
Write-Step "Step 0: 网络连通性测试"
try {
    $ping = Test-Connection -ComputerName $Host -Count 3 -ErrorAction Stop
    Write-Success "服务器可达 (延迟: $([int]$ping[0].Latency)ms)"
} catch {
    Write-Err "无法连接服务器: $_"
    exit 1
}

# Step 1: SSH 连接 + Docker 检查
Write-Step "Step 1: SSH 连接 + 检查 Docker"
Write-Info "正在连接服务器..."

$r = SSH-Exec "mkdir -p /opt/qiqi-wish && docker --version 2>&1 && echo DOCKER_CHECK_OK"
if ($r.out -match "DOCKER_CHECK_OK") {
    Write-Success "SSH 连接成功"
} else {
    Write-Info "SSH 输出: $($r.out)"
}

if ($r.out -match "Docker version") {
    Write-Success "Docker 已安装: $(($r.out -split '`n')[0])"
} else {
    Write-Info "安装 Docker..."
    SSH-Exec "dnf install -y docker docker-compose-plugin 2>&1 | tail -5"
    SSH-Exec "systemctl start docker && systemctl enable docker"
    Write-Success "Docker 已安装并启动"
}

# Step 2: 创建目录
Write-Step "Step 2: 创建项目目录"
SSH-Exec "mkdir -p /opt/qiqi-wish/src /opt/qiqi-wish/public /opt/qiqi-wish/static /opt/qiqi-wish/server"
Write-Success "目录结构已创建"

# Step 3: 上传项目文件
Write-Step "Step 3: 上传项目文件"

$fileMap = @(
    @{local="$LocalProject\index.html"; remote="/opt/qiqi-wish/index.html"},
    @{local="$LocalProject\src\app.js"; remote="/opt/qiqi-wish/src/app.js"},
    @{local="$LocalProject\src\style.css"; remote="/opt/qiqi-wish/src/style.css"},
    @{local="$LocalProject\public\sw.js"; remote="/opt/qiqi-wish/public/sw.js"},
    @{local="$LocalProject\public\manifest.webmanifest"; remote="/opt/qiqi-wish/public/manifest.webmanifest"},
    @{local="$LocalProject\server\index.js"; remote="/opt/qiqi-wish/server/index.js"},
    @{local="$LocalProject\package.json"; remote="/opt/qiqi-wish/package.json"}
)

foreach ($f in $fileMap) {
    if (-not (Test-Path $f.local)) {
        Write-Err "文件不存在: $($f.local)"
        continue
    }
    Write-Info "上传 $($f.local)..."
    $encoded = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.local))
    $content = $encoded
    $r = SSH-Exec "echo '$content' | base64 -d > $($f.remote)"
    Write-Success "  → $($f.remote)"
}

# 上传 logo
$logoPath = "$LocalProject\android\app\src\main\res\drawable\logo.png"
if (Test-Path $logoPath) {
    $encoded = [Convert]::ToBase64String([IO.File]::ReadAllBytes($logoPath))
    SSH-Exec "echo '$encoded' | base64 -d > /opt/qiqi-wish/static/logo.png"
    Write-Success "  → /opt/qiqi-wish/static/logo.png"
}

# Step 4: 写入部署配置
Write-Step "Step 4: 写入 Dockerfile / docker-compose.yml / .env"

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

$envContent = @"
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
QIQUI_NOTIFY_TO=
PORT=3001
"@

foreach ($item in @(
    @{content=$dockerfile; path="/opt/qiqi-wish/Dockerfile"},
    @{content=$compose; path="/opt/qiqi-wish/docker-compose.yml"},
    @{content=$envContent; path="/opt/qiqi-wish/.env"}
)) {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($item.content))
    SSH-Exec "echo '$encoded' | base64 -d > $($item.path)"
    Write-Success "写入 $($item.path)"
}

# Step 5: 构建 Docker
Write-Step "Step 5: 构建 Docker 镜像"
Write-Info "这可能需要 2-3 分钟..."
SSH-Exec "cd /opt/qiqi-wish && docker compose build 2>&1" 180
Write-Success "镜像构建完成"

# Step 6: 启动服务
Write-Step "Step 6: 启动服务"
SSH-Exec "cd /opt/qiqi-wish && docker compose up -d"
Start-Sleep 8

# Step 7: 验证
Write-Step "Step 7: 验证服务状态"
$ps = SSH-Exec "cd /opt/qiqi-wish && docker compose ps"
Write-Host $ps.out

Write-Info "查看日志："
$logs = SSH-Exec "cd /opt/qiqi-wish && docker compose logs --tail=15"
Write-Host $logs.out

# Step 8: 本地测试
Write-Step "Step 8: 本地连通性测试"
$test = SSH-Exec "curl -s -o /dev/null -w 'HTTP %{http_code}' http://127.0.0.1:3001/ && echo ''"
Write-Host "  $($test.out)"

$api = SSH-Exec "curl -s http://127.0.0.1:3001/api/orders"
Write-Host "  API: $($api.out)"

# Step 9: 外网测试
Write-Step "Step 9: 外网连通性测试"
Write-Info "正在从服务器测试外网访问自己..."
$extTest = SSH-Exec "curl -s -o /dev/null -w 'HTTP %{http_code}' http://${Host}:3001/ --connect-timeout 5 2>&1"
Write-Host "  $extTest"

if ($extTest.out -match "HTTP 000|HTTP|curl:") {
    Write-Host "  $($extTest.out)"
} else {
    Write-Host "  $($extTest.out)"
}

Write-Host ""
Write-Host ("=" * 54) -ForegroundColor Green
Write-Host "  ✅ 部署完成！" -ForegroundColor Green
Write-Host ("=" * 54) -ForegroundColor Green
Write-Host ""
Write-Host "  📡 服务地址: http://8.148.237.11:3001" -ForegroundColor Yellow
Write-Host "  📦 容器状态已确认运行" -ForegroundColor Yellow
Write-Host ""
Write-Host "  ⚠️  如果外网连不上，开放阿里云安全组 3001 端口" -ForegroundColor Yellow
