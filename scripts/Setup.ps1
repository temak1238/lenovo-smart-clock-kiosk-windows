# Downloads the pinned tools, installs UsbDk and prepares Python. Does not touch the clock.
param(
    [switch]$KeepPlugins,     # keep the two optional upstream plugins in the conversion
    [switch]$SkipUsbDk        # do not install UsbDk (it is already there, or for testing)
)
. "$PSScriptRoot\Common.ps1"

$ToolCommit = '591832b98991d1642229b20d48e92c62b25ed285'
$Files = @{
    Uv = @{
        Name = 'uv-x86_64-pc-windows-msvc.zip'
        Url  = 'https://github.com/astral-sh/uv/releases/download/0.11.7/uv-x86_64-pc-windows-msvc.zip'
        Hash = 'FE0C7815ACF4FC45F8A5EFF58ED3CF7AE2E15C3CF1DCEADBD10C816EC1690CC1'
    }
    UsbDk = @{
        Name = 'UsbDk_1.0.22_x64.msi'
        Url  = 'https://github.com/daynix/UsbDk/releases/download/v1.00-22/UsbDk_1.0.22_x64.msi'
        Hash = '91F6F695E1E13C656024E6D3B55620BF08D8835EF05EE0496935BA6BB62466A5'
    }
    Driver = @{      # checked by its signed catalog and the .inf hash after unpacking
        Name = 'usb_driver_r13-windows.zip'
        Url  = 'https://dl.google.com/android/repository/usb_driver_r13-windows.zip'
    }
    Tool = @{        # pinned by its full commit id
        Name = "lenovo-clock-ha-kiosk-$ToolCommit.zip"
        Url  = "https://github.com/TRusselo/lenovo-clock-ha-kiosk/archive/$ToolCommit.zip"
    }
}
$InfHash = 'CD1EBE134E3ACE2B0C20B16CE62CA8369B1C80F497D6FA584F38DFBFC0A65ADE'

function Get-Download($File) {
    $path = Join-Path $Downloads $File.Name
    if (-not (Test-Path $path)) {
        Write-Host "Downloading $($File.Name) ..."
        Invoke-WebRequest -Uri $File.Url -OutFile "$path.part" -UseBasicParsing
        Move-Item "$path.part" $path
    }
    if ($File.Hash -and (Get-FileHash $path -Algorithm SHA256).Hash -ne $File.Hash) {
        Remove-Item $path
        Stop-WithMessage "$($File.Name) does not match its checksum and was deleted. Run this again."
    }
    return $path
}

# --- Checks -----------------------------------------------------------------
if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { Stop-WithMessage 'This needs 64-bit Windows on an Intel or AMD PC.' }
if ($Root -match '\s') { Stop-WithMessage "The folder path contains a space: $Root. Move it, for example to C:\SmartClock." }
$free = (Get-PSDrive (Split-Path $Root -Qualifier).TrimEnd(':')).Free
if ($free -lt 20GB) { Stop-WithMessage "Only $([math]::Round($free / 1GB)) GB free. 20 GB are needed." }
New-Item -ItemType Directory -Force $Downloads, $Data | Out-Null

# --- uv (runs Python without installing it system-wide) ----------------------
if (-not (Test-Path $Uv)) { Expand-Archive (Get-Download $Files.Uv) (Join-Path $Root 'uv') -Force }

# --- Google's USB driver ------------------------------------------------------
if (-not (Test-Path $DriverInf)) { Expand-Archive (Get-Download $Files.Driver) (Join-Path $Root 'driver') -Force }
$catalog = Get-AuthenticodeSignature (Join-Path (Split-Path $DriverInf) 'androidwinusba64.cat')
if ($catalog.Status -ne 'Valid' -or $catalog.SignerCertificate.Subject -notmatch 'O=Google LLC') {
    Stop-WithMessage "The USB driver is not validly signed by Google. Delete the 'driver' and 'downloads' folders and run this again."
}
if ((Get-FileHash $DriverInf).Hash -ne $InfHash) { Stop-WithMessage 'android_winusb.inf is not the expected version (r13).' }

# --- The conversion tool ------------------------------------------------------
if (-not (Test-Path (Join-Path $Tool 'lck\plan.py'))) {
    $unpack = Join-Path $Root 'tool-unpack'
    Expand-Archive (Get-Download $Files.Tool) $unpack -Force
    Move-Item (Join-Path $unpack "lenovo-clock-ha-kiosk-$ToolCommit") $Tool
    Remove-Item $unpack
}
if (-not $KeepPlugins) {
    # Leave out Casting Helper and Lenovo Clock Touch. See "What this kit changes" in the README.
    $plan = Join-Path $Tool 'lck\plan.py'
    $text = [IO.File]::ReadAllText($plan)
    if ($text -match 'PluginStep\(\), TouchStep\(\), ') {
        $new = $text.Replace('PluginStep(), TouchStep(), ', '')
        $new = $new -replace '(?m)^        from lck import plugin\r?\n        plugin\.fetch\(ctx\)[^\r\n]*\r?\n', ''
        if ($new -match 'plugin\.fetch|PluginStep\(\)|TouchStep\(\)') { Stop-WithMessage 'plan.py looks different than expected. Nothing was changed.' }
        [IO.File]::WriteAllText($plan, $new)      # UTF-8 without BOM
        Write-Host 'Left out the optional plugins Casting Helper and Lenovo Clock Touch.'
    }
}

# --- Python -------------------------------------------------------------------
$requirements = Join-Path $Tool 'requirements.txt'
& $Uv venv --clear --python 3.12 (Join-Path $Root 'venv')
if ($LASTEXITCODE) { Stop-WithMessage 'Python could not be set up.' }
& $Uv pip install --python $Python -r $requirements
if ($LASTEXITCODE) { Stop-WithMessage 'The Python packages could not be installed.' }
Invoke-Lck @('selfcheck')
if ($LckExit) { Stop-WithMessage 'The self-check of the tool failed.' }

# --- UsbDk --------------------------------------------------------------------
if (-not $SkipUsbDk) {
    if (-not (Test-Path "$env:SystemRoot\System32\UsbDkHelper.dll")) {
        $msi = Get-Download $Files.UsbDk
        Write-Host 'Installing UsbDk. Please confirm the Windows prompt ...'
        $p = Start-Process msiexec.exe -Verb RunAs -Wait -PassThru -ArgumentList '/i', "`"$msi`"", '/passive', '/norestart'
        if ($p.ExitCode -notin 0, 3010) { Stop-WithMessage "UsbDk was not installed (code $($p.ExitCode))." }
    }
    if (-not (Test-UsbDk)) {
        Write-Host ''
        Write-Host 'Setup is done, but UsbDk cannot list USB devices yet.' -ForegroundColor Yellow
        Write-Host 'RESTART WINDOWS NOW, then continue with 1-Driver-Watcher.cmd.' -ForegroundColor Yellow
        exit 0
    }
}
Write-Host ''
Write-Host 'Setup is done. Continue with 1-Driver-Watcher.cmd.' -ForegroundColor Green
