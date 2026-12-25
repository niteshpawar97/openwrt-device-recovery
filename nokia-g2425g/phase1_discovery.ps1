# Phase 1 - READ-ONLY discovery of Nokia G-2425G-A over LAN cable (Ethernet 4)
# Changes nothing on the PC or the router. Output -> logs\phase1_discovery_<time>.log
$ErrorActionPreference = 'Continue'
$dir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$logs = Join-Path $dir 'logs'; New-Item -ItemType Directory -Force $logs | Out-Null
$ts   = Get-Date -Format 'yyyyMMdd_HHmmss'
$log  = Join-Path $logs "phase1_discovery_$ts.log"
$nic  = 'Ethernet 4'

& {
  "=== Phase 1 discovery $(Get-Date) ==="
  "`n--- Active adapters"
  Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' } | ForEach-Object {
    "{0} | {1} | {2} | gw {3}" -f $_.InterfaceAlias, $_.NetAdapter.InterfaceDescription,
      ($_.IPv4Address.IPAddress -join ','), ($_.IPv4DefaultGateway.NextHop -join ',') }

  "`n--- $nic link"
  Get-NetAdapter -Name $nic | Format-List Name, Status, LinkSpeed, MacAddress, ifIndex | Out-String
  Get-NetIPAddress -InterfaceAlias $nic | Format-Table IPAddress, AddressFamily, PrefixOrigin -AutoSize | Out-String

  "`n--- Neighbors on $nic (non-multicast)"
  Get-NetNeighbor -InterfaceAlias $nic -ErrorAction SilentlyContinue |
    Where-Object { $_.State -ne 'Unreachable' -and $_.State -ne 'Permanent' } |
    Format-Table IPAddress, LinkLayerAddress, State -AutoSize | Out-String

  $i = (Get-NetAdapter -Name $nic).ifIndex
  "`n--- Ping fe80::1%$i (Nokia link-local)"
  ping -n 2 "fe80::1%$i"
  "`n--- Ping usual IPv4 addresses"
  foreach ($ip in '192.168.1.254', '192.168.1.1') { "$ip -> " + (Test-Connection $ip -Count 1 -Quiet) }

  "`n--- Web UI over IPv6 link-local"
  foreach ($s in 'http', 'https') {
    $u   = "${s}://[fe80::1%25$i]/"
    $out = Join-Path $logs "login_page_${s}_$ts.html"
    $code = & curl.exe -gks -m 5 -o $out -w '%{http_code}' $u
    "$u -> HTTP $code  (saved logs\login_page_${s}_$ts.html)"
  }
} *>&1 | Tee-Object -FilePath $log

"`nLog: $log"
