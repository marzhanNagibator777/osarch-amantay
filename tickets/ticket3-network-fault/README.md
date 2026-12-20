# Ticket 3 — The intern cannot see the shared folder

## 1. What was asked
> From: Madina S. (Accounts)
> Subject: internet not working on the new machines
> The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting.

## 2. What was actually needed
The request bundles two separate problems ("cannot open the shared folder" and "internet is broken") without specifying the VM IP addresses, the exact shared folder path, the error message on screen, or whether anything changed over the weekend. Treating both symptoms as one fault is misleading: DNS failure breaks name-based access even when IP connectivity works, and shared-folder access also depends on SMB client services and permissions. I would have asked Madina for the exact error text and the UNC path to the share; instead, I assumed the machines were on a standard VMware NAT subnet (`192.168.140.0/24`) and diagnosed both guests from Layer 3 upward using only the command line.

## 3. What I did
1. **Linux VM (`bash`):** Checked interface and routing (`ip addr`, `ip route`, `ping -c 3 8.8.8.8`) and confirmed IP connectivity worked. Found `ping -c 3 google.com` failed with `Temporary failure in name resolution`, traced it via `resolvectl status` to the broken DHCP-assigned DNS `192.168.140.2`, and verified `nslookup google.com 8.8.8.8` succeeded. Updated `/etc/netplan/00-installer-config.yaml` with `dhcp4-overrides: use-dns: false`, `dhcp6-overrides: use-dns: false`, and `nameservers: [8.8.8.8, 1.1.1.1]`, then ran `sudo netplan apply` so the fix survives a reboot.
2. **Windows VM (`CMD`):** Verified `ipconfig /all`, `route print`, `ping -n 3 8.8.8.8`, and `ping -n 3 google.com` — all succeeded with 0% loss. Ruled out proxy, `hosts` tampering, firewall state, and stopped SMB services using `netsh winhttp show proxy`, `type C:\Windows\System32\drivers\etc\hosts`, `netsh advfirewall show allprofiles state`, and `sc query LanmanWorkstation`.

**Which shell made the search easier and why:**
`bash` on Linux made the search easier because the diagnostic outputs (`ip addr`, `ip route`, `resolvectl status`) are concise and focused on one task each, and fixing the root cause permanently only required editing one readable YAML file (`/etc/netplan/00-installer-config.yaml`) and running `sudo netplan apply`. On Windows, `CMD` spreads equivalent checks across several verbose tools with different syntax (`ipconfig`, `route`, `netsh`, `sc`).

## 4. Evidence
* [transcript-linux.md](transcript-linux.md) — four-column CLI diagnostic transcript for the Linux VM, including dead ends (`Permission denied` without `sudo` and the `dhcp6_overrides` Netplan error).
* [transcript-windows.md](transcript-windows.md) — four-column CLI diagnostic transcript for the Windows VM confirming IP, routing, DNS, proxy, `hosts`, firewall, and SMB client status.
* [explanation.md](explanation.md) — three-sentence non-technical explanation written for Madina.
* [evidence/01-linux-dns-error.png](evidence/01-linux-dns-error.png) — Linux VM initial state: IP and routing work (`ping 8.8.8.8` succeeds), while `ping google.com` fails with `Temporary failure in name resolution`.
* [evidence/02-linux-dns-fixed.png](evidence/02-linux-dns-fixed.png) — Linux VM after updating `/etc/netplan/00-installer-config.yaml` and running `sudo netplan apply`: `resolvectl status` shows `8.8.8.8 1.1.1.1` and `ping google.com` succeeds with 0% packet loss.

## 5. What I would do differently
Before editing Netplan, I would read the entire YAML configuration first (including `dhcp6: true`) so I would include `dhcp6-overrides` on the first attempt instead of hitting the validation error, and on the Windows VM I would ask for the exact UNC path and test `net view \\<server>` directly to verify share permissions.
