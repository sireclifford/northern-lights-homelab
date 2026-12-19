# Northern Lights Care Home: Windows Server Home Lab

A hands-on IT lab simulating the network of a fictional 15-staff long-term care home in Yellowknife. Built on Hyper-V to practise the day-to-day work of an IT support technician: identity management, networking, Group Policy, security and PowerShell automation.

> This is a lab environment I designed and built myself. The company, staff and scenario are fictional.

## The scenario

Northern Lights Care Home had separate accounts on every PC, passwords on sticky notes, and resident care notes kept on a USB stick. As their first IT technician, I built a central Windows domain so every staff member has one work account, private department folders, and PCs that enforce privacy rules automatically.

## Architecture

```mermaid
flowchart LR
  subgraph Host["ThinkPad host (Hyper-V)"]
    GW["Laptop gateway + NAT<br/>192.168.100.1"]
    SW["NL-Switch<br/>Internal virtual switch"]
    DC["NL-DC01<br/>Windows Server 2025<br/>AD DS, DNS, DHCP<br/>192.168.100.10"]
    DC2["NL-DC02<br/>Windows Server 2025<br/>AD DS, DNS<br/>192.168.100.11"]
    PC["NL-PC01<br/>Windows 11 Enterprise<br/>DHCP client"]
  end
  NET["Internet"]
  DC --- SW
  DC2 --- SW
  DC <-. replication .-> DC2
  PC --- SW
  SW --- GW
  GW --> NET
```

| Item | Value |
|---|---|
| Domain | nlcare.internal (NetBIOS: NLCARE) |
| Network | 192.168.100.0/24, gateway .1, NAT to the internet |
| DHCP scope | 192.168.100.100 to .200, with router and DNS options |
| Servers | NL-DC01: Windows Server 2025 (AD DS, DNS, DHCP, file shares)<br/>NL-DC02: Windows Server 2025 (AD DS, DNS) |
| Client | NL-PC01: Windows 11 Enterprise, domain-joined |

## What I built

- **Virtual network:** Hyper-V internal switch with NAT, planned IP addressing and a static IP for the domain controller
- **Active Directory:** a new forest and domain, with DNS forwarding for internet names
- **DHCP:** authorized scope handing out address, gateway, DNS server and domain name
- **Directory structure:** OUs per department, security groups, staff accounts and a Disabled Users OU
- **Help-desk tasks:** identity-verified password resets, a domain account lockout policy, and lockout investigation using Security event 4740
- **File sharing:** department shares using share and NTFS permissions (least privilege, need to know)
- **Group Policy:** drive mapping with item-level targeting, and a workstation security baseline (5-minute screen lock, USB storage blocked, logon banner, last user hidden)
- **PowerShell automation:** bulk onboarding from a CSV file and a full offboarding script, both with logging
- **Monitoring:** a daily health-check script (services, disk space, replication, backups, locked-out accounts, DHCP scope usage) run by Task Scheduler at 6:30 AM, with OK/WARN/FAIL results saved to a dated report
- **Redundancy:** a second domain controller with replication verified by repadmin, DNS on both DCs, and a failover test with the first DC powered off
- **Backup and recovery:** a dedicated backup disk, a scheduled nightly backup of the file shares with a tested restore, and the AD Recycle Bin to restore a deleted account with its original SID and groups
- **Off-network testing:** moved a domain PC to an external network (Hyper-V External switch) and documented cached logons, DNS failure and recovery

## Scripts

| Script | What it does |
|---|---|
| [New-NLStaff.ps1](scripts/New-NLStaff.ps1) | Creates staff accounts from HR's CSV list: builds usernames, places each in the right OU and group, skips existing accounts and logs every action |
| [Remove-NLStaff.ps1](scripts/Remove-NLStaff.ps1) | Offboards a leaver: disables the account, removes group access, records the ticket number and moves it to Disabled Users |
| [Get-NLHealth.ps1](scripts/Get-NLHealth.ps1) | Daily health check: services, disk space, replication, backup age, locked-out accounts and DHCP usage. Marks each OK/WARN/FAIL and saves a dated report; runs at 6:30 AM via Task Scheduler |

## Skills demonstrated

Windows Server 2025 · Active Directory · DNS · DHCP · Group Policy · NTFS and share permissions · Hyper-V · TCP/IP addressing and NAT · PowerShell scripting · Windows Server Backup · AD replication (repadmin) · Task Scheduler · Troubleshooting (APIPA, DNS, cached credentials) · Documentation · Ticket notes

## Screenshots

| | |
|---|---|
| ![Active Directory structure](screenshots/ad-structure.png) | ![DHCP lease for NL-PC01](screenshots/dhcp-leases.png) |
| ![Mapped drives for a nurse](screenshots/mapped-drives.png) | ![Logon banner](screenshots/logon-banner.png) |
| ![User Group Policy results](screenshots/gpo-user.png) | ![Computer Group Policy results](screenshots/gpo-computer.png) |
| ![Disabled account after offboarding](screenshots/account-disabled.png) | ![Restored files from backup](screenshots/backup-restore.png) |
| ![Daily health-check report](screenshots/health-report.png) | |

## Case studies

Real problems I hit while building the lab, written up as tickets: symptoms, investigation, fix and lessons.

| # | Case study |
|---|---|
| 01 | [Failed ping, working gateway](case-studies/01-failed-ping-working-gateway.md) |
| 02 | [Command on the wrong machine](case-studies/02-command-on-the-wrong-machine.md) |
| 03 | [DNS timeouts and a 169.254 address (DHCP server down)](case-studies/03-apipa-dhcp-server-down.md) |
| 04 | [Second DC running, but "the domain isn't available"](case-studies/04-failover-client-never-got-new-dns.md) |

## Roadmap

- [x] Test a domain PC on an external network
- [x] Backup and tested restore (file shares and AD Recycle Bin)
- [ ] System state backup of the domain controller
- [x] Second domain controller for redundancy
- [ ] DHCP failover between both DCs
- [x] Daily health-report script
- [ ] Ticketing workflow in ServiceNow
- [ ] Hybrid identity with Microsoft Entra ID