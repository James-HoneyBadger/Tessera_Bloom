#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
swiftc TesseraBloom/Garden.swift Tests/GardenTests.swift -o "$temp/garden-tests"
"$temp/garden-tests"
