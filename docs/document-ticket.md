# Procedure: document a ticket

Use this procedure for every practice incident or service request in the lab log.

## 1. Open the record

1. Allocate the next ticket ID (`INC-` for an incident, `SR-` for a service request).
2. Add a row to [queue/tickets.csv](../queue/tickets.csv). Set `sample_type` to `sample-template` for shipped examples, or leave it as a label you use for your own practice rows. Do not present practice rows as customer tickets.
3. Copy [templates/ticket.md](../templates/ticket.md) and fill it as you work.

Capture:

- Type: `incident` (something is broken) or `service request` (a requested change, such as a firewall rule).
- Priority, using [sla-tracking.md](sla-tracking.md).
- Status: `open` when logged, `in-progress` when you start work, `escalated` if you raise it.
- `open_time` as ISO 8601 with a timezone offset.
- The reporter's words for the problem, the asset (for example LINUX-01), and any first symptom.

## 2. Keep the record current

Write checks and actions as you go, including the exact commands you ran. Keep passwords, cloud keys, OpenZiti enrollment JWTs and identity files out of the ticket.

Send a short update with [templates/status-update.md](../templates/status-update.md) when you start work, when you need something from the reporter, and when the state changes. Update the CSV status, escalation and notes columns at the same time.

## 3. Finish or raise

If first-line steps restore service, confirm with the reporter, then record what fixed it. Do not invent a closure or add a closed row you have not worked.

If first-line steps are exhausted, or the SLA target is at risk, follow [escalation.md](escalation.md).
