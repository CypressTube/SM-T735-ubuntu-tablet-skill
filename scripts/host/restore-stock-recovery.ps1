param(
    [Parameter(Mandatory = $true)][string]$Serial,
    [Parameter(Mandatory = $true)][string]$Backup
)
# Restore only RECOVERY. Android user data, boot, system and the microSD
# Ubuntu image are left untouched. Run while Android is booted and authorized.
$ErrorActionPreference = 'Stop'
$adb = (Get-Command adb -ErrorAction Stop).Source
$Backup = (Resolve-Path -LiteralPath $Backup).Path
$expected = 'F1F473C29AE7DBD2AE6E3EDEC1927F73E0EF8BF10DCD14EB8E1EA1137B8961D3'
$actual = (Get-FileHash -LiteralPath $Backup -Algorithm SHA256).Hash
if ($actual -ne $expected) { throw "Stock recovery backup checksum differs: $actual" }
if (((& $adb -s $Serial get-state 2>&1) | Out-String).Trim() -ne 'device') { throw 'No authorized Android device' }
$remote = '/data/local/tmp/stock-recovery-restore.img'
& $adb -s $Serial push $Backup $remote
if ($LASTEXITCODE -ne 0) { throw 'adb push failed' }
& $adb -s $Serial shell "su -c 'sha256sum $remote'"
& $adb -s $Serial shell "su -c 'dd if=$remote of=/dev/block/by-name/recovery bs=1048576 conv=fsync && sync && sha256sum /dev/block/by-name/recovery'"
