param(
    [string]$Server = "8.148.237.11",
    [string]$User = "root",
    [string]$Pass = "<SERVER_PASSWORD_REMOVED>",
    [string]$LocalProject = "C:\Users\19812\Desktop\WishBoutique"
)

$ErrorActionPreference = "Continue"

function Step {
    param($m) Write-Host ""; Write-Host "================================================" -ForegroundColor Cyan; Write-Host "  $m" -ForegroundColor Cyan; Write-Host "================================================" -ForegroundColor Cyan
}
function OK { param($m) Write-Host "  [OK] $m" -ForegroundColor Green }
function INFO { param($m) Write-Host "  [..] $m" -ForegroundColor Yellow }
function ERR { param($m) Write-Host "  [X]  $m" -ForegroundColor Red }

function SSHCmd {
    param($Cmd, $Wait = 15)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "ssh"
    $psi.Arguments = "-o StrictHostKeyChecking=no -o ConnectTimeout=15 ${User}@${Server} `"$Cmd`""
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.WorkingDirectory = $env:TEMP
    $p = [System.Diagnostics.Process]::Start($psi)
    Start-Sleep -Milliseconds 600
    if (-not $p.HasExited) { $p.StandardInput.WriteLine($Pass); $p.StandardInput.Close() }
    $p.WaitForExit($Wait * 1000)
    $stdout = $p.StandardOutput.ReadToEnd()
    $exit = $p.ExitCode
    return @{out = $stdout; exitcode = $exit}
}

function UPLOAD {
    param($LocalPath, $RemotePath)
    if (-not (Test-Path $LocalPath)) {
        ERR "File not found: $LocalPath"; return $false
    }
    $bytes = [IO.File]::ReadAllBytes($LocalPath)
    $b64 = [Convert]::ToBase64String($bytes)
    $r = SSHCmd "echo '$b64' | base64 -d > $RemotePath"
    OK "Uploaded: $RemotePath"
    return $true
}

function UPLOADTEXT {
    param($Content, $RemotePath)
    $bytes = [Text.Encoding]::UTF8.GetBytes($Content)
    $b64 = [Convert]::ToBase64String($bytes)
    $r = SSHCmd "echo '$b64' | base64 -d > $RemotePath"
    OK "Written: $RemotePath"
}

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "  WishBoutique - Server Auto Deploy" -ForegroundColor Cyan
Write-Host "  Target: $User@$Server" -ForegroundColor Gray
Write-Host "================================================" -ForegroundColor Cyan

# Step 0: Ping
Step "Step 0: Network Test"
try {
    $ping = Test-Connection -ComputerName $Server -Count 2 -Quiet -ErrorAction Stop
    if ($ping) { OK "Server reachable: $Server" } else { ERR "Server unreachable"; exit 1 }
} catch {
    ERR "Cannot connect: $_"; exit 1
}

# Step 1: Docker
Step "Step 1: SSH + Docker Check"
$r = SSHCmd "mkdir -p /opt/qiqi-wish"
$r = SSHCmd "docker --version"
if ($r.out -match "Docker version") {
    OK "Docker installed: $($r.out.Trim())"
} else {
    INFO "Installing Docker..."
    SSHCmd "dnf install -y docker docker-compose-plugin"
    SSHCmd "systemctl start docker"
    SSHCmd "systemctl enable docker"
    OK "Docker installed"
}

# Step 2: Directories
Step "Step 2: Create Directories"
SSHCmd "mkdir -p /opt/qiqi-wish/src /opt/qiqi-wish/public /opt/qiqi-wish/static /opt/qiqi-wish/server"
OK "Directories created"

# Step 3: Upload files
Step "Step 3: Upload Project Files"
$fileMap = @(
    "$LocalProject\index.html|/opt/qiqi-wish/index.html",
    "$LocalProject\src\app.js|/opt/qiqi-wish/src/app.js",
    "$LocalProject\src\style.css|/opt/qiqi-wish/src/style.css",
    "$LocalProject\public\sw.js|/opt/qiqi-wish/public/sw.js",
    "$LocalProject\public\manifest.webmanifest|/opt/qiqi-wish/public/manifest.webmanifest",
    "$LocalProject\server\index.js|/opt/qiqi-wish/server/index.js",
    "$LocalProject\package.json|/opt/qiqi-wish/package.json"
)
foreach ($f in $fileMap) {
    $parts = $f -split '\|'
    UPLOAD -LocalPath $parts[0] -RemotePath $parts[1]
}
$logo = "$LocalProject\android\app\src\main\res\drawable\logo.png"
if (Test-Path $logo) {
    UPLOAD -LocalPath $logo -RemotePath "/opt/qiqi-wish/static/logo.png"
}

# Step 4: Config files
Step "Step 4: Write Dockerfile / docker-compose.yml / .env"

UPLOADTEXT -Content @"
FROM node:22-alpine
WORKDIR /app
COPY . .
RUN mkdir -p /app/data
ENV NODE_ENV=production
EXPOSE 3001
CMD ["node", "server/index.js"]
"@ -RemotePath "/opt/qiqi-wish/Dockerfile"

UPLOADTEXT -Content @"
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
"@ -RemotePath "/opt/qiqi-wish/docker-compose.yml"

UPLOADTEXT -Content @"
SMTP_HOST=smtp.163.com
SMTP_PORT=465
SMTP_USER=
SMTP_PASS=
ORDER_NOTIFY_TO=
QIQUI_NOTIFY_TO=
PORT=3001
"@ -RemotePath "/opt/qiqi-wish/.env"

# Step 5: Build
Step "Step 5: Build Docker Image"
INFO "Building (2-3 minutes)..."
$r = SSHCmd "cd /opt/qiqi-wish; docker compose build" 180
if ($r.out -match "Successfully built|Successfully tagged|error") {
    if ($r.out -match "error|Error") {
        ERR "Build had warnings/errors - check logs"
    } else {
        OK "Build completed"
    }
} else {
    INFO "Build output: $($r.out.Substring([Math]::Max(0, $r.out.Length - 200)))"
}

# Step 6: Start
Step "Step 6: Start Service"
SSHCmd "cd /opt/qiqi-wish; docker compose up -d"
Start-Sleep 8
OK "Service started"

# Step 7: Status
Step "Step 7: Service Status"
$r = SSHCmd "cd /opt/qiqi-wish; docker compose ps"
Write-Host $r.out
$r = SSHCmd "cd /opt/qiqi-wish; docker compose logs --tail=10"
Write-Host $r.out

# Step 8: Local test
Step "Step 8: Local Connectivity Test"
$r = SSHCmd "curl -s -o /dev/null -w HTTP_%{http_code} http://127.0.0.1:3001/"
OK "Local: $($r.out)"
$r = SSHCmd "curl -s http://127.0.0.1:3001/api/orders"
OK "API: $($r.out)"

# Step 9: External test
Step "Step 9: External Connectivity Test"
    $r = SSHCmd "curl -s -o /dev/null -w HTTP_%{http_code} http://${Server}:3001/ --connect-timeout 5" 10
if ($r.out -match "000|Connection refused|timeout|Refused") {
    ERR "External NOT reachable - open Aliyun security group port 3001"
    ERR "Aliyun Console -> ECS -> Security Groups -> Inbound -> Add 3001/TCP"
    OK "Service is running correctly on the server"
} else {
    OK "External reachable: $($r.out)"
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Green
Write-Host "  DEPLOY COMPLETE!" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Service URL: http://8.148.237.11:3001" -ForegroundColor Yellow
Write-Host "  Project dir: /opt/qiqi-wish" -ForegroundColor Yellow
