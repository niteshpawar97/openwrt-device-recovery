# Re-check Ethernet 4 after router reboot (read-only except ipconfig /renew)
$log = "G:\research\newWork\logs\recheck_eth4_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
& {
"== Link =="; Get-NetAdapter -Name "Ethernet 4" | fl Status,LinkSpeed,MediaConnectionState | Out-String
"== Wait up to 30s for DHCP lease (no blocking renew) =="
for ($i=0; $i -lt 15; $i++) { $a = Get-NetIPAddress -InterfaceAlias "Ethernet 4" -AddressFamily IPv4 -EA SilentlyContinue; if ($a -and $a.IPAddress -notlike "169.254*") { "Lease: $($a.IPAddress)"; break }; Start-Sleep 2 }
"== IP =="; Get-NetIPConfiguration -InterfaceAlias "Ethernet 4" | Out-String
"== ping ff02::1%5 =="; ping -n 3 ff02::1%5
"== Neighbors =="; Get-NetNeighbor -InterfaceIndex 5 | ? { $_.State -notin 'Permanent','Unreachable' } | ft IPAddress,LinkLayerAddress,State -AutoSize | Out-String -Width 200
"== Common router IPs =="; foreach ($ip in "192.168.225.1","192.168.1.1","192.168.29.1","192.168.31.1","192.168.0.1","10.0.0.1") {
  $p = (New-Object Net.NetworkInformation.Ping).Send($ip,700); "$ip -> $($p.Status) via-route=$((Find-NetRoute -RemoteIPAddress $ip -EA SilentlyContinue | select -Last 1).InterfaceAlias)" }
"== Airtel subnet sweep =="; $j = 1..254 | % { [pscustomobject]@{ip="192.168.1.$_"; t=(New-Object Net.NetworkInformation.Ping).SendPingAsync("192.168.1.$_",500)} }
[Threading.Tasks.Task]::WaitAll(@($j.t)); $j | ? { $_.t.Result.Status -eq 'Success' } | % { $_.ip }
Get-NetNeighbor -InterfaceIndex 16 -AddressFamily IPv4 | ? { $_.State -in 'Reachable','Stale','Delay','Probe' } | ft IPAddress,LinkLayerAddress,State -AutoSize | Out-String
} *>&1 | Tee-Object $log
