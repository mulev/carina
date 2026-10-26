#!/usr/bin/env python3
"""Universal ARB localization updater — upserts keys across locale files.

Input JSON format:
  {
    "ar": { "keyName": "translated value", ... },
    "fr": { "keyName": "translated value", ... }
  }

For each locale + key: existing key → update value, missing key → append.
English ("en") is updated if included in the input — add it deliberately.

Usage:
  python3 scripts/update_locales.py translations.json
  python3 scripts/update_locales.py -                 (read from stdin)
  python3 scripts/update_locales.py --dry-run translations.json
"""

import json
import sys
from pathlib import Path

L10N_DIR = Path(__file__).resolve().parent.parent / "lib" / "l10n"


def upsert_arb(path: Path, updates: dict) -> tuple[int, int]:
    """Returns (added_count, updated_count)."""
    text = path.read_text(encoding="utf-8")
    data = json.loads(text)
    trailing_newline = text.endswith("\n")

    added = updated = 0
    for key, value in updates.items():
        if key in data:
            if data[key] != value:
                data[key] = value
                updated += 1
        else:
            data[key] = value
            added += 1

    if added == 0 and updated == 0:
        return 0, 0

    out = json.dumps(data, ensure_ascii=False, indent=2)
    if trailing_newline:
        out += "\n"
    path.write_text(out, encoding="utf-8")
    return added, updated


def main() -> None:
    args = sys.argv[1:]
    dry_run = "--dry-run" in args
    args = [a for a in args if a != "--dry-run"]

    if not args:
        print("Usage: update_locales.py [--dry-run] <translations.json | ->", file=sys.stderr)
        sys.exit(1)

    src = args[0]
    payload = json.load(sys.stdin) if src == "-" else json.loads(Path(src).read_text(encoding="utf-8"))

    total_added = total_updated = total_skipped = 0

    for locale, updates in sorted(payload.items()):
        arb = L10N_DIR / f"carina_{locale}.arb"
        if not arb.exists():
            print(f"  MISSING  {arb.name}")
            continue

        if dry_run:
            data = json.loads(arb.read_text(encoding="utf-8"))
            added = sum(1 for k in updates if k not in data)
            updated = sum(1 for k, v in updates.items() if k in data and data[k] != v)
        else:
            added, updated = upsert_arb(arb, updates)

        skipped = len(updates) - added - updated
        total_added += added
        total_updated += updated
        total_skipped += skipped

        parts = []
        if added:
            parts.append(f"+{added} added")
        if updated:
            parts.append(f"~{updated} updated")
        if skipped:
            parts.append(f"={skipped} unchanged")
        label = "DRY-RUN" if dry_run else "      OK"
        print(f"  {label}  {arb.name}: {', '.join(parts) or 'no change'}")

    print(f"\n{'[dry run] ' if dry_run else ''}Done — {total_added} added, {total_updated} updated, {total_skipped} unchanged.")


if __name__ == "__main__":
    main()
