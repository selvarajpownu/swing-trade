<#
.SYNOPSIS
  Start swing-trade automatically, hidden, every time you log in to Windows.

.DESCRIPTION
  Adds (or removes) a shortcut in your own Startup folder that runs
  `serve.ps1 -Background`. No admin rights and no system settings change;
  it only affects your user account. The app then runs while you are logged
  in, and stops when the PC sleeps, shuts down or you log out.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\autostart.ps1 -Enable
  powershell -ExecutionPolicy Bypass -File scripts\autostart.ps1 -Disable
  powershell -ExecutionPolicy Bypass -File scripts\autostart.ps1          # shows the status
#>
param([switch]$Enable, [switch]$Disable)
$ErrorActionPreference = 'Stop'

$Serve = Join-Path $PSScriptRoot 'serve.ps1'
$Startup = [Environment]::GetFolderPath('Startup')
$Link = Join-Path $Startup 'swing-trade.lnk'

if ($Enable) {
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($Link)
    $shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $shortcut.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Serve`" -Background"
    $shortcut.WorkingDirectory = Split-Path -Parent $PSScriptRoot
    $shortcut.WindowStyle = 7  # minimised; -WindowStyle Hidden then hides it
    $shortcut.Description = 'Starts swing-trade (http://localhost:3000) in the background'
    $shortcut.Save()
    Write-Host "Autostart on: swing-trade starts hidden each time you log in."
    Write-Host "Shortcut: $Link"
} elseif ($Disable) {
    if (Test-Path $Link) { Remove-Item $Link; Write-Host 'Autostart off.' } else { Write-Host 'Autostart was already off.' }
} else {
    if (Test-Path $Link) { Write-Host "Autostart is ON ($Link)" } else { Write-Host 'Autostart is OFF' }
}
