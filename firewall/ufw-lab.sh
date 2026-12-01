#!/usr/bin/env bash
# Equivalent ufw commands for the intents in firewall/lab.nft.
# Review and set LAB_MGMT_CIDR before running. Apply only on a practice host.
# Running this script changes the host firewall and can drop your SSH session
# if LAB_MGMT_CIDR does not include your current client address.
#
# Usage, from the repository root, on LINUX-01:
#   chmod +x firewall/ufw-lab.sh
#   sudo LAB_MGMT_CIDR=10.20.0.0/24 ./firewall/ufw-lab.sh

set -euo pipefail

LAB_MGMT_CIDR="${LAB_MGMT_CIDR:-}"
if [[ -z "${LAB_MGMT_CIDR}" ]]; then
  echo "Set LAB_MGMT_CIDR to your lab management subnet or host /32 before running." >&2
  exit 1
fi

# Incoming traffic is denied unless a rule allows it (matches input policy drop).
ufw default deny incoming

# This host may start outbound connections (matches output policy accept).
ufw default allow outgoing

# This host is not a router in the default lab (matches forward policy drop).
ufw default deny routed

# Allow traffic on the loopback interface.
ufw allow in on lo

# ACL: accept SSH only from the lab management CIDR.
# ufw already allows packets for connections this host accepted.
ufw allow from "${LAB_MGMT_CIDR}" to any port 22 proto tcp comment 'ACL: SSH from lab management subnet'

# IPv4 ICMP echo and IPv6 neighbour discovery are typically already allowed in
# /etc/ufw/before.rules and /etc/ufw/before6.rules. Review those files rather
# than adding a second ICMP path unless you have removed the defaults.

# Enable the firewall. ufw will prompt unless you pass --force; this script
# does not force-enable, so you can still stop if the planned rules look wrong.
ufw enable
ufw status verbose
