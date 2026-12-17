#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

packages_file="$work/packages.jsonl"
: > "$packages_file"

count=$(jq '.plugins | length' catalog.json)
for ((i=0; i<count; i++)); do
  id=$(jq -r ".plugins[$i].id" catalog.json)
  repo=$(jq -r ".plugins[$i].repo" catalog.json)
  tag=$(jq -r ".plugins[$i].tag" catalog.json)
  ver="${tag#v}"
  archive="${id}_${ver}.pvmapp"
  dir="$work/$id"
  mkdir -p "$dir"

  echo "==> Fetching $repo @ $tag ($archive)"
  gh release download "$tag" -R "$repo" -p "$archive" -p "manifest.json" -D "$dir"

  echo "==> Verifying OIDC build provenance attestations for $repo"
  gh attestation verify "$dir/$archive" --repo "$repo"
  gh attestation verify "$dir/manifest.json" --repo "$repo"

  sha=$(sha256sum "$dir/$archive" | awk '{print $1}')
  size=$(stat -c '%s' "$dir/$archive")
  url="https://github.com/${repo}/releases/download/${tag}/${archive}"

  python3 - "$dir/manifest.json" "$id" "$ver" "$url" "$sha" "$size" >> "$packages_file" <<'PY'
import json, sys
man_path, expect_id, expect_ver, url, sha, size = sys.argv[1:]
m = json.load(open(man_path))
assert m["schema"] == 1, f"bad schema {m.get('schema')}"
assert m["id"] == expect_id, f"id mismatch {m.get('id')} != {expect_id}"
assert m["version"] == expect_ver, f"version mismatch {m.get('version')} != {expect_ver}"
assert m["source"] in ("official", "community")
assert m["homepage"].startswith("https://")
m["url"] = url
m["sha256"] = sha
m["size"] = int(size)
print(json.dumps(m, separators=(",", ":")))
PY
done

new_packages=$(jq -s 'sort_by(.id)' "$packages_file")

if [ -f index.json ] && [ -f index.json.sig ]; then
  old_packages=$(jq -S '.packages' index.json)
  cmp_new=$(printf '%s\n' "$new_packages" | jq -S '.')
  if [ "$old_packages" = "$cmp_new" ]; then
    echo "index.json packages unchanged; skipping regeneration"
    exit 0
  fi
fi

now=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
jq -n --arg now "$now" --argjson pkgs "$new_packages" '{
  schema: 1,
  generated_at: $now,
  packages: $pkgs
}' > index.json
echo "wrote index.json with $(jq '.packages | length' index.json) packages"
