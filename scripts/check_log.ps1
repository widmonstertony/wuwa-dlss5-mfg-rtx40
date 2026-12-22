param([string]$GameDir = "")

. (Join-Path $PSScriptRoot "common.ps1")
$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
$logPath = Join-Path $targetDir "OptiScaler.log"

if (-not (Test-Path $logPath)) {
    Write-Host "[Info] OptiScaler.log not found yet at: $logPath" -ForegroundColor Yellow
    exit 0
}

Write-Host "=== Key status lines from OptiScaler.log ===" -ForegroundColor Cyan
Select-String -Path $logPath -Pattern "OptiScaler|MfgUnlock|DLSS FG unlocker|Ada|dlssnr|Neural|DLSS-NR|Error|Failed|Warning|OverrideInterpolationCount|InterpolationCount" | Select-Object -First 80 | ForEach-Object {
    Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
}
