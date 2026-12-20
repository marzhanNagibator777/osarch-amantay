# Ticket 3 — Linux VM Diagnostic Transcript (bash)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `ip addr` | An IPv4 address in the VMware NAT subnet (`192.168.140.x`) | `ens33` is `UP`, assigned `192.168.140.131/24` | Interface is up and DHCP assigned a valid address |
| `ip route` | Default route via the NAT gateway | `default via 192.168.140.2 dev ens33` | Default routing is present |
| `ping -c 3 8.8.8.8` | Replies from Google DNS IP | `3 packets transmitted, 3 received, 0% packet loss` | Outbound IP connectivity works; fault is not routing or link |
| `ping -c 3 google.com` | Replies from `google.com` | `Temporary failure in name resolution` | Name resolution (DNS) is broken |
| `cat /etc/resolv.conf` | Upstream DNS server addresses | `nameserver 127.0.0.53` (systemd-resolved stub) | Must inspect `resolvectl status` to see the real upstream DNS |
| `resolvectl status` | Working upstream DNS server | `DNS Servers: 192.168.140.2` (VMware gateway) | The DHCP-assigned DNS server on `192.168.140.2` is failing to resolve names |
| `cat /etc/netplan/*.yaml` | Readable Netplan configuration | `Permission denied` | Dead end: forgot `sudo` because Netplan YAML files are root-only |
| `sudo cat /etc/netplan/00-installer-config.yaml` | Static or overridden DNS settings | `dhcp4: true`, `dhcp6: true`, no `nameservers` block | System relies purely on the broken DHCP-provided DNS |
| `nslookup google.com 8.8.8.8` | IP address returned from `8.8.8.8` | `Address: 142.251.143.14` | External DNS works directly; overriding DHCP DNS will fix it |
| `sudo netplan apply` (attempt 1, `dhcp4-overrides` only) | Clean apply with `8.8.8.8` / `1.1.1.1` | `ERROR: ens33: networkd requires that use-dns has the same value in both dhcp4_overrides and dhcp6_overrides` | Dead end: because `dhcp6: true` is enabled, `dhcp6-overrides: use-dns: false` is also required |
| `sudo netplan apply` (attempt 2, both overrides + `nameservers`) | No errors | Command returned silently with exit code 0 | Permanent configuration applied and survives reboot |
| `resolvectl status` | `DNS Servers: 8.8.8.8 1.1.1.1` | `DNS Servers: 8.8.8.8 1.1.1.1` | New DNS servers are active |
| `ping -c 3 google.com` | Replies from `google.com` | `3 packets transmitted, 3 received, 0% packet loss` | Name resolution and internet access are permanently restored |
