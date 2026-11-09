#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc scripts/window-fixture.swift -o build/AltTabWindowFixture
ALTTAB_RUN_NATIVE_TESTS=1 swift test --filter NativeIntegrationTests
