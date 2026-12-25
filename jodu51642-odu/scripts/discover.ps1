# JODU51642 ODU discovery script
# Usage (Admin PowerShell):  powershell -ExecutionPolicy Bypass -File .\discover.ps1 -Adapter "Ethernet"
# PC ka LAN cable seedha ODU (PoE injector ke "DATA/LAN" port) se jodo, phir chalao.
param(
    [string]$Adapter = "Ethernet"
)

$ts  = Get-Date -Format "yyyyMMdd-HHmmss"
$log = Join-Path $PSScriptRoot "..\logs\discover-$ts.log"
Start-Transcript -Path $log | Out-Null

Write-Host "=== Adapters ==="
Get-NetAdapter | Format-Table Name, Status, LinkSpeed, MacAddress -AutoSize

Write-Host "=== Current IP on $Adapter ==="
Get-NetIPAddress -InterfaceAlias $Adapter -AddressFamily IPv4 -ErrorAction SilentlyContinue | Format-Table IPAddress, PrefixLength, PrefixOrigin

Write-Host "=== ARP / neighbours on $Adapter (jo bhi device ne packet bheja) ==="
Get-NetNeighbor -InterfaceAlias $Adapter -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.State -ne 'Unreachable' -and $_.State -ne 'Permanent' } |
    Format-Table IPAddress, LinkLayerAddress, State

# Common default IPs used by 5G ODU / CPE / Jio gear
$candidates = @(
    @{ ip = "192.168.225.1"; pc = "192.168.225.50" },  # Qualcomm modem default
    @{ ip = "192.168.29.1";  pc = "192.168.29.50"  },  # Jio default
    @{ ip = "192.168.1.1";   pc = "192.168.1.50"   },
    @{ ip = "192.168.0.1";   pc = "192.168.0.50"   },
    @{ ip = "192.168.100.1"; pc = "192.168.100.50" },
    @{ ip = "192.168.8.1";   pc = "192.168.8.50"   },
    @{ ip = "169.254.1.1";   pc = "169.254.1.50"   }
)
$ports = 22, 23, 80, 443, 8080, 8443, 5555, 7547

foreach ($c in $candidates) {
    Write-Host "`n--- Trying $($c.ip) (PC = $($c.pc)/24) ---"
    Get-NetIPAddress -InterfaceAlias $Adapter -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object PrefixOrigin -eq 'Manual' | Remove-NetIPAddress -Confirm:$false -ErrorAction SilentlyContinue
    New-NetIPAddress -InterfaceAlias $Adapter -IPAddress $c.pc -PrefixLength 24 -ErrorAction SilentlyContinue | Out-Null
    Start-Sleep -Seconds 2
    if (Test-Connection -ComputerName $c.ip -Count 2 -Quiet) {
        Write-Host "  PING OK -> $($c.ip)" -ForegroundColor Green
        foreach ($p in $ports) {
            $t = New-Object Net.Sockets.TcpClient
            $ok = $t.ConnectAsync($c.ip, $p).Wait(800)
            if ($ok -and $t.Connected) { Write-Host "    port $p OPEN" -ForegroundColor Green }
            $t.Close()
        }
    } else {
        Write-Host "  no reply"
    }
}

Write-Host "`n=== Restore DHCP on $Adapter ==="
Get-NetIPAddress -InterfaceAlias $Adapter -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object PrefixOrigin -eq 'Manual' | Remove-NetIPAddress -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias $Adapter -Dhcp Enabled

Stop-Transcript | Out-Null
Write-Host "Log saved: $log"
