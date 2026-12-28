#!/bin/sh
# Moves the app to the Bitwarden Lite version that the image registry marks as latest: updates the
# Dockerfile, raises the app version and adds a changelog entry. Prints the new Bitwarden version,
# or nothing when the app is up to date.
set -eu

APP="$(dirname "$0")/../bitwarden_lite"
REPO=bitwarden/lite

token="$(curl -fsSL --retry 3 "https://ghcr.io/token?scope=repository:$REPO:pull" | jq -r .token)"

registry() {
  curl -fsSL --retry 3 -H "Authorization: Bearer $token" \
    -H "Accept: application/vnd.oci.image.index.v1+json" \
    -H "Accept: application/vnd.docker.distribution.manifest.list.v2+json" "$@"
}

digest() {
  registry -I "https://ghcr.io/v2/$REPO/manifests/$1" | tr -d '\r' |
    awk 'tolower($1) == "docker-content-digest:" { print $2 }'
}

# Find the version tag that points at the same image as "latest".
latest_digest="$(digest latest)"
[ -n "$latest_digest" ] || { echo "Error: could not read the latest image." >&2; exit 1; }
tags="$(registry "https://ghcr.io/v2/$REPO/tags/list?n=10000" | jq -r '.tags[]')"
latest=
for tag in $(echo "$tags" | grep -E '^[0-9]{4}\.[0-9]+\.[0-9]+$' | sort -Vr | head -n 10); do
  if [ "$(digest "$tag")" = "$latest_digest" ]; then
    latest="$tag"
    break
  fi
done
[ -n "$latest" ] || { echo "Error: no version tag matches the latest image." >&2; exit 1; }

current="$(sed -n "s|^FROM ghcr.io/$REPO:||p" "$APP/Dockerfile")"
[ -n "$current" ] || { echo "Error: no Bitwarden version in the Dockerfile." >&2; exit 1; }
echo "Current: $current. Latest: $latest." >&2
if [ "$(printf '%s\n' "$current" "$latest" | sort -V | tail -n 1)" = "$current" ]; then
  exit 0
fi

old="$(sed -n 's/^version: "\(.*\)"$/\1/p' "$APP/config.yaml")"
new="$(echo "$old" | awk -F. 'NF == 3 { print $1 "." $2 "." $3 + 1 }')"
[ -n "$new" ] || { echo "Error: cannot raise app version '$old'." >&2; exit 1; }

# replace <file> <sed expression>
replace() {
  sed "$2" "$1" > "$1.tmp"
  mv "$1.tmp" "$1"
}
replace "$APP/Dockerfile" "s|^FROM ghcr.io/$REPO:.*|FROM ghcr.io/$REPO:$latest|"
replace "$APP/config.yaml" "s/^version: .*/version: \"$new\"/"
{
  printf '# Changelog\n\n## %s\n\n- Update Bitwarden Lite to %s.\n' "$new" "$latest"
  tail -n +2 "$APP/CHANGELOG.md"
} > "$APP/CHANGELOG.md.tmp"
mv "$APP/CHANGELOG.md.tmp" "$APP/CHANGELOG.md"

echo "$latest"
