# Shared settings and helpers. Dot-sourced by the other scripts.
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSEdition -ne 'Core') {
    # Started from PowerShell 7, Windows PowerShell inherits module paths that break its own commands.
    $env:PSModulePath = "$PSHOME\Modules;$env:ProgramFiles\WindowsPowerShell\Modules"
}
$ProgressPreference = 'SilentlyContinue'      # Invoke-WebRequest is very slow with the progress bar on
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Root      = Split-Path $PSScriptRoot -Parent
$Downloads = Join-Path $Root 'downloads'
$Tool      = Join-Path $Root 'tool'
$Uv        = Join-Path $Root 'uv\uv.exe'
$Python    = Join-Path $Root 'venv\Scripts\python.exe'
$DriverInf = Join-Path $Root 'driver\usb_driver\android_winusb.inf'
$Data      = Join-Path $Root 'data'
$BackupZip = Join-Path $Data 'backup\clock.zip'

$env:UV_CACHE_DIR = Join-Path $Root 'uv\cache'
$env:UV_PYTHON_INSTALL_DIR = Join-Path $Root 'uv\python'
$env:UV_PYTHON_PREFERENCE = 'only-managed'
$env:PYTHONIOENCODING = 'utf-8'

function Stop-WithMessage([string]$Message) {
    Write-Host ''
    Write-Host "STOPPED: $Message" -ForegroundColor Red
    exit 1
}

function Test-UsbDk {
    # True when UsbDk can really list USB devices. Being installed is not enough:
    # right after installation this can fail until Windows is restarted.
    $exe = Join-Path $env:ProgramFiles 'UsbDk Runtime Library\UsbDkController.exe'
    if (-not (Test-Path $exe)) { return $false }
    $output = & $exe -n | Out-String
    return ($output -match 'Found \d+ USB devices')
}

function Invoke-Lck([string[]]$Arguments) {
    if (-not (Test-Path $Python)) { Stop-WithMessage 'Run 0-Setup.cmd first.' }
    Push-Location $Tool
    try { & $Python -m lck @Arguments; $script:LckExit = $LASTEXITCODE } finally { Pop-Location }
}
