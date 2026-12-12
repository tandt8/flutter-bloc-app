$ErrorActionPreference = "Stop"
$ProjectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Port = 8088

Write-Host "=== Running Flutter Analyze, BLoC Tests, and Web Release Build (WSL2) ===" -ForegroundColor Cyan
wsl -d Ubuntu -- bash /mnt/c/Users/daviddang/Downloads/csv_format/flutter_bloc_app/verify.sh --build-web
if ($LASTEXITCODE -ne 0) {
    Write-Host "Flutter verification failed!" -ForegroundColor Red
    exit $LASTEXITCODE
}

$WebDir = Join-Path $ProjectDir "build\web"
Write-Host ""
Write-Host "=== Starting Flutter BLoC Web Server on http://localhost:$Port ===" -ForegroundColor Green

# Stop any previous server on the same port
$existing = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($existing) {
    foreach ($conn in $existing) {
        Stop-Process -Id $conn.OwningProcess -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds 400
}

Start-Process -FilePath "http://localhost:$Port"
Write-Host "Serving $WebDir at http://localhost:$Port (Press Ctrl+C to stop)" -ForegroundColor Yellow
py -m http.server $Port --bind 127.0.0.1 --directory "$WebDir"
