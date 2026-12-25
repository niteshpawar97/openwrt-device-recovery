# Phase 3 read-only checks: router Wi-Fi scan, packages, and password match test (no password ever printed/saved)
$r  = "root@fe80::a4f:66ff:fe43:68cc%5"
$o  = @("-o","BatchMode=yes","-o","ConnectTimeout=8","-o","UserKnownHostsFile=G:/research/newWork/known_hosts")
$log = "G:\research\newWork\logs\phase3_checks_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
function Get-KeyHash([string]$s){ $sha=[Security.Cryptography.SHA256]::Create(); -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | % { $_.ToString("x2") }) }
& {
"== Router scan (2.4 GHz radio phy0 + 5 GHz radio phy1) =="
"for d in phy0-ap0 phy1-sta0; do echo --- `$d; iwinfo `$d scan 2>&1 | grep -E 'Cell|ESSID|Channel|Signal|Encryption'; done" | ssh @o $r "sh -s"
"== Installed packages (apk) =="
ssh @o $r "apk list --installed 2>/dev/null | grep -Ei 'relayd|travelmate|wpad|hostapd|wireguard|tailscale|luci-proto'"
"== Password match test: router wifinet3 key vs PC profile <UPLINK_SSID>_5G =="
try {
  $routerKey = (ssh @o $r "uci -q get wireless.wifinet3.key") -join ""
  $pcLine = netsh wlan show profile name="<UPLINK_SSID>_5G" key=clear | Select-String "Key Content"
  if ($pcLine) { $pcKey = ($pcLine.ToString() -split ":\s*",2)[1].Trim()
    if ((Get-KeyHash $routerKey) -eq (Get-KeyHash $pcKey)) { "RESULT: MATCH" } else { "RESULT: NO MATCH" }
  } else { "PC profile key not readable" }
} catch { "match test error (details suppressed)" }
$routerKey=$null; $pcKey=$null
} *>&1 | Tee-Object $log
