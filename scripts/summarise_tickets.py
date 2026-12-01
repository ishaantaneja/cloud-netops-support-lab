#!/usr/bin/env python3
"""Summarise the practice ticket log.

Prints counts by type, priority and status, and ageing against each row's
sla_target. This helper does not invent closure rates or customer SLA metrics.
"""

from __future__ import annotations

import argparse
import csv
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

REQUIRED_COLUMNS = (
    "ticket_id",
    "sample_type",
    "type",
    "priority",
    "description",
    "status",
    "open_time",
    "sla_target",
    "escalation",
    "notes",
)


def parse_timestamp(value: str, field: str, ticket_id: str) -> datetime:
    text = value.strip()
    if not text:
        raise SystemExit(f"{ticket_id}: {field} is empty. Use ISO 8601 with a timezone offset.")
    try:
        parsed = datetime.fromisoformat(text)
    except ValueError as exc:
        raise SystemExit(
            f"{ticket_id}: {field} {value!r} is not ISO 8601 (for example 2026-12-01T11:01:00+05:30)."
        ) from exc
    if parsed.tzinfo is None:
        raise SystemExit(
            f"{ticket_id}: {field} {value!r} is missing a timezone offset."
        )
    return parsed


def parse_now(value: str | None) -> datetime:
    if value is None:
        return datetime.now(timezone.utc).astimezone()
    try:
        parsed = datetime.fromisoformat(value)
    except ValueError as exc:
        raise SystemExit(
            f"--now {value!r} is not ISO 8601 (for example 2026-12-01T11:01:00+05:30)."
        ) from exc
    if parsed.tzinfo is None:
        raise SystemExit(f"--now {value!r} is missing a timezone offset.")
    return parsed


def format_duration(seconds: int) -> str:
    negative = seconds < 0
    seconds = abs(seconds)
    days, rem = divmod(seconds, 86400)
    hours, rem = divmod(rem, 3600)
    minutes, _ = divmod(rem, 60)
    parts: list[str] = []
    if days:
        parts.append(f"{days}d")
    if hours or days:
        parts.append(f"{hours}h")
    parts.append(f"{minutes:02d}m" if hours or days else f"{minutes}m")
    text = " ".join(parts)
    return f"-{text}" if negative else text


def load_rows(path: Path) -> list[dict[str, str]]:
    if not path.is_file():
        raise SystemExit(f"Ticket log not found: {path}")
    rows: list[dict[str, str]] = []
    with path.open(newline="", encoding="utf-8") as handle:
        # Skip leading comment lines so the CSV header is the first parsed row.
        data_lines = [line for line in handle if not line.startswith("#")]
    reader = csv.DictReader(data_lines)
    if reader.fieldnames is None:
        raise SystemExit(f"{path} has no header row.")
    missing = [name for name in REQUIRED_COLUMNS if name not in reader.fieldnames]
    if missing:
        raise SystemExit(f"{path} is missing columns: {', '.join(missing)}")
    for index, raw in enumerate(reader, start=2):
        ticket_id = (raw.get("ticket_id") or "").strip() or f"row {index}"
        if not any((raw.get(name) or "").strip() for name in REQUIRED_COLUMNS):
            continue
        row = {name: (raw.get(name) or "").strip() for name in REQUIRED_COLUMNS}
        if not row["ticket_id"] or not row["type"] or not row["priority"] or not row["status"]:
            raise SystemExit(
                f"{ticket_id}: ticket_id, type, priority and status are required."
            )
        row["_open_time"] = parse_timestamp(row["open_time"], "open_time", ticket_id)  # type: ignore[assignment]
        row["_sla_target"] = parse_timestamp(row["sla_target"], "sla_target", ticket_id)  # type: ignore[assignment]
        rows.append(row)
    return rows


def print_counts(title: str, values: list[str]) -> None:
    print(title)
    counts = Counter(values)
    if not counts:
        print("  (none)")
        return
    width = max(len(key) for key in counts)
    for key in sorted(counts):
        print(f"  {key:<{width}}  {counts[key]}")
    print()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Print counts and SLA ageing for a practice ticket log. "
            "Does not invent closure rates or customer SLA metrics."
        )
    )
    parser.add_argument("csv_path", type=Path, help="Path to the ticket log CSV")
    parser.add_argument(
        "--now",
        help="ISO 8601 timestamp with offset used as 'now' (default: the current local time)",
    )
    args = parser.parse_args(argv)

    rows = load_rows(args.csv_path)
    now = parse_now(args.now)

    sample_labels = Counter(row["sample_type"] or "(unlabelled)" for row in rows)
    print(f"Tickets: {len(rows)}")
    print(f"Now: {now.isoformat(timespec='seconds')}")
    print("Row labels:")
    for label, count in sorted(sample_labels.items()):
        print(f"  {label}: {count}")
    print()

    print_counts("By type:", [row["type"] for row in rows])
    print_counts("By priority:", [row["priority"] for row in rows])
    print_counts("By status:", [row["status"] for row in rows])

    print("Ageing vs sample SLA target:")
    if not rows:
        print("  (none)")
        return 0

    headers = (
        "ticket_id",
        "type",
        "priority",
        "status",
        "open_for",
        "sla_target",
        "sla_state",
    )
    table: list[list[str]] = []
    sla_states: list[str] = []
    for row in rows:
        open_time: datetime = row["_open_time"]  # type: ignore[assignment]
        sla_target: datetime = row["_sla_target"]  # type: ignore[assignment]
        open_for = int((now - open_time).total_seconds())
        remaining = int((sla_target - now).total_seconds())
        if remaining >= 0:
            state = f"remaining {format_duration(remaining)}"
            sla_states.append("remaining")
        else:
            state = f"overdue {format_duration(-remaining)}"
            sla_states.append("overdue")
        table.append(
            [
                row["ticket_id"],
                row["type"],
                row["priority"],
                row["status"],
                format_duration(open_for),
                row["sla_target"],
                state,
            ]
        )

    widths = [len(name) for name in headers]
    for rec in table:
        for i, cell in enumerate(rec):
            widths[i] = max(widths[i], len(cell))
    header_line = "  ".join(name.ljust(widths[i]) for i, name in enumerate(headers))
    print(header_line)
    print("  ".join("-" * widths[i] for i in range(len(headers))))
    for rec in table:
        print("  ".join(cell.ljust(widths[i]) for i, cell in enumerate(rec)))
    print()
    print_counts("By SLA state:", sla_states)
    return 0


if __name__ == "__main__":
    sys.exit(main())
