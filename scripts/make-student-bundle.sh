#!/usr/bin/env bash
# Build dist/student-bundle.zip from an allowlist. instructor/ is never copied.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/dist/student-bundle"

rm -rf "$out" "$out.zip"
mkdir -p "$out/terraform" "$out/scripts" "$out/handouts/data"

cp "$root/README.md" "$root/.gitignore" "$out/"
cp "$root"/terraform/*.tf "$root/terraform/terraform.tfvars.example" "$out/terraform/"
if [ -f "$root/terraform/.terraform.lock.hcl" ]; then
  cp "$root/terraform/.terraform.lock.hcl" "$out/terraform/"
fi
cp "$root"/scripts/*.sh "$root"/scripts/*.yml "$root"/scripts/*.service \
  "$root/scripts/wordlist.txt" "$out/scripts/"
cp "$root"/handouts/*.md "$out/handouts/"
cp -R "$root/handouts/data/." "$out/handouts/data/"

# Refuse to ship anything that should stay private.
leaks="$(find "$out" \( -path '*instructor*' -o -name '*.tfstate*' -o -name '*.tfvars' \
  -o -name '*.pem' -o -name 'answer-key*' -o -name 'generate-capture*' \))"
if [ -n "$leaks" ]; then
  echo "Refusing to build, private files in bundle:" >&2
  echo "$leaks" >&2
  exit 1
fi

if [ ! -f "$out/handouts/data/capture.pcapng" ]; then
  echo "WARNING: handouts/data/capture.pcapng is missing. Challenge 4 cannot be set yet." >&2
fi

(cd "$root/dist" && zip -qr student-bundle.zip student-bundle)
echo "Built $out.zip"
