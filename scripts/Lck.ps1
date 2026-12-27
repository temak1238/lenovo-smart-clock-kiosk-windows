# Runs any command of the upstream tool with the kit's data folder. Examples: status, restore, wifi
. "$PSScriptRoot\Common.ps1"
$lckArgs = @($args)
if ($lckArgs.Count -eq 0) { Stop-WithMessage 'Give a command: status, wifi or restore.' }
if ($lckArgs -contains '--skip-backup') { Stop-WithMessage 'This kit does not convert a clock without a backup.' }
if ($lckArgs[0] -eq 'setup' -and $lckArgs -notcontains '--dry-run') { Stop-WithMessage 'Use 3-Convert.cmd. It checks your backup first.' }
if ($lckArgs[0] -eq 'restore' -and $lckArgs.Count -eq 1) { $lckArgs += $BackupZip }
Invoke-Lck ($lckArgs + @('--workdir', $Data))
exit $LckExit
