# ROLLBACK: restore "Ethernet 4" to static 192.168.225.2/24, GW 192.168.225.1 (original state). Run as Administrator.
$if = "Ethernet 4"
$log = "G:\research\newWork\logs\eth4_rollback_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
Start-Transcript $log | Out-Null
Remove-NetRoute -InterfaceAlias $if -AddressFamily IPv4 -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias $if -Dhcp Disabled
New-NetIPAddress -InterfaceAlias $if -IPAddress 192.168.225.2 -PrefixLength 24 -DefaultGateway 192.168.225.1
netsh interface ipv4 show config name="$if"
Stop-Transcript | Out-Null
