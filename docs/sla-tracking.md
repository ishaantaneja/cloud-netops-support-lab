# Procedure: track tickets against sample SLA targets

These targets are for the practice ticket log only. They are not a customer or employer SLA, and they are not measured service levels.

## Sample SLA matrix (lab only)

Clock both targets from `open_time` in [queue/tickets.csv](../queue/tickets.csv). Use calendar time so the helper can compare timestamps directly.

| Priority | When to use | Response target | Resolution target |
| --- | --- | --- | --- |
| P1 | Lab connectivity is down with no workaround (for example no DNS and no route to the gateway). | 15 minutes | 4 hours |
| P2 | A major path is broken. A workaround may exist but it is limited (default route, a missing private-subnet route, or SSH from the management subnet). | 1 hour | 8 hours |
| P3 | A limited issue or a standard service request (a documented firewall change, a subnet or security-group update). | 4 hours | 2 calendar days |
| P4 | Documentation or a non-urgent change. | 1 calendar day | 5 calendar days |

## How to set and track the target

1. Classify the ticket and pick a priority from the matrix above.
2. Set `sla_target` on the row to `open_time` plus the resolution target, as ISO 8601 with the same timezone offset.
3. Work toward the response target first (acknowledge, start checks, send a status update).
4. Re-check ageing while the ticket is open:

```bash
python3 scripts/summarise_tickets.py queue/tickets.csv
python3 scripts/summarise_tickets.py queue/tickets.csv --now 2026-12-01T11:01:00+05:30
```

The helper prints counts and whether each open row is still inside or past its `sla_target`. It does not calculate closure rates or customer SLA metrics.

If the target is at risk and first-line steps are not enough, follow [escalation.md](escalation.md) rather than letting the ticket go quiet.
