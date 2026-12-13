#!/usr/bin/env bash
# Download the ranchhand-dev/web release named in web-version into the directory
# given as the first argument, check it against web.sha256, and extract it.
#
# The checksum is pinned here, so a replaced release asset is rejected. Files are
# extracted with -m so each gets the current time as its mtime, and a later
# `aws s3 sync` never skips one because it looks older than the copy in S3.
set -euo pipefail

dest=${1:?usage: fetch-web.sh DIR}
here=$(cd "$(dirname "$0")" && pwd)
version=$(<"$here/web-version")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 3 -o "$work/ranchhand-web.tar.gz" \
  "https://github.com/ranchhand-dev/web/releases/download/$version/ranchhand-web.tar.gz"
(cd "$work" && sha256sum --check --strict "$here/web.sha256")

mkdir -p "$dest"
tar -xzmf "$work/ranchhand-web.tar.gz" -C "$dest"
