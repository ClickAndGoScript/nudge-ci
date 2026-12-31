#!/usr/bin/env bash
# Stand-in for the private checks, to try the pipeline. It builds a small project of its own
# (one registry dependency, one "own" crate), prints a marker that must appear only in the
# encrypted log, tries to issue a workflow command, and fails one step on purpose.
set -eu
echo "PRIVATE-OUTPUT-MARKER step $1"
echo "::error::PRIVATE-OUTPUT-MARKER workflow command"
echo "PRIVATE-OUTPUT-MARKER on stderr" >&2
case "$1" in
    prepare)
        mkdir -p own-crate-marker/src
        printf '[toolchain]\nchannel = "1.100.1"\nprofile = "minimal"\n' >rust-toolchain.toml
        printf '[workspace]\nmembers = ["own-crate-marker"]\nresolver = "2"\n' >Cargo.toml
        printf '[package]\nname = "own-crate-marker"\nversion = "0.1.0"\nedition = "2021"\n[dependencies]\nitoa = "=1.0.15"\n' \
            >own-crate-marker/Cargo.toml
        echo 'fn main() { println!("{}", itoa::Buffer::new().format(7)); }' >own-crate-marker/src/main.rs
        cargo generate-lockfile
        ;;
    test) cargo build -v --locked ;;
    system) exit 1 ;;
esac
