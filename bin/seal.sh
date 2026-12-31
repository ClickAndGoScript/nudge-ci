#!/usr/bin/env bash
# Encrypts $RUNNER_TEMP/report (log, pictures) so that only the holder of keys/log.crt's private
# key can read it, and names the failed steps for the status job.
# OUTCOMES: "step=outcome step=outcome ..."
set -euo pipefail
failed=""
for pair in $OUTCOMES; do
    if [ "${pair#*=}" = failure ]; then failed="${failed:+$failed, }${pair%%=*}"; fi
done
echo "failed=$failed" >>"$GITHUB_OUTPUT"
mkdir -p "$RUNNER_TEMP/report"
printf '\n===== outcomes =====\n%s\n' "$OUTCOMES" >>"$RUNNER_TEMP/report/build.log"
tar -czf "$RUNNER_TEMP/report.tar.gz" -C "$RUNNER_TEMP/report" . 2>/dev/null
openssl cms -encrypt -binary -aes-256-cbc -outform DER \
    -in "$RUNNER_TEMP/report.tar.gz" -out "$RUNNER_TEMP/log.cms" keys/log.crt
rm -f "$RUNNER_TEMP/report.tar.gz"
echo "log encrypted"
