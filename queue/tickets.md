# Practice ticket log

Markdown view of [tickets.csv](tickets.csv). Every row is a `sample-template`, left open, and is not a closed or customer ticket. Copy [templates/ticket.md](../templates/ticket.md) when you log a real practice case, then add a new row to the CSV.

| ticket_id | sample_type | type | priority | description | status | open_time | sla_target | escalation | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| INC-001 | sample-template | incident | P2 | Lab host cannot reach the default gateway on the lab LAN | open | 2026-12-01T08:00:00+05:30 | 2026-12-01T16:00:00+05:30 |  | Sample template only. Use for WAN / LAN gateway checks. |
| INC-002 | sample-template | incident | P1 | No DNS resolution from the lab Linux host | open | 2026-12-01T10:45:00+05:30 | 2026-12-01T14:45:00+05:30 |  | Sample template only. Use for DNS troubleshooting steps. |
| INC-003 | sample-template | incident | P2 | Route missing to the private lab subnet after a reboot | open | 2026-11-30T20:00:00+05:30 | 2026-12-01T04:00:00+05:30 |  | Sample template only. Use for route table checks. |
| SR-001 | sample-template | service request | P3 | Add an nftables allow rule for lab SSH from the management subnet | open | 2026-11-30T10:00:00+05:30 | 2026-12-02T10:00:00+05:30 |  | Sample template only. Use when practising a documented firewall change. |
