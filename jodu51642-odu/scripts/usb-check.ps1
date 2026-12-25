# ODU ke USB-C port se PC jodne par kaunse naye devices aate hain, ye check karta hai.
# Usage: powershell -ExecutionPolicy Bypass -File .\usb-check.ps1
#  1) Pehle USB cable NAHI lagi ho -> script chalao, Enter dabao (baseline)
#  2) ODU (PoE se ON) ka USB-C PC se lagao, 30 sec ruko -> Enter dabao
$ts  = Get-Date -Format "yyyyMMdd-HHmmss"
$log = Join-Path $PSScriptRoot "..\logs\usb-check-$ts.log"
Start-Transcript -Path $log | Out-Null

function Get-Devs {
    Get-PnpDevice -PresentOnly | Select-Object Status, Class, FriendlyName, InstanceId
}

Read-Host "USB cable abhi NAHI lagi honi chahiye. Enter dabao (baseline)"
$before = Get-Devs
Read-Host "Ab ODU ka USB-C PC se lagao, 30 sec ruko, phir Enter dabao"
$after = Get-Devs

$new = Compare-Object $before $after -Property InstanceId -PassThru | Where-Object SideIndicator -eq '=>'
Write-Host "`n=== Naye devices ==="
$new | Format-Table Status, Class, FriendlyName, InstanceId -AutoSize -Wrap

Write-Host "`n=== VID/PID ==="
$new | ForEach-Object {
    if ($_.InstanceId -match 'VID_([0-9A-F]{4})&PID_([0-9A-F]{4})') {
        "{0}  VID={1} PID={2}" -f $_.FriendlyName, $matches[1], $matches[2]
    }
}

Write-Host "`n=== Network adapters (RNDIS/ECM ho to yahan dikhega) ==="
Get-NetAdapter | Format-Table Name, InterfaceDescription, Status, MacAddress -AutoSize

Write-Host "`n=== COM ports ==="
Get-CimInstance Win32_SerialPort | Format-Table DeviceID, Description -AutoSize

if (Get-Command adb -ErrorAction SilentlyContinue) {
    Write-Host "`n=== adb devices ==="
    adb devices -l
}

Stop-Transcript | Out-Null
Write-Host "Log saved: $log"
