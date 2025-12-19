# PowerShell script to get SHA-1 and open Firebase Console
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Google Sign-In SHA-1 Setup Helper" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Get SHA-1 fingerprint
Write-Host "Getting SHA-1 fingerprint..." -ForegroundColor Yellow
Set-Location android
$sha1Output = .\gradlew signingReport 2>&1 | Select-String "SHA1:"
Set-Location ..

if ($sha1Output) {
    $sha1 = ($sha1Output -split "SHA1: ")[1].Trim()
    Write-Host ""
    Write-Host "✅ Your SHA-1 Fingerprint:" -ForegroundColor Green
    Write-Host $sha1 -ForegroundColor White -BackgroundColor DarkBlue
    Write-Host ""
    
    # Copy to clipboard
    $sha1 | Set-Clipboard
    Write-Host "📋 SHA-1 copied to clipboard!" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "Next Steps:" -ForegroundColor Cyan
    Write-Host "1. The SHA-1 has been copied to your clipboard" -ForegroundColor White
    Write-Host "2. Opening Firebase Console..." -ForegroundColor White
    Write-Host "3. Go to: Project Settings → Your apps → Android app" -ForegroundColor White
    Write-Host "4. Click 'Add fingerprint' and paste the SHA-1" -ForegroundColor White
    Write-Host "5. Save and wait 2-5 minutes" -ForegroundColor White
    Write-Host ""
    
    # Open Firebase Console
    $firebaseUrl = "https://console.firebase.google.com/project/smartdocumentscannersummarizer/settings/general"
    Start-Process $firebaseUrl
    Write-Host "🌐 Opened Firebase Console in your browser" -ForegroundColor Green
    Write-Host ""
    Write-Host "Paste this SHA-1 in Firebase Console:" -ForegroundColor Yellow
    Write-Host $sha1 -ForegroundColor White -BackgroundColor DarkBlue
} else {
    Write-Host "❌ Could not extract SHA-1. Please run manually:" -ForegroundColor Red
    Write-Host "cd android && ./gradlew signingReport" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

