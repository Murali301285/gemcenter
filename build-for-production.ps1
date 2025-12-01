# Gem Center - Build and Deploy Script
# Run this on your development machine to build the app

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Gem Center - Build for Production" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Flutter is installed
Write-Host "Checking Flutter installation..." -ForegroundColor Yellow
$flutterVersion = flutter --version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Flutter is not installed or not in PATH" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Flutter is installed" -ForegroundColor Green
Write-Host ""

# Clean previous build
Write-Host "Cleaning previous build..." -ForegroundColor Yellow
flutter clean
Write-Host "✓ Clean complete" -ForegroundColor Green
Write-Host ""

# Get dependencies
Write-Host "Getting dependencies..." -ForegroundColor Yellow
flutter pub get
Write-Host "✓ Dependencies updated" -ForegroundColor Green
Write-Host ""

# Build for web
Write-Host "Building for production..." -ForegroundColor Yellow
Write-Host "This may take a few minutes..." -ForegroundColor Gray
flutter build web --release

if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ Build successful!" -ForegroundColor Green
    Write-Host ""
    
    # Show build output location
    $buildPath = Join-Path $PSScriptRoot "build\web"
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Build Complete!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Build output location:" -ForegroundColor Yellow
    Write-Host "  $buildPath" -ForegroundColor White
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "  1. Copy the 'build\web' folder to your Windows Server" -ForegroundColor White
    Write-Host "  2. Follow the deployment guide in WINDOWS_SERVER_DEPLOYMENT.md" -ForegroundColor White
    Write-Host ""
    
    # Ask if user wants to create a zip file
    $createZip = Read-Host "Create deployment zip file? (y/n)"
    if ($createZip -eq 'y' -or $createZip -eq 'Y') {
        $zipPath = Join-Path $PSScriptRoot "gemcenter-deployment.zip"
        Write-Host "Creating zip file..." -ForegroundColor Yellow
        
        # Remove old zip if exists
        if (Test-Path $zipPath) {
            Remove-Item $zipPath -Force
        }
        
        # Create zip
        Compress-Archive -Path "$buildPath\*" -DestinationPath $zipPath -Force
        
        Write-Host "✓ Zip file created: $zipPath" -ForegroundColor Green
        Write-Host ""
        Write-Host "Transfer this zip file to your Windows Server and extract it." -ForegroundColor White
    }
    
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Ready for deployment! 🚀" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    
} else {
    Write-Host "✗ Build failed!" -ForegroundColor Red
    Write-Host "Please check the error messages above." -ForegroundColor Yellow
    exit 1
}
