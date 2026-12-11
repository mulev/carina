#!/usr/bin/env bash
#
# Prints the build number for this checkout: the number of commits reachable
# from HEAD.
#
# Derived, never stored. Git maintains this count as a side effect of
# committing, so no file has to be written during a build or a push. That is
# the point: the old pre-push hook bumped a number in pubspec.yaml and amended
# the top commit, but git resolves the refs to push before hooks run, so the
# amended commit was never the one that went out and every push left the branch
# diverged.
#
#   scripts/build_number.sh            → count; warns on stderr if the tree is dirty
#   scripts/build_number.sh --strict   → refuses a dirty tree (exit 1)
#   ALLOW_DIRTY=1 … --strict           → warns instead of refusing
#
# Strict is for builds that may be uploaded. The number identifies a commit, so
# two uploads built from one commit with different uncommitted edits would
# claim to be the same build.
set -euo pipefail

strict=0
[ "${1:-}" = "--strict" ] && strict=1

if [ -n "$(git status --porcelain)" ]; then
  if [ "$strict" = "1" ] && [ "${ALLOW_DIRTY:-0}" != "1" ]; then
    echo "build_number: refusing — the tree has uncommitted changes." >&2
    echo "  This number identifies a commit, so an uncommitted build reuses the last commit's number." >&2
    echo "  Commit the changes, or re-run with ALLOW_DIRTY=1 if this build will never be uploaded." >&2
    exit 1
  fi
  echo "build_number: tree is dirty — this number does not uniquely identify these bits." >&2
fi

git rev-list --count HEAD
