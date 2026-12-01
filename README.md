# Cloud NetOps Support Lab

Practice network-support lab for Linux firewall and ACL rules, an AWS free-tier VPC, a basic OpenZiti zero-trust overlay, WAN / LAN troubleshooting procedures, and a practice incident and service-request log.

## Hosts

| Host | Role |
| --- | --- |
| LINUX-01 | Linux practice host for nftables or ufw rules, WAN / LAN checks, the ticket log, and an optional local OpenZiti controller and edge router |
| AWS lab VPC | Optional free-tier VPC with a public subnet, a private subnet, and a security group used as a simple ACL. Add a lab VM only after you have an AWS account. |

## What's where

| Path | Contents |
| --- | --- |
| [queue/tickets.csv](queue/tickets.csv) | Practice ticket log. Shipped rows are open and labelled `sample-template`. |
| [queue/tickets.md](queue/tickets.md) | Markdown view of the same log |
| [docs/document-ticket.md](docs/document-ticket.md) | How to document a ticket |
| [docs/escalation.md](docs/escalation.md) | When and how to escalate |
| [docs/sla-tracking.md](docs/sla-tracking.md) | Lab-only sample SLA matrix and how to track targets |
| [docs/wan-lan-troubleshooting.md](docs/wan-lan-troubleshooting.md) | Connectivity, DNS, route and firewall / ACL checks |
| [firewall/lab.nft](firewall/lab.nft) | nftables ruleset. Check with `sudo nft -c -f firewall/lab.nft` before applying. |
| [firewall/ufw-lab.sh](firewall/ufw-lab.sh) | Equivalent ufw commands |
| [docs/aws-vpc-setup.md](docs/aws-vpc-setup.md) | AWS free-tier VPC setup steps |
| [scripts/create-lab-vpc.sh](scripts/create-lab-vpc.sh) | Optional AWS CLI helper that uses variables, not preset resource IDs |
| [docs/openziti-lab-setup.md](docs/openziti-lab-setup.md) | OpenZiti controller, edge router, identity enrollment, a sample service and policies, and a short overlay vs VPN note |
| [scripts/summarise_tickets.py](scripts/summarise_tickets.py) | Prints counts and ageing against sample SLA targets |
| [templates/](templates/) | Blank ticket, escalation and status-update forms |

## Run the ticket helper

From the repository root, with Python 3.10 or newer (standard library only):

```bash
python3 scripts/summarise_tickets.py queue/tickets.csv --now 2026-12-01T11:01:00+05:30
```

Omit `--now` to use the current time. The helper reports counts and ageing for the rows in the log. It does not invent closure rates or customer SLA metrics.

## Firewall, AWS VPC and OpenZiti

Edit the management CIDR in the firewall files before you apply them on LINUX-01. Check nftables syntax, then apply only on a practice host:

```bash
sudo nft -c -f firewall/lab.nft
sudo nft -f firewall/lab.nft
```

Or review and run [firewall/ufw-lab.sh](firewall/ufw-lab.sh). Follow [docs/aws-vpc-setup.md](docs/aws-vpc-setup.md) when you have an AWS account, and [docs/openziti-lab-setup.md](docs/openziti-lab-setup.md) for a local OpenZiti overlay. Do not commit cloud keys, enrollment JWTs or identity files.

MIT License.
