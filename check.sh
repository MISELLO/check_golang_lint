#!/bin/bash

# This script shows style suggestions on your go code.
# It checks that every tool is installed (and tells you how to install it
# if not), and returns a non-zero exit code if any check reports a problem,
# while still running all of them.

set -u  # fail on undefined variables (we do NOT use set -e: we want to
        # run every check and accumulate failures instead of stopping
        # at the first one)

# ---------------------------------------------------------------------------
# 1) Tool availability check
#    Each entry is "command|install hint". If a command is missing we print
#    how to install it and abort before running any check.
# ---------------------------------------------------------------------------
TOOLS=(
  "gocyclo|go install github.com/fzipp/gocyclo/cmd/gocyclo@latest"
  "goimports|go install golang.org/x/tools/cmd/goimports@latest"
  "misspell|go install github.com/client9/misspell/cmd/misspell@latest"
  "shadow|go install golang.org/x/tools/go/analysis/passes/shadow/cmd/shadow@latest"
  "staticcheck|go install honnef.co/go/tools/cmd/staticcheck@latest"
  "govulncheck|go install golang.org/x/vuln/cmd/govulncheck@latest"
)

missing=0
for entry in "${TOOLS[@]}"; do
  cmd="${entry%%|*}"
  hint="${entry#*|}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "MISSING: '$cmd' is not installed."
    echo "         Install it with: $hint"
    missing=1
  fi
done

if [ "$missing" -eq 1 ]; then
  echo
  echo "Install the missing tools and run the script again."
  exit 1
fi

# ---------------------------------------------------------------------------
# 2) Run every check, accumulating failures so the script still runs all of
#    them but exits non-zero if any tool reports a problem.
# ---------------------------------------------------------------------------
fail=0

run() {
  local label="$1"
  shift
  echo "*** $label ***"
  if ! "$@"; then
    echo "  [failed] $label"
    fail=1
  fi
}

date "+*** %d-%m-%Y %H:%M:%S ***"

run "gocyclo -over 15" gocyclo -over 15 .
run "goimports -d" goimports -d .
run "misspell" find . -name "*.go" -exec misspell {} +
run "shadow" shadow .
run "staticcheck" staticcheck ./... # Former golint
run "go fix --diff" go fix --diff .

# govulncheck: hide the "no vulnerabilities" message, but show anything else
# (a real finding or a suggestion) and still flag a non-zero exit as a failure.
echo "*** govulncheck ***"
govuln_out=$(govulncheck ./... 2>&1)
govuln_rc=$?

if [ "$govuln_out" = "No vulnerabilities found." ]; then
  :
elif [[ "$govuln_out" == *"in packages you import"* ]]; then
  echo "Found vulnerabilities in packages you import, please run 'govulncheck -show verbose ./...' for more details."
else
  echo "$govuln_out"
fi

if [ "$govuln_rc" -ne 0 ]; then
  echo "  [failed] govulncheck"
  fail=1
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "All checks passed with no errors."
else
  echo "Some checks reported problems (see the output above)."
fi
exit "$fail"
