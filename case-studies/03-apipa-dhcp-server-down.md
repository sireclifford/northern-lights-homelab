# Case Study 03: DNS timeouts and a 169.254 address

## Summary
After a network move, NL-PC01 could not resolve `nlcare.internal`. The PC had an APIPA address because the DHCP server (NL-DC01) was powered off. I started the DC and renewed the lease, and the issue was resolved.

## Symptoms
- `Resolve-DnsName nlcare.internal` returned: *"This operation returned because the timeout period expired."*
- The user could still sign in to Windows.

## Investigation
1. **Timeout vs "does not exist".** A timeout means no DNS server answered at all. "Does not exist" means a server answered but didn't know the name. So the problem was reaching DNS, not the DNS records.
2. **`ipconfig /all` on NL-PC01:**
   - IPv4: `169.254.96.218` (APIPA)
   - Default gateway: blank
   - DNS servers: `fec0:0:0:ffff::1` (Windows placeholder = none configured)
3. **APIPA means DHCP was unreachable.** Windows assigns itself 169.254.x.x when no DHCP server replies.
4. **On the Hyper-V host, `Get-VM`** showed NL-DC01 was **Off**. NL-DC01 runs DHCP and DNS.

## Why the user could still sign in
Windows cached credentials. Sarah had signed in on NL-PC01 before, so Windows verified her password against a locally cached hash. A cached logon gives no mapped drives, no Group Policy updates, and no awareness of recent password resets. A user who had never signed in on that PC would be refused.

## Fix
On the host:
```powershell
Start-VM -Name "NL-DC01"
Connect-VMNetworkAdapter -VMName "NL-PC01" -SwitchName "NL-Switch"
```
On NL-PC01:
```powershell
ipconfig /release
ipconfig /renew
ipconfig /all
```

## Result
NL-PC01 received `192.168.100.1xx`, gateway `192.168.100.1` and DNS `192.168.100.10`. `Resolve-DnsName nlcare.internal` resolved.

## Ticket note
> User reported DNS lookups timing out on NL-PC01. ipconfig showed APIPA 169.254.96.218, so DHCP was unreachable. Found NL-DC01 (DHCP/DNS) powered off. Started NL-DC01 and renewed the lease. PC received 192.168.100.x and resolves nlcare.internal. Resolved.

## Lessons
- **169.254.x.x = check DHCP first.**
- A successful Windows sign-in does not prove the domain controller is reachable. Check with `echo $env:LOGONSERVER`.
- In this lab, start NL-DC01 before NL-PC01.
