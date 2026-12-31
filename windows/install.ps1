<#
Sets up acceleratedWEKA on Windows in its own WSL distribution.

  -Step Prerequisites  Checks the PC and turns on WSL if needed.
  -Step Environment    Creates the distribution and installs acceleratedWEKA.

Exit codes: 0 = done, 3010 = restart Windows and run again, 1 = failed.
Run it as the user who will use WEKA: WSL distributions belong to one user.
#>
param(
    [ValidateSet('Prerequisites', 'Environment', 'All')]
    [string]$Step = 'All',
    # Where to write the error message, for the installer to show.
    [string]$ErrorFile
)

$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'

$Distro = 'acceleratedWEKA'
$BaseImage = 'Ubuntu-24.04'
$StateFile = Join-Path $PSScriptRoot 'distro-created.txt'
$MinWslVersion = [version]'2.4.4'     # first version with "wsl --install --name"
$MinDriver = [version]'525.60'        # RAPIDS with CUDA 12
$MinFreeGB = 25

function Get-WslVersion {
    # The first line is "WSL version: 2.6.1.0", but the words are translated.
    # Not "| Select-Object -First 1": that stops wsl.exe early and loses its exit code.
    $line = @(& wsl.exe --version)[0]
    if ($LASTEXITCODE -eq 0 -and $line -match '(\d+(\.\d+){1,3})') { return [version]$Matches[1] }
    return $null
}

function Get-Distros {
    @(& wsl.exe --list --quiet | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Invoke-WslAsAdmin([string[]]$Arguments) {
    try {
        $p = Start-Process wsl.exe -ArgumentList $Arguments -Verb RunAs -Wait -PassThru
    } catch {
        throw 'Setting up WSL needs administrator rights.'
    }
    # 3010 means it worked and needs a restart.
    if ($p.ExitCode -notin 0, 3010) { throw "'wsl $Arguments' failed with exit code $($p.ExitCode)." }
}

function Test-Pc {
    if ([Environment]::OSVersion.Version.Build -lt 22000) { throw 'acceleratedWEKA needs Windows 11.' }
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'acceleratedWEKA needs a 64-bit Intel or AMD processor.' }

    $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
    if (-not (Test-Path $smi)) { throw 'No NVIDIA driver found. Install the current driver from nvidia.com, then try again.' }
    $gpu = @(& $smi --query-gpu=name,driver_version,compute_cap --format=csv,noheader)[0]
    if ($LASTEXITCODE -ne 0 -or -not $gpu) { throw 'The NVIDIA driver did not report a GPU.' }
    $name, $driver, $capability = $gpu -split ',\s*'
    Write-Host "GPU: $name, driver $driver"
    if ([version]$driver -lt $MinDriver) { throw "NVIDIA driver $driver is too old. Install the current driver from nvidia.com." }
    if ([version]$capability -lt [version]'7.0') { throw "$name is too old for RAPIDS, which needs compute capability 7.0 or higher." }

    if ((Get-Distros) -notcontains $Distro) {
        $freeGB = [math]::Floor((Get-PSDrive $env:SystemDrive[0]).Free / 1GB)
        if ($freeGB -lt $MinFreeGB) { throw "acceleratedWEKA needs $MinFreeGB GB free on $env:SystemDrive. Only $freeGB GB is free." }
    }

    $hypervisor = (Get-CimInstance Win32_ComputerSystem).HypervisorPresent
    $firmware = @(Get-CimInstance Win32_Processor)[0].VirtualizationFirmwareEnabled
    if (-not ($hypervisor -or $firmware)) { throw 'Virtualization is turned off. Turn it on in the BIOS/UEFI settings, then try again.' }
}

function Install-Prerequisites {
    Test-Pc
    $version = Get-WslVersion
    if (-not $version) {
        Write-Host 'Turning on the Windows Subsystem for Linux...'
        Invoke-WslAsAdmin '--install', '--no-distribution'
        return 3010
    }
    if ($version -lt $MinWslVersion) {
        Write-Host "Updating WSL $version..."
        Invoke-WslAsAdmin '--update'
    }
    return 0
}

function Install-Environment {
    if ((Get-Distros) -contains $Distro) {
        # Never touch a distribution that this installer did not create.
        if (-not (Test-Path $StateFile)) { throw "A WSL distribution named $Distro already exists. Rename or remove it, then try again." }
    } else {
        Set-Content $StateFile $Distro -Encoding ASCII
        & wsl.exe --install $BaseImage --name $Distro --no-launch | Out-Host
        if ($LASTEXITCODE -ne 0) {
            if ((Get-Distros) -notcontains $Distro) { Remove-Item $StateFile }
            throw 'WSL could not create the Linux environment.'
        }
    }

    & wsl.exe -d $Distro -u root --cd $PSScriptRoot --exec bash ./provision.sh | Out-Host
    if ($LASTEXITCODE -ne 0) {
        throw "The installation did not finish. Details are in \\wsl.localhost\$Distro\opt\accelweka\install.log"
    }
    return 0
}

try {
    $code = 0
    if ($Step -in 'Prerequisites', 'All') { $code = Install-Prerequisites }
    if ($code -eq 0 -and $Step -in 'Environment', 'All') { $code = Install-Environment }
    if ($code -eq 3010) { Write-Host 'Restart Windows, then run this again.' }
    exit $code
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    if ($ErrorFile) { [IO.File]::WriteAllText($ErrorFile, $_.Exception.Message) }
    exit 1
}
