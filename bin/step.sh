#!/usr/bin/env bash
# Runs one step of the private repository's scripts/ci/macos-checks.sh. All of its output goes to
# the log file; the public log gets "passed" or "failed" and nothing else.
#   step.sh <name>
set -u
name="$1"
report="$RUNNER_TEMP/report"
log="$report/build.log"
mkdir -p "$report"
printf '\n===== %s =====\n' "$name" >>"$log"
cd "$RUNNER_TEMP/src" || exit 1
if env -u GITHUB_OUTPUT -u GITHUB_ENV -u GITHUB_PATH -u GITHUB_STATE -u GITHUB_STEP_SUMMARY \
    CARGO_TERM_COLOR=never CARGO_INCREMENTAL=0 CARGO_PROFILE_DEV_DEBUG=0 \
    CARGO_TARGET_DIR="$RUNNER_TEMP/target" \
    bash scripts/ci/macos-checks.sh "$name" "$RUNNER_TEMP" </dev/null >>"$log" 2>&1; then
    echo "$name: passed"
else
    echo "$name: failed"
    exit 1
fi
