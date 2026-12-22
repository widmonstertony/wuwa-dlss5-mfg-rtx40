param([string]$GameDir = "")

. (Join-Path $PSScriptRoot "common.ps1")
$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir

$reshadeLog = Join-Path $targetDir "ReShade.log"
$optiLog = Join-Path $targetDir "OptiScaler.log"

if (Test-Path $reshadeLog) {
    Write-Host "=== ReShade.log (DLSS 5 Neural Rendering status) ===" -ForegroundColor Cyan
    Select-String -Path $reshadeLog -Pattern "Initializing crosire's ReShade|Loaded.*renodx|Loaded.*dlss5|DLSS 5 Neural Rendering.*(evaluation succeeded|frame contract|telemetry|created inline|ERROR|WARN|fault)" | Select-Object -Last 40 | ForEach-Object {
        Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
    }
} else {
    Write-Host "[Info] ReShade.log not found at: $reshadeLog" -ForegroundColor Yellow
}

if (Test-Path $optiLog) {
    Write-Host ""
    Write-Host "=== OptiScaler.log (legacy OptiScaler status) ===" -ForegroundColor Cyan
    Select-String -Path $optiLog -Pattern "OptiScaler|MfgUnlock|DLSS FG unlocker|Ada|dlssnr|Neural|DLSS-NR|Error|Failed|Warning|OverrideInterpolationCount|InterpolationCount" | Select-Object -First 40 | ForEach-Object {
        Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
    }
}
