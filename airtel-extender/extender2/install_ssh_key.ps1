# USER RUNS THIS THEMSELVES. Adds this PC's public SSH key to the 2nd extender (Qualcomm, OpenWrt).
# You type the router root password into the ssh prompt; it is never stored or shown to Claude.
# Effect on router: appends one line to /etc/dropbear/authorized_keys (password login keeps working).
$pub = "$env:USERPROFILE\.ssh\id_ed25519.pub"
Get-Content $pub | ssh -o UserKnownHostsFile=G:/research/newWork/extender2/known_hosts root@fe80::7ebf:77ff:fea1:8d08%5 `
  "mkdir -p /etc/dropbear; cp -n /etc/dropbear/authorized_keys /etc/dropbear/authorized_keys.bak 2>/dev/null; cat >> /etc/dropbear/authorized_keys; chmod 600 /etc/dropbear/authorized_keys; echo KEY_INSTALLED"
