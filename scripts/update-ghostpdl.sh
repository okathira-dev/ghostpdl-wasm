#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# The source repository has tags, but Artifex publishes releases separately.
version="${1:-}"
if [[ -z "$version" ]]; then
  version=$(gh api repos/ArtifexSoftware/ghostpdl-downloads/releases/latest \
    --jq '.assets[].name' | sed -nE 's/^ghostpdl-([0-9]+\.[0-9]+\.[0-9]+)\.tar\.gz$/\1/p')
fi
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Expected a stable GhostPDL release version." >&2
  exit 1
fi

current=$(<ghostpdl.version)
if [[ "$current" == "$version" ]]; then
  echo "Already using GhostPDL $version."
  exit 0
fi
if [[ "$(printf '%s\n' "$current" "$version" | sort -V | tail -1)" != "$version" ]]; then
  echo "Refusing to downgrade GhostPDL from $current to $version." >&2
  exit 1
fi

git submodule update --init --depth 1 ghostpdl
git -C ghostpdl fetch --no-tags --depth 1 origin "refs/tags/ghostpdl-$version"
git -C ghostpdl checkout --detach FETCH_HEAD
printf '%s\n' "$version" > ghostpdl.version
git add ghostpdl ghostpdl.version
