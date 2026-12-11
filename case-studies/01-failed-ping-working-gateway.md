# Case study 1: The gateway "didn't answer", but it was working

## Problem
After giving the domain controller (NL-DC01) its static IP, I ran three connectivity tests. The ping to the default gateway (192.168.100.1) failed with 100% packet loss.

## What I checked
| Test | Result |
|---|---|
| `ping 192.168.100.1` (gateway) | No reply |
| `ping 8.8.8.8` (internet) | Replies |
| `Resolve-DnsName microsoft.com` (DNS) | Resolved |

## Cause
Traffic to 8.8.8.8 must pass through the gateway, so the gateway was clearly working. The host's Windows Defender Firewall blocks incoming ICMP echo requests (ping) by default, so the gateway simply wasn't answering pings.

## Fix
No fix was needed. I confirmed connectivity by testing one layer further instead of stopping at the first failure.

## Lesson
A failed ping doesn't always mean a device is down: a firewall may be blocking ICMP. Troubleshoot by layers (local network, then internet, then DNS) before deciding something is broken.