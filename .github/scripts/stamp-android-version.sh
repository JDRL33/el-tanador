#!/usr/bin/env bash
# Stamps the Android version name/code from a release tag and the workflow run
# number. Runs in CI only; it never commits the modified files back.
#
# Usage: stamp-android-version.sh <version-name> <version-code>
# Example: stamp-android-version.sh 0.2.0 42

set -euo pipefail

version_name="${1:?usage: stamp-android-version.sh <version-name> <version-code>}"
version_code="${2:?usage: stamp-android-version.sh <version-name> <version-code>}"

if [[ ! "$version_name" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z]+)*$ ]]; then
  echo "::error::El tag debe producir una versión semver, por ejemplo v0.1.0 (recibido: '${version_name}')."
  exit 1
fi
if [[ ! "$version_code" =~ ^[0-9]+$ ]]; then
  echo "::error::El versionCode debe ser numérico (recibido: '${version_code}')."
  exit 1
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/../.." && pwd)"
cd "$repo_root"

sed -i -E "s|^version/code=.*|version/code=${version_code}|" export_presets.cfg
sed -i -E "s|^version/name=.*|version/name=\"${version_name}\"|" export_presets.cfg
sed -i -E "s|^config/version=.*|config/version=\"${version_name}\"|" project.godot

grep -E "^version/(code|name)=" export_presets.cfg
grep -E "^config/version=" project.godot
