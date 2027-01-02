#!/bin/bash
# tools/coverage.sh [--min N]: the test suite with bin/flarmony tracing itself (bash 4.1+: run it on Linux or with a
# newer bash, not the Mac's 3.2), then line coverage per file (tools/coverage.py). The traces go to a temporary
# folder; test/.coverage-missed lists the statements no test ran. Exit 1 when the total is under --min.
set -u
# the suite runs bin/flarmony by its own first line, /bin/bash: that one has to be able to trace (3.0.148: on a Mac a newer
# bash in front of it gave a report of almost nothing, and a pass)
/bin/bash -c '[ "${BASH_VERSINFO[0]}" -gt 4 ] || { [ "${BASH_VERSINFO[0]}" = 4 ] && [ "${BASH_VERSINFO[1]}" -ge 1 ]; }' ||
  { echo "coverage.sh: /bin/bash here is too old to trace (4.1 or newer): run it on Linux" >&2; exit 2; }
R="$(cd "$(dirname "$0")/.." && pwd)"
d="$(mktemp -d "${TMPDIR:-/tmp}/flarmony-cov.XXXXXX")"
# from the repo, by a relative path: a test treats a process whose command names "claude" as Claude Code
cd "$R" && FLARMONY_COVERAGE_DIR="$d" bash test/run_tests.sh > "$d/tests.log" 2>&1; rc=$?
ls "$d"/trace.* > /dev/null 2>&1 || { echo "coverage.sh: no traces were written" >&2; rm -rf "$d"; exit 2; }
tail -n 1 "$d/tests.log"; grep -A3 '^FAIL' "$d/tests.log" | head -n 40
python3 "$R/tools/coverage.py" "$d" --list "$R/test/.coverage-missed" "$@"; c=$?
rm -rf "$d"
[ "$rc" = 0 ] || exit "$rc"
exit "$c"
