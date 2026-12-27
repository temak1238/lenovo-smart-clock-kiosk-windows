# Reads the whole clock into one ZIP file. Writes nothing to the clock.
. "$PSScriptRoot\Common.ps1"
if (-not (Test-UsbDk)) {
    Stop-WithMessage 'UsbDk cannot list USB devices. Restart Windows and try again. (If it is not installed, run 0-Setup.cmd.)'
}
Write-Host 'BROM MODE FOR THE BACKUP: if the tool says to hold only VOLUME UP and that does not work,' -ForegroundColor Yellow
Write-Host 'hold VOLUME UP and VOLUME DOWN together for about 5 seconds while plugging in the power.' -ForegroundColor Yellow
Write-Host ''
Invoke-Lck @('backup', '--workdir', $Data)
if ($LckExit) { exit $LckExit }

$hash = (Get-FileHash $BackupZip -Algorithm SHA256).Hash
Write-Host ''
Write-Host "Backup: $BackupZip"
Write-Host "SHA256: $hash"
Write-Host 'Now copy this file to a second place, off this computer. Then run 3-Convert.cmd.' -ForegroundColor Green
