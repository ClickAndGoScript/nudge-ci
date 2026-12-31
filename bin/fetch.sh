#!/usr/bin/env bash
# Puts the commit's source in $RUNNER_TEMP/src without keeping the token anywhere on disk.
# Prints nothing that comes from the private repository.
set -euo pipefail
log="$RUNNER_TEMP/report/build.log"
src="$RUNNER_TEMP/src"
mkdir -p "$RUNNER_TEMP/report" "$src"

if [ "$SELFTEST" = true ]; then
    mkdir -p "$src/scripts/ci"
    cp bin/selftest-checks.sh "$src/scripts/ci/macos-checks.sh"
    prefix=selftest-deps-
else
    [ -n "$SOURCE_TOKEN" ] || { echo "SOURCE_READ_TOKEN is not set"; exit 1; }
    auth="$(printf 'x-access-token:%s' "$SOURCE_TOKEN" | base64 | tr -d '\n')"
    echo "::add-mask::$auth"
    cd "$src"
    git init -q >>"$log" 2>&1
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/.extraheader \
        GIT_CONFIG_VALUE_0="Authorization: Basic $auth" \
        git fetch -q --depth 1 --no-tags "https://github.com/$OWNER/$SOURCE_REPO" "$SHA" >>"$log" 2>&1 ||
        { echo "could not fetch the commit (is the token valid, is the commit pushed?)"; exit 1; }
    git checkout -q --detach FETCH_HEAD >>"$log" 2>&1 || { echo "could not check out the commit"; exit 1; }
    cd - >/dev/null
    prefix=deps-
fi

if [ -f "$src/scripts/ci/macos-checks.sh" ]; then
    lock="$( (cat "$src/Cargo.lock" "$src/rust-toolchain.toml" 2>/dev/null || true) | shasum -a 256 | cut -c1-24)"
    {
        echo "missing=false"
        echo "cache-prefix=${prefix}macos-"
        echo "cache-key=${prefix}macos-$lock"
    } >>"$GITHUB_OUTPUT"
    echo "source ready"
else
    echo "missing=true" >>"$GITHUB_OUTPUT"
    echo "no checks in this commit"
fi
