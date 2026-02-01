# Firestore Rules Deployment Script
# This script deploys the Firestore security rules to your Firebase project

Write-Host "🔒 Deploying Firestore Security Rules..." -ForegroundColor Cyan
Write-Host ""

# Check if Firebase CLI is installed
$firebaseInstalled = Get-Command firebase -ErrorAction SilentlyContinue
if (-not $firebaseInstalled) {
    Write-Host "❌ Firebase CLI is not installed!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install it using:" -ForegroundColor Yellow
    Write-Host "  npm install -g firebase-tools" -ForegroundColor White
    Write-Host ""
    exit 1
}

# Check if firestore.rules file exists
if (-not (Test-Path "firestore.rules")) {
    Write-Host "❌ firestore.rules file not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please make sure you're running this script from the project root directory." -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

Write-Host "✅ Firebase CLI found" -ForegroundColor Green
Write-Host "✅ firestore.rules file found" -ForegroundColor Green
Write-Host ""

# Show a preview of the rules
Write-Host "📋 Rules file preview (first 20 lines):" -ForegroundColor Cyan
Get-Content "firestore.rules" -TotalCount 20
Write-Host "..." -ForegroundColor Gray
Write-Host ""

# Ask for confirmation
$confirmation = Read-Host "Deploy these rules to Firebase? (y/n)"
if ($confirmation -ne 'y' -and $confirmation -ne 'Y') {
    Write-Host "❌ Deployment cancelled" -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "🚀 Deploying rules..." -ForegroundColor Cyan

# Deploy the rules
try {
    firebase deploy --only firestore:rules
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Rules deployed successfully!" -ForegroundColor Green
        Write-Host ""
        Write-Host "⚠️  IMPORTANT: Restart your Flutter app to apply the new rules!" -ForegroundColor Yellow
        Write-Host "   (Hot reload won't work for security rule changes)" -ForegroundColor Gray
        Write-Host ""
        Write-Host "📚 Next steps:" -ForegroundColor Cyan
        Write-Host "  1. Restart your Flutter app" -ForegroundColor White
        Write-Host "  2. Test the role selection flow" -ForegroundColor White
        Write-Host "  3. Check Firebase Console for any permission errors" -ForegroundColor White
        Write-Host ""
    } else {
        Write-Host ""
        Write-Host "❌ Deployment failed!" -ForegroundColor Red
        Write-Host ""
        Write-Host "Common issues:" -ForegroundColor Yellow
        Write-Host "  1. Not logged in to Firebase CLI - run: firebase login" -ForegroundColor White
        Write-Host "  2. Wrong project selected - run: firebase use <project-id>" -ForegroundColor White
        Write-Host "  3. Syntax error in rules file - check the error message above" -ForegroundColor White
        Write-Host ""
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error during deployment: $_" -ForegroundColor Red
    Write-Host ""
    exit 1
}
