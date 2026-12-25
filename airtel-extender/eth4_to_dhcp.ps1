# Switch "Ethernet 4" from static 192.168.225.2 to DHCP, with backup. Run as Administrator.
$ErrorActionPreference = "Continue"
$dir = "G:\research\newWork"; $ts = Get-Date -Format "yyyyMMdd_HHmmss"
$log = "$dir\logs\eth4_dhcp_$ts.txt"
Start-Transcript $log | Out-Null
$if = "Ethernet 4"

"== BACKUP current config =="
$bk = [pscustomobject]@{
  ip      = Get-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 | Select IPAddress,PrefixLength
  routes  = Get-NetRoute -InterfaceAlias $if -AddressFamily IPv4 -DestinationPrefix 0.0.0.0/0 -ErrorAction SilentlyContinue | Select DestinationPrefix,NextHop,RouteMetric
  dns     = (Get-DnsClientServerAddress -InterfaceAlias $if -AddressFamily IPv4).ServerAddresses
  dhcp    = (Get-NetIPInterface -InterfaceAlias $if -AddressFamily IPv4).Dhcp
}
$bk | ConvertTo-Json -Depth 4 | Tee-Object "$dir\backup_eth4_$ts.json"
netsh interface ipv4 show config name="$if"

"== SWITCH to DHCP =="
Remove-NetRoute -InterfaceAlias $if -AddressFamily IPv4 -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias $if -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias $if -ResetServerAddresses
ipconfig /renew "$if" | Out-Null

"== Waiting up to 40s for lease =="
for ($i=0; $i -lt 20; $i++) {
  $a = Get-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -ErrorAction SilentlyContinue
  if ($a -and $a.IPAddress -notlike "169.254*") { break }; Start-Sleep 2
}
"== RESULT =="
ipconfig /all | Select-String -Context 0,18 "adapter $if"
Get-NetIPConfiguration -InterfaceAlias $if | Out-String
ping -n 2 ff02::1%5
Get-NetNeighbor -InterfaceAlias $if | ? { $_.State -notin 'Permanent','Unreachable' } | ft IPAddress,LinkLayerAddress,State -AutoSize | Out-String
Stop-Transcript | Out-Null
