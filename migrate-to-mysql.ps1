# 建表 + 迁移数据
$askpass = Join-Path $env:TEMP "askpass.bat"
Set-Content -Path $askpass -Value "@echo off`necho <SERVER_PASSWORD_REMOVED>"
$env:SSH_ASKPASS = $askpass; $env:SSH_ASKPASS_REQUIRE = 'force'; $env:DISPLAY = '1'

$SSH = "C:\Windows\System32\OpenSSH\ssh.exe"
$SSH_ARGS = @("-o", "StrictHostKeyChecking=no", "root@8.148.237.11")

function Run([string]$cmd) { & $SSH @SSH_ARGS $cmd }

Write-Host "=== 1. 建 orders 表（用 root，因为 app 用户无 DROP 权限） ===" -ForegroundColor Cyan
$schema = @'
mariadb -uroot -p'WishRoot2026!' qiqi_wish <<'SQL'
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  items TEXT NOT NULL,
  note TEXT,
  total DECIMAL(10,2) DEFAULT 0,
  status VARCHAR(32) DEFAULT '待实现',
  mail_sent TINYINT DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  completed_at DATETIME NULL,
  INDEX idx_status (status),
  INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
SHOW TABLES;
SQL
'@
Run $schema

Write-Host "`n=== 2. 从远程 orders.db 导出 JSON ===" -ForegroundColor Cyan
$localDb = "C:\Users\19812\Desktop\WishBoutique\data\remote-orders.db"
$jsonPath = "C:\Users\19812\Desktop\WishBoutique\data\orders-export.json"
if (Test-Path $localDb) {
    $dbPathEsc = $localDb -replace '\\','\\\\'
    $rows = node -e "const{DatabaseSync}=require('node:sqlite');const db=new DatabaseSync('$dbPathEsc');console.log(JSON.stringify(db.prepare('SELECT * FROM orders ORDER BY id').all()));"
    [System.IO.File]::WriteAllBytes($jsonPath, [System.Text.Encoding]::UTF8.GetBytes($rows))
    $count = ([System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json).Count
    Write-Host "  共 $count 条"
} else {
    Write-Host "  没有 orders.db，跳过" -ForegroundColor Yellow
    $count = 0
}

if ($count -gt 0) {
    Write-Host "`n=== 3. 生成 INSERT 并导入 ===" -ForegroundColor Cyan
    $data = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    $inserts = New-Object System.Collections.Generic.List[string]
    foreach ($r in $data) {
        $itemsJson = ($r.items | ConvertTo-Json -Compress) -replace "'", "''"
        $noteEsc = if ($r.note) { $r.note -replace "'", "''" } else { '' }
        $completed = 'NULL'
        if ($r.completed_at) {
            $t = ($r.completed_at -replace 'T',' ').Split('.')[0]
            $completed = "'$t'"
        }
        $created = 'NULL'
        if ($r.created_at) {
            $t = ($r.created_at -replace 'T',' ').Split('.')[0]
            $created = "'$t'"
        }
        $statusEsc = if ($r.status) { "'" + ($r.status -replace "'", "''") + "'" } else { "'待实现'" }
        $mail = [int]$r.mail_sent
        $total = [decimal]$r.total
        $inserts.Add("INSERT INTO orders (id,items,note,total,status,mail_sent,created_at,completed_at) VALUES ($($r.id),'$itemsJson','$noteEsc',$total,$statusEsc,$mail,$created,$completed);") | Out-Null
    }

    $sqlBody = ($inserts -join "`n") + "`nSELECT COUNT(*) AS imported FROM orders;`nSELECT id,total,status,LEFT(items,40) AS preview,created_at FROM orders ORDER BY id;"

    $remoteScript = @"
mariadb -h127.0.0.1 -uqiqi_app -p'<DB_PASSWORD_REMOVED>' qiqi_wish <<'SQL'
$sqlBody
SQL
"@
    Run $remoteScript
}
