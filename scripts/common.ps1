function Ensure-Admin {
    param([string]$ScriptPath, [string[]]$ForwardArgs)
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host "[Info] Requesting Administrator privileges (UAC)..." -ForegroundColor Yellow
        $argStr = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
        if ($ForwardArgs -and $ForwardArgs.Count -gt 0) {
            $argStr += " " + ($ForwardArgs -join " ")
        }
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argStr -Wait
        exit 0
    }
}

function Find-WuWaWin64Dir {
    param([string]$ExplicitDir)
    if ($ExplicitDir -and (Test-Path (Join-Path $ExplicitDir "Client-Win64-Shipping.exe"))) {
        return $ExplicitDir
    }
    $subPaths = @(
        "Program Files\KuroGames Launcher\Wuthering Waves Game\Client\Binaries\Win64",
        "Wuthering Waves\Wuthering Waves Game\Client\Binaries\Win64",
        "Wuthering Waves Game\Client\Binaries\Win64",
        "Games\Wuthering Waves\Wuthering Waves Game\Client\Binaries\Win64",
        "Program Files (x86)\Steam\steamapps\common\Wuthering Waves\Client\Binaries\Win64"
    )
    foreach ($drive in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in $subPaths) {
            $candidate = Join-Path $drive.Root $sub
            if (Test-Path (Join-Path $candidate "Client-Win64-Shipping.exe")) {
                return $candidate
            }
        }
    }
    while ($true) {
        $inputDir = Read-Host "Enter path to Wuthering Waves Client\Binaries\Win64 folder (containing Client-Win64-Shipping.exe)"
        $inputDir = $inputDir.Trim('"')
        if (Test-Path (Join-Path $inputDir "Client-Win64-Shipping.exe")) {
            return $inputDir
        }
        Write-Host "[ERROR] Client-Win64-Shipping.exe not found in: $inputDir" -ForegroundColor Red
    }
}
