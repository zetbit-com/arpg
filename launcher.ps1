# Looks for a newer version of the game on GitHub, gets it if there is one, and starts the game.
# Without internet it starts the version that is already here.
param([switch]$NoStart)   # only for testing

$Repo = "zetbit-com/arpg"
$File = "InfinitePath-windows.zip"
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # the progress bar makes downloads very slow
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Here = $PSScriptRoot
$Game = Join-Path $Here "game"
$New = Join-Path $Here "game_new"
$Old = Join-Path $Here "game_old"
$Zip = Join-Path $Here "game_new.zip"
$Exe = Join-Path $Game "InfinitePath.exe"

function Remove-Leftovers {
    foreach ($Path in $New, $Old, $Zip) {
        if (Test-Path $Path) { Remove-Item $Path -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

# If the last update was interrupted halfway, go back to the version that worked.
if (-not (Test-Path $Exe) -and (Test-Path (Join-Path $Old "InfinitePath.exe"))) {
    if (Test-Path $Game) { Remove-Item $Game -Recurse -Force }
    Rename-Item $Old "game"
}

$Have = ""
$VersionFile = Join-Path $Game "version.txt"
if ((Test-Path $Exe) -and (Test-Path $VersionFile)) { $Have = (Get-Content $VersionFile -Raw).Trim() }

try {
    Write-Host "Looking for a new version ..."
    $Release = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" -TimeoutSec 10 -Headers @{ "User-Agent" = "arpg-launcher" }
    if ($Release.tag_name -ne $Have) {
        $Asset = $Release.assets | Where-Object { $_.name -eq $File } | Select-Object -First 1
        if (-not $Asset) { throw "The release $($Release.tag_name) has no game file." }
        Write-Host ("Getting version {0}  ({1:N0} MB) ..." -f $Release.tag_name, ($Asset.size / 1MB))
        Remove-Leftovers
        Invoke-WebRequest $Asset.browser_download_url -OutFile $Zip -UseBasicParsing
        # GitHub tells the fingerprint of the file, so a damaged download is noticed.
        if ($Asset.digest -like "sha256:*") {
            $Hash = (Get-FileHash $Zip -Algorithm SHA256).Hash
            if ($Hash -ne $Asset.digest.Substring(7)) { throw "The download is damaged." }
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($Zip, $New)
        if (-not (Test-Path (Join-Path $New "InfinitePath.exe"))) { throw "The download is not complete." }
        if (Test-Path $Game) { Rename-Item $Game "game_old" }   # fails while the game is running
        Rename-Item $New "game"
        Write-Host "Updated to $($Release.tag_name)"
    }
} catch {
    Write-Host "Could not update: $($_.Exception.Message)" -ForegroundColor Yellow
    # Half an update: put the old version back.
    if (-not (Test-Path $Exe) -and (Test-Path (Join-Path $Old "InfinitePath.exe"))) { Rename-Item $Old "game" }
}
if (Test-Path $Exe) { Remove-Leftovers }

if (-not (Test-Path $Exe)) {
    Write-Host "The game is not here yet. Check your internet connection and try again." -ForegroundColor Red
    exit 1
}
if (-not $NoStart) { Start-Process $Exe -WorkingDirectory $Game }
