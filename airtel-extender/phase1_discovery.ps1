# Phase 1 - Windows network discovery (read-only, changes nothing)
$out = "G:\research\newWork\logs"
$ts  = Get-Date -Format "yyyyMMdd_HHmmss"
$log = Join-Path $out "phase1_$ts.txt"

function Section($name, [scriptblock]$cmd) {
    "`n===== $name =====" | Out-File $log -Append -Encoding utf8
    try { & $cmd 2>&1 | Out-String -Width 250 | Out-File $log -Append -Encoding utf8 }
    catch { "ERROR: $_" | Out-File $log -Append -Encoding utf8 }
}

Section "ipconfig /all"            { ipconfig /all }
Section "route print"              { route print }
Section "arp -a"                   { arp -a }
Section "Get-NetAdapter"           { Get-NetAdapter | Format-Table Name,InterfaceDescription,Status,MacAddress,LinkSpeed -AutoSize }
Section "Get-NetIPConfiguration"   { Get-NetIPConfiguration -Detailed }
Section "Interface metrics"        { Get-NetIPInterface -AddressFamily IPv4 | Sort InterfaceMetric | Format-Table ifIndex,InterfaceAlias,InterfaceMetric,Dhcp,ConnectionState -AutoSize }
Section "WiFi interface"           { netsh wlan show interfaces }

foreach ($ip in "192.168.225.1","192.168.1.1") {
    Section "ping $ip"             { ping -n 3 $ip }
    foreach ($p in 22,23,53,80,443) {
        Section "TCP $ip`:$p"      { $r = Test-NetConnection $ip -Port $p -WarningAction SilentlyContinue; "TcpTestSucceeded=$($r.TcpTestSucceeded) Iface=$($r.InterfaceAlias) Src=$($r.SourceAddress.IPAddress)" }
    }
    Section "HTTP $ip"             { try { $w = Invoke-WebRequest "http://$ip/" -UseBasicParsing -TimeoutSec 5; "Status=$($w.StatusCode)"; $w.Headers | Out-String; $w.Content.Substring(0,[Math]::Min(1500,$w.Content.Length)) } catch { "HTTP fail: $_" } }
}
Section "SSH banner 192.168.225.1" {
    try { $c = New-Object Net.Sockets.TcpClient; $c.Connect("192.168.225.1",22); $s=$c.GetStream(); $s.ReadTimeout=3000; $b=New-Object byte[] 256; $n=$s.Read($b,0,256); [Text.Encoding]::ASCII.GetString($b,0,$n); $c.Close() } catch { "no banner: $_" }
}
Section "ping 1.1.1.1"             { ping -n 3 1.1.1.1 }
Section "tracert 1.1.1.1"          { tracert -d -h 6 -w 1000 1.1.1.1 }
Section "nslookup google.com"      { nslookup google.com }

"Saved: $log"
