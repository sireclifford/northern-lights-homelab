# Case study 2: The right command on the wrong machine

## Problem
While giving the Windows 11 client (NL-PC01) a static IP, `New-NetIPAddress` kept failing with "Inconsistent parameters PolicyStore PersistentStore and Dhcp Enabled", and later "Instance DefaultGateway already exists".

## What I checked
- The commands themselves were correct.
- `ipconfig /all` showed several adapters (Wi-Fi, Ethernet, vEthernet), but the client VM has only one.
- I ran `hostname`, and it returned the laptop's name, not the VM's.

## Cause
I was typing into the Hyper-V host's PowerShell window, not the virtual machine's. Windows refused the change because the host's physical Ethernet adapter gets its address from DHCP.

## Fix
1. Reverted the partial changes on the host: removed the stray IP and route, and re-enabled DHCP on its Ethernet adapter.
2. Ran the commands inside the VM after confirming with `hostname`.

## Lesson
Before running any command that changes settings, confirm which machine you are on. `hostname` takes one second and prevents changes to the wrong computer, which matters even more when managing many machines remotely.