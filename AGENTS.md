# Agent Instructions

This project uses **bd** (beads) for issue tracking. Run `bd onboard` to get started.

## Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work atomically
bd close <id>         # Complete work
bd dolt push          # Push beads data to remote
```

## Non-Interactive Shell Commands

**ALWAYS use non-interactive flags** with file operations to avoid hanging on confirmation prompts.

Shell commands like `cp`, `mv`, and `rm` may be aliased to include `-i` (interactive) mode on some systems, causing the agent to hang indefinitely waiting for y/n input.

**Use these forms instead:**
```bash
# Force overwrite without prompting
cp -f source dest           # NOT: cp source dest
mv -f source dest           # NOT: mv source dest
rm -f file                  # NOT: rm file

# For recursive operations
rm -rf directory            # NOT: rm -r directory
cp -rf source dest          # NOT: cp -r source dest
```

**Other commands that may prompt:**
- `scp` - use `-o BatchMode=yes` for non-interactive
- `ssh` - use `-o BatchMode=yes` to fail instead of prompting
- `apt-get` - use `-y` flag
- `brew` - use `HOMEBREW_NO_AUTO_UPDATE=1` env var

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:ca08a54f -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

### Triage Markers

An open bead is not automatically workable. The title prefix names the skill that owns it next; the status enforces that — both custom statuses are in the `wip` category, so a marked bead never appears in `bd ready`.

| Bead in `bd list` | Status | Invoke | On completion the skill hands it off with |
|---|---|---|---|
| `◇ [?] <title>` | `investigating` | `/investigate` — cause unknown, never debug it ad hoc | `bd update <id> --status needs-plan --title "[!] <title>"` |
| `◇ [!] <title>` | `needs-plan` | `/plan` — cause proven, no plan yet | `bd update <id> --status open --title "<title>"` |
| `○ <title>` | `open` | `/execute` — ready to build | `bd update <id> --claim`, then `bd close <id> --reason "…"` |

Filing a new bead: pick the marker from what you know, not from the issue type.

- Symptom observed, cause not proven → `[?] ` + `investigating`.
- Cause proven, no plan yet → `[!] ` + `needs-plan`.
- Work already shaped — a `/plan` phase, a specified feature, a mechanical refactor → no prefix, `open`.
- The test: could someone open this bead and start writing code from it alone? Yes → `open`. No → it carries a marker.

```bash
bd create "[?] Sync drops edits made while offline" -t bug -p 2 --deps discovered-from:<current-id> --json
bd update <id> --status investigating
bd list -s investigating,needs-plan   # the triage queue
bd list --title "[?]" -s open         # drift check: prefix without its status
```

Beads that `/plan` produces are shaped by definition: no prefix, status `open`, chained with `bd dep add`. When the plan is written, flip the `[!]` parent to `open` in the same pass — never leave a bead marked once its phases exist.

Prefix and status always move together — set both in the same `bd update`. A bead carrying one without the other is broken; fix it the moment you see it.

## Session Completion

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   bd dolt push
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds
<!-- END BEADS INTEGRATION -->

