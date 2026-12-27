# Converts the clock. This unlocks the bootloader and overwrites data.
. "$PSScriptRoot\Common.ps1"
if (-not (Test-Path $BackupZip)) { Stop-WithMessage 'There is no backup yet. Run 2-Backup.cmd first.' }

Write-Host 'This unlocks the bootloader and overwrites the system and user data of the clock.' -ForegroundColor Yellow
Write-Host 'It can brick the clock. The backup is the only way back to the original software.' -ForegroundColor Yellow
Write-Host ''
$copy = (Read-Host 'Full path of the SECOND copy of clock.zip (on another drive)').Trim('"', ' ')
if (-not $copy -or -not (Test-Path -LiteralPath $copy -PathType Leaf)) { Stop-WithMessage 'No second copy found there. Nothing was changed.' }
if ((Resolve-Path -LiteralPath $copy).ProviderPath -eq (Resolve-Path $BackupZip).ProviderPath) { Stop-WithMessage 'That is the same file, not a second copy.' }
Write-Host 'Comparing both copies ...'
if ((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash $BackupZip).Hash) { Stop-WithMessage 'The two copies are different. Copy the file again.' }
Write-Host 'Both copies are identical.' -ForegroundColor Green
if ((Read-Host 'Type CONVERT to start') -cne 'CONVERT') { Stop-WithMessage 'Not confirmed. Nothing was changed.' }

Invoke-Lck @('setup', '--workdir', $Data)
exit $LckExit
