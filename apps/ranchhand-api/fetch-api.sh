#!/usr/bin/env bash
# Download the ranchhand API release named in api-version into the directory
# given as the first argument, as api.zip, and check it against api.sha256.
set -euo pipefail

dest=${1:?usage: fetch-api.sh DIR}
here=$(cd "$(dirname "$0")" && pwd)
version=$(<"$here/api-version")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 3 -o "$work/ranchhand-api.zip" \
  "https://github.com/ranchhand-dev/api/releases/download/$version/ranchhand-api.zip"
(cd "$work" && sha256sum --check --strict "$here/api.sha256")

mkdir -p "$dest"
mv "$work/ranchhand-api.zip" "$dest/api.zip"
