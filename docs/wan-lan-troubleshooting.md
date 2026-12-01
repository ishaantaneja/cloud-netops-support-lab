# Procedure: WAN / LAN troubleshooting

Use these checks on LINUX-01 when a practice incident involves connectivity, DNS, routes, or firewall / ACL rules. Replace placeholders such as `GATEWAY_IP`, `TARGET_HOST` and `RESOLVER_IP` with addresses from your lab. Record the commands you run and what you observe in the ticket. This page does not include sample command output.

## 1. Local interfaces and addressing

```bash
ip -br link
ip -br addr
ip -4 addr show
ip -6 addr show
```

Confirm the expected interface is up and has the address you planned. If the link is down, check the cable, VM NIC, or cloud security group before changing routes or firewall rules.

## 2. Connectivity

```bash
ip -4 route show default
ping -c 4 GATEWAY_IP
ping -c 4 TARGET_HOST
traceroute -n TARGET_HOST
tracepath -n TARGET_HOST
mtr -rwz -c 20 TARGET_HOST
```

`ping` tests reachability and latency. If `traceroute` is not installed, `tracepath` is a common alternative. `mtr` is useful when you need a short repeated path sample. Start with the default gateway, then a host on the same LAN, then a host on the other side of the WAN or internet path.

## 3. DNS

```bash
cat /etc/resolv.conf
resolvectl status
getent hosts TARGET_NAME
dig TARGET_NAME A
dig TARGET_NAME AAAA
dig @RESOLVER_IP TARGET_NAME A
```

Compare a local stub lookup with a query sent straight to a known resolver. If ICMP to the resolver works but name lookups fail, inspect the resolver address, search domain and firewall rules for UDP/TCP 53.

## 4. Routes

```bash
ip route
ip -6 route
ip route get TARGET_HOST
ip neigh show
```

`ip route get` shows the route the kernel would use for that destination, including the egress interface and next hop. If the path should use the lab private subnet or a VPN / overlay interface, confirm that route is present after a reboot.

## 5. Firewall and ACL checks

```bash
sudo nft list ruleset
sudo nft list table inet lab_filter
sudo ufw status verbose
ss -tulpn
ss -tnp
```

Look for a dropped input or forward path, a missing SSH allow from the management subnet, or a process not listening on the expected port. Compare the live rules with [firewall/lab.nft](../firewall/lab.nft) or [firewall/ufw-lab.sh](../firewall/ufw-lab.sh). On an AWS lab VM, also compare the security-group rules in [aws-vpc-setup.md](aws-vpc-setup.md).

## 6. Capture a short conclusion

In the ticket, note which layer failed (link, address, route, DNS, firewall / ACL, or the remote service), what you changed, and whether the reporter can retry. If you cannot finish the work, follow [escalation.md](escalation.md).
