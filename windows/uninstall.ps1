<#
Deletes the acceleratedWEKA WSL distribution, including any files saved inside
it. Leaves WSL and other distributions alone.
#>
$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'

$Distro = 'acceleratedWEKA'
$StateFile = Join-Path $PSScriptRoot 'distro-created.txt'

# Only install.ps1 writes this file, so without it the distribution is not ours.
if (-not (Test-Path $StateFile)) {
    Write-Host 'Nothing to remove.'
    exit 0
}

$distros = @(& wsl.exe --list --quiet | ForEach-Object { $_.Trim() })
if ($distros -contains $Distro) {
    & wsl.exe --unregister $Distro | Out-Host
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: could not remove the $Distro WSL distribution." -ForegroundColor Red
        exit 1
    }
}
Remove-Item $StateFile
exit 0
