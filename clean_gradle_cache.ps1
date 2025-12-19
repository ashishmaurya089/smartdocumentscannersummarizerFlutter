# Gradle Cache Cleanup Script
# This will free up several GB of space

Write-Host "Cleaning Gradle Cache..." -ForegroundColor Yellow

# Stop Gradle daemons
Write-Host "Stopping Gradle daemons..." -ForegroundColor Cyan
cd android
if (Test-Path ".\gradlew.bat") {
    .\gradlew.bat --stop 2>$null
}
cd ..

# Clean Gradle cache
$gradleCache = "$env:USERPROFILE\.gradle\caches"
if (Test-Path $gradleCache) {
    Write-Host "Removing Gradle cache at: $gradleCache" -ForegroundColor Cyan
    $size = (Get-ChildItem $gradleCache -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1GB
    Write-Host "This will free approximately $([math]::Round($size, 2)) GB" -ForegroundColor Green
    
    Remove-Item -Recurse -Force $gradleCache -ErrorAction SilentlyContinue
    Write-Host "Gradle cache cleaned!" -ForegroundColor Green
} else {
    Write-Host "Gradle cache not found." -ForegroundColor Yellow
}

# Clean Flutter build
Write-Host "Cleaning Flutter build cache..." -ForegroundColor Cyan
flutter clean

Write-Host "`nDone! Please free up more space on C: drive and try building again." -ForegroundColor Green
Write-Host "You need at least 5-10 GB free space." -ForegroundColor Yellow

