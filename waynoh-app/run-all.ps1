# run-all.ps1
# This script starts both the Backend and Frontend for WASLAH (WAYNOH)

$root = Get-Location

# 1. Start Backend in a new window
Write-Host "Starting Backend API..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\backend-api'; python -m uvicorn main:app --host 0.0.0.0 --port 8000"

# 2. Start Frontend in a new window
Write-Host "Starting Frontend (Vite Preview)..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$root\client'; npm run preview"

Write-Host "`nBoth Backend and Frontend startup commands have been issued." -ForegroundColor Green
Write-Host "Check the newly opened terminal windows for logs." -ForegroundColor Yellow
