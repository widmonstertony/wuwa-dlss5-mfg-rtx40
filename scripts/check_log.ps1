param([string]$GameDir = "")

. (Join-Path $PSScriptRoot "common.ps1")
$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir

$reshadeLog = Join-Path $targetDir "ReShade.log"
$mfgDir = Join-Path $targetDir "MFG-Unlocker"
$mfgStatus = Join-Path $mfgDir "RTXMFG-Universal.status.json"

if (Test-Path $reshadeLog) {
    Write-Host "=== ReShade.log (DLSS 5 Neural Rendering) ===" -ForegroundColor Cyan
    Select-String -Path $reshadeLog -Pattern "Initializing crosire's ReShade|Loaded.*renodx|DLSS 5 Neural Rendering.*(evaluation succeeded|frame contract|telemetry|created inline|ERROR|WARN|fault)" | Select-Object -Last 25 | ForEach-Object {
        Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
    }
} else {
    Write-Host "[Info] ReShade.log not found yet at: $reshadeLog" -ForegroundColor Yellow
}

Write-Host ""
if (Test-Path $mfgStatus) {
    Write-Host "=== MFG-Unlocker Status (RTXMFG-Universal.status.json) ===" -ForegroundColor Cyan
    try {
        $st = Get-Content $mfgStatus -Raw | ConvertFrom-Json
        [PSCustomObject]@{
            Mode                    = $st.appliedMode
            RequestedMultiplier     = $st.multiplier
            AppliedMultiplier       = $st.appliedMultiplier
            SafeMaxMultiplier       = $st.safeMaximumMultiplier
            GameFrameGenOn          = $st.gameFrameGenerationOn
            AppliedFrameGenOn       = $st.appliedFrameGenerationOn
            PatchRoute              = $st.patchRoute
            Dlss5OtherMod           = $st.dlss5OtherMod
        } | Format-List
    } catch {
        Get-Content $mfgStatus -Raw
    }
} else {
    Write-Host "[Info] MFG-Unlocker status file not found yet (launch game once first)." -ForegroundColor Yellow
}

if (Test-Path $mfgDir) {
    $mfgLog = Get-ChildItem -Path $mfgDir -Filter "RTXMFG-*.log" -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike "*.previous.log" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($mfgLog) {
        Write-Host "=== $($mfgLog.Name) (key lines) ===" -ForegroundColor Cyan
        Select-String -Path $mfgLog.FullName -Pattern "multiplier|applied|RenoDX|dlss5|Streamline|error|fail|warning|hook|Ada|Blackwell" | Select-Object -Last 25 | ForEach-Object {
            Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
        }
    }
}
