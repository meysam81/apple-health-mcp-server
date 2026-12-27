#!/usr/bin/env bash
#
# Smoke-test one release archive on the machine it was built for: the binary in
# it reports the Cargo.toml version and imports a one-record export.
#
# Usage: scripts/smoke.sh <archive.tar.gz>

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <archive.tar.gz>" >&2
  exit 2
fi

archive="$1"
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="$(grep -m1 '^version = ' "${repo_root}/Cargo.toml" | cut -d'"' -f2)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

tar -xzf "$archive" -C "$tmp"
bin="${tmp}/apple-health-mcp"

reported="$("$bin" --version)"
if [ "$reported" != "apple-health-mcp ${version}" ]; then
  echo "error: binary reports '${reported}', Cargo.toml says ${version}" >&2
  exit 1
fi

mkdir "${tmp}/export"
cat > "${tmp}/export/export.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<HealthData locale="en_US">
 <Record type="HKQuantityTypeIdentifierStepCount" sourceName="iPhone" unit="count" value="1500" startDate="2024-01-01 09:00:00 +0000" endDate="2024-01-01 09:30:00 +0000"/>
</HealthData>
XML

"$bin" import --export-dir "${tmp}/export" --db "${tmp}/health.duckdb"
test -s "${tmp}/health.duckdb"

echo "ok: ${archive} (${reported})"
