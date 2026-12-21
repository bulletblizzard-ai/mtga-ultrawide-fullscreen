# Install.ps1 - creates a Desktop shortcut "MTG Arena (fullscreen)" that starts
# MTG Arena through Steam together with the fullscreen helper.
# Run it once from the folder where you saved the files:
#   powershell -ExecutionPolicy Bypass -File .\Install.ps1
$here   = Split-Path -Parent $MyInvocation.MyCommand.Path
$helper = Join-Path $here 'MTGA-Fullscreen-Experimental.ps1'
if (-not (Test-Path $helper)) { Write-Error "MTGA-Fullscreen-Experimental.ps1 not found next to Install.ps1"; exit 1 }
Unblock-File $helper -ErrorAction SilentlyContinue

$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $desktop 'MTG Arena (fullscreen).lnk'))
$lnk.TargetPath   = 'powershell.exe'
$lnk.Arguments    = "-WindowStyle Hidden -ExecutionPolicy Bypass -File `"$helper`" -Launch"
$lnk.IconLocation = "$env:SystemRoot\System32\shell32.dll,137"
$lnk.Description  = 'Start MTG Arena and keep it fullscreen on ultrawide monitors'
$lnk.Save()
Write-Host "Done. Start Arena with 'MTG Arena (fullscreen)' on your Desktop."
