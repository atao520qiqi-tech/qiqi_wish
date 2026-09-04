# SSH 自动化部署 - 使用 stdin 自动输入密码
# 琪琪许愿铺一键部署

param(
    [string]$Host = "8.148.237.11",
    [string]$User = "root",
    [string]$Pass = "<SERVER_PASSWORD_REMOVED>",
    [string]$LocalProject = "C:\Users\19812\Desktop\WishBoutique"
)

$ErrorActionPreference = "Continue"

function Write-Step {
    param([string]$Msg)
    Write-Host ""
    Write-Host ("━" * 50) -ForegroundColor Cyan
    Write-Host "  $Msg" -ForegroundColor Cyan
    Write-Host ("━" * 50) -ForegroundColor Cyan
}

function Send-SSHCommand {
    param(
        [string]$Cmd,
        [int]$Wait = 5
    )
    $proc = Start-Process -FilePath "ssh" -ArgumentList "-o", "StrictHostKeyChecking=no", "-o", "ConnectTimeout=10", "${User}@${Host}", $Cmd -NoNewWindow -Wait -PassThru -RedirectStandardInput, "$env:TEMP\ssh_in.txt" -RedirectStandardOutput, "$env:TEMP\ssh_out.txt" -RedirectStandardError, "$env:TEMP\ssh_err.txt"
    $out = Get-Content "$env:TEMP\ssh_out.txt" -Raw -ErrorAction SilentlyContinue
    $err = Get-Content "$env:TEMP\ssh_err.txt" -Raw -ErrorAction SilentlyContinue
    $exit = $proc.ExitCode
    return @{out=$out; err=$err; exit=$exit}
}

function Invoke-Remote {
    param([string]$Cmd, [int]$Wait = 8)
    Write-Host "  >> $Cmd" -ForegroundColor DarkGray
    $proc = Start-Process -FilePath "ssh" -ArgumentList "-o", "StrictHostKeyChecking=no", "-o", "ConnectTimeout=15", "${User}@${Host}", $Cmd -NoNewWindow -Wait:$false -PassThru
    $stdin = $proc.StandardInput
    Start-Sleep -Milliseconds 500
    $stdin.WriteLine($Pass)
    $stdin.Close()
    Start-Sleep -Seconds $Wait
    return $proc.ExitCode
}

# ---- 主程序 ----
Write-Host ("=" * 50) -ForegroundColor Cyan
Write-Host "  琪琪许愿铺 · 服务器一键部署" -ForegroundColor Cyan
Write-Host ("=" * 50) -ForegroundColor Cyan

Write-Step "Step 1: 连接服务器"
Write-Host "  正在连接 $User@$Host ..."

# 测试连通性
try {
    $test = Test-Connection -ComputerName $Host -Count 2 -Quiet -ErrorAction Stop
    if ($test) { Write-Host "  ✅ 服务器可达 ($Host)" -ForegroundColor Green }
    else { Write-Host "  ❌ 服务器不可达" -ForegroundColor Red; exit 1 }
} catch {
    Write-Host "  ❌ 无法连接: $_" -ForegroundColor Red
    exit 1
}

# 设置密码到剪贴板（备用）或环境变量
$env:SSH_PASS = $Pass

# ---- SSH 交互式命令执行 ----
# 用 PowerShell runspace 创建 SSH 会话
Write-Step "Step 2: 检查 Docker"

$dockerScript = @'
mkdir -p /opt/qiqi-wish
if command -v docker &> /dev/null; then
    echo "DOCKER_OK"
    docker --version
else
    echo "DOCKER_MISSING"
    dnf install -y docker docker-compose-plugin 2>&1 | tail -3
    systemctl start docker
    systemctl enable docker
    echo "DOCKER_INSTALLED"
fi
'@

# 使用 plink 或者 sshpass 替代
# 先检查 sshpass
$sshpassPath = "$env:ChocolateyToolsLocation\sshpass\sshpass.exe"
if (-not (Test-Path $sshpassPath)) {
    $sshpassPath = "sshpass"
}

Write-Host "  尝试 sshpass..."
$out = & sshpass -p $Pass ssh -o StrictHostKeyChecking=no -o ConnectTimeout=15 ${User}@${Host} "mkdir -p /opt/qiqi-wish && echo OK" 2>&1
Write-Host "  $out"
