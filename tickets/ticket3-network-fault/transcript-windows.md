# Ticket 3 — Windows VM Diagnostic Transcript (CMD)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `ipconfig /all` | Valid IPv4, gateway, and DNS via DHCP | `192.168.140.133/24`, Gateway `192.168.140.2`, DNS `192.168.140.2` | Adapter `Ethernet0` has full DHCP configuration |
| `route print` | Default route `0.0.0.0` via `192.168.140.2` | `0.0.0.0 0.0.0.0 192.168.140.2 192.168.140.133` | Default route is present and active |
| `ping -n 3 8.8.8.8` | Replies from `8.8.8.8` | `Sent = 3, Received = 3, Lost = 0 (0% loss)` | Outbound IP connectivity is working |
| `ping -n 3 google.com` | Replies from `google.com` | `Sent = 3, Received = 3, Lost = 0 (0% loss)` (`142.251.110.113`) | DNS resolution works on Windows VM |
| `netsh winhttp show proxy` | Direct access or misconfigured proxy | `Direct access (no proxy server).` | Dead end: no WinHTTP proxy is blocking traffic |
| `type C:\Windows\System32\drivers\etc\hosts` | Suspicious static entries | Default commented sample file only | Dead end: `hosts` file has not been tampered with |
| `netsh advfirewall show allprofiles state` | Firewall state per profile | `Domain: ON`, `Private: ON`, `Public: ON` | Firewall is enabled on all profiles; no disabled-service anomaly |
| `sc query LanmanWorkstation` | SMB client service running | `STATE : 4 RUNNING` | Windows SMB client (needed for shared folders) is healthy and running |
