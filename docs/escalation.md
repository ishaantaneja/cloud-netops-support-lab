# Procedure: escalate a ticket

Escalate when first-line steps in [wan-lan-troubleshooting.md](wan-lan-troubleshooting.md) or the relevant firewall or cloud notes are exhausted, when the next action needs a change you are not allowed to make, or when the resolution target in [sla-tracking.md](sla-tracking.md) is at risk.

## What to complete first

- The ticket form is up to date: checks, actions, current state, and the last reporter update.
- You have a clear reason for escalation, not only "please fix".
- Passwords, cloud keys, OpenZiti enrollment JWTs and identity files are not in the ticket.

## How to escalate

1. Copy [templates/escalation-note.md](../templates/escalation-note.md).
2. Fill in the reason, checks already taken, current state, requested next steps, and who was last informed.
3. Set the ticket status to `escalated`. Point the escalation at a named lab role (for example `L2 Network`), not at a client team.
4. Update the `escalation` and `notes` columns in [queue/tickets.csv](../queue/tickets.csv).
5. Tell the reporter that the ticket has been raised, and that they will get another update when the next role picks it up.

Stay with the ticket until the next role acknowledges it. Do not leave an escalated ticket silent.
