#!/usr/bin/env bash
# Copies official Blender builds from download.blender.org to releases of this repository.
# Usage: REPO=owner/name ./mirror.sh VERSION...
# A VERSION is a series such as 5.3, for its newest patch release, or a full version such as 5.3.1.
# A version that already has a release is skipped, so each build is downloaded only once.
set -euo pipefail

server=https://download.blender.org
suffixes=(linux-x64.tar.xz windows-x64.zip)

fetch() {
  curl -fsSL --retry 5 --retry-all-errors --connect-timeout 30 --speed-limit 10000 --speed-time 60 "$@"
}

existing=$(gh release list -R "$REPO" --limit 1000 --json tagName --jq '.[].tagName')

for wanted in "$@"; do
  if ! [[ "$wanted" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    echo "'$wanted' is not a Blender version such as 5.3 or 5.3.1" >&2
    exit 1
  fi
  series=$(cut -d. -f1,2 <<<"$wanted")
  folder="$server/release/Blender$series"
  if [ "$wanted" = "$series" ]; then
    # The checksum file is looked for because it lists the builds of the release
    version=$(fetch "$folder/" | grep -oE "blender-${series/./\\.}\.[0-9]+\.sha256" |
      sed 's/^blender-//; s/\.sha256$//' | sort -Vu | tail -n 1)
  else
    version=$wanted
  fi
  if grep -qFx "$version" <<<"$existing"; then
    echo "Blender $version is already here"
    continue
  fi

  echo "Copying Blender $version"
  work=$(mktemp -d)
  sums="blender-$version.sha256"
  fetch -o "$work/$sums" "$folder/$sums"
  files=("$work/$sums")
  for suffix in "${suffixes[@]}"; do
    name="blender-$version-$suffix"
    grep -E "^[0-9a-f]{64}  ${name//./\\.}\$" "$work/$sums" >>"$work/wanted"
    fetch -o "$work/$name" "$folder/$name"
    files+=("$work/$name")
  done
  (cd "$work" && sha256sum --check --strict wanted)

  source="$server/source/blender-$version.tar.xz"
  fetch --head -o /dev/null "$source"
  cat >"$work/notes" <<NOTES
Unmodified copies of the official Blender $version builds from $folder/

Blender is free software under the [GNU General Public License](https://www.blender.org/about/license/). The source code of this version is at $source
NOTES
  # gh keeps the release a draft until every file is uploaded
  gh release create "$version" -R "$REPO" --title "Blender $version" --notes-file "$work/notes" \
    --latest=false "${files[@]}"
  rm -rf "$work"
done
