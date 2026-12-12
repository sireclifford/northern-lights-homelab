# Case Study 04: Second DC running, but "the domain isn't available"

## Summary
During a failover test, a user could not sign in with the first domain controller (NL-DC01) powered off, even though the second (NL-DC02) was healthy. The client had never received the updated DNS server list, because DHCP options only reach clients at lease renewal and the only DHCP server was the one that was off.

## Setup
- NL-DC02 promoted as a second DC with DNS. Replication verified: `repadmin /replsummary` showed 0 fails.
- DHCP option 6 (DNS servers) changed on NL-DC01 to hand out `192.168.100.10, 192.168.100.11`.
- NL-DC01 then powered off to simulate a crash.

## Symptoms
- grace.mensah (no cached logon on NL-PC01) got: *"We can't sign you in... the domain isn't available."*
- `ipconfig /renew` on NL-PC01 failed: *"unable to contact your DHCP server"*.

## Investigation
1. Signed in as a user with a cached logon to get a desktop for troubleshooting.
2. `ipconfig /renew` failure confirmed DHCP was down: DHCP runs only on NL-DC01.
3. The client therefore still held its old lease, with DNS set to `192.168.100.10` only. Every DC lookup went to the powered-off server, so it never discovered NL-DC02.
4. Useful checks for this kind of fault:
   - `ipconfig /all`: which DNS servers the client actually uses
   - `nltest /dsgetdc:nlcare.internal /force`: forces the client to locate a DC now
   - `net share` on the new DC: NETLOGON and SYSVOL must exist before it advertises as a DC

## Fix
1. Started NL-DC01 and ran `ipconfig /renew` on NL-PC01.
2. Confirmed `ipconfig /all` listed both `192.168.100.10` and `192.168.100.11`.
3. Powered off NL-DC01 again and retested.

## Result
grace.mensah signed in successfully. `echo $env:LOGONSERVER` returned `\\NL-DC02`. DNS resolution of `nlcare.internal` kept working.

## Ticket note
> Failover test: user unable to sign in with NL-DC01 offline. Client held an old DHCP lease pointing only at NL-DC01 for DNS; renewal failed because DHCP is hosted on NL-DC01. Renewed lease with NL-DC01 online to receive both DNS servers, then repeated test. User authenticated via NL-DC02. Resolved.

## Lessons
- A backup DC only helps if clients know about it. Check what clients actually received, not just what the server is configured to send.
- DHCP option changes reach clients at renewal (about halfway through the lease) or restart. Plan changes ahead of maintenance.
- DHCP on a single server is still a single point of failure. Next step: DHCP failover between both DCs.
