param([Parameter(Mandatory = $true)][string]$Serial)
# One click/command from the Windows host: ask Android to boot RECOVERY, where
# the verified Ubuntu kernel is installed. Does not flash or erase anything.
$ErrorActionPreference = 'Stop'
$adb = (Get-Command adb -ErrorAction Stop).Source
$state = (& $adb -s $Serial get-state 2>&1 | Out-String).Trim()
if ($state -ne 'device') { throw "Tablet $Serial is not in authorized Android ADB state: $state" }
& $adb -s $Serial reboot recovery
if ($LASTEXITCODE -ne 0) { throw 'adb reboot recovery failed' }
Write-Host 'Requested reboot to Ubuntu. Normal Android boot remains the default.'
