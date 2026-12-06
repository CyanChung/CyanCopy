#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${ROOT_DIR}/CSXS/manifest.xml" | head -n 1)"
RELEASE_PARENT="${CYAN_COPY_RELEASE_DIR:-${ROOT_DIR}/dist/handoff}"
OUTPUT_DIR="${RELEASE_PARENT}/Cyan-Copy-${VERSION}-GitHub"
OUTPUT_ARCHIVE="${RELEASE_PARENT}/Cyan-Copy-${VERSION}-GitHub.zip"
STAGE_DIR="$(mktemp -d /private/tmp/cclone-github-release.XXXXXX)"
STAGED_REPO="${STAGE_DIR}/Cyan-Copy"

cleanup() {
  if [[ -d "${STAGE_DIR}" && "${STAGE_DIR}" == /private/tmp/cclone-github-release.* ]]; then rm -rf -- "${STAGE_DIR}"; fi
}
trap cleanup EXIT

[[ ! -e "${OUTPUT_DIR}" ]] || { print -u2 -- "Release directory already exists: ${OUTPUT_DIR}"; exit 1; }
[[ ! -e "${OUTPUT_ARCHIVE}" ]] || { print -u2 -- "Release archive already exists: ${OUTPUT_ARCHIVE}"; exit 1; }

"${SCRIPT_DIR}/package.sh"
"${SCRIPT_DIR}/build-dmg.sh"
repo="$STAGED_REPO/Repository"
assets="$STAGED_REPO/Release-assets"
mkdir -p "$RELEASE_PARENT" "$repo" "$assets"
while IFS= read -r item || [[ -n "$item" ]]; do
  src="$ROOT_DIR/$item"
  [[ "$item" != /* && "$item" != *..* && -f "$src" && "${src:A}" == "$src" ]] || exit 1
  mkdir -p "$repo/${item:h}"
  mode=644; [[ ! -x "$src" ]] || mode=755
  install -m "$mode" "$src" "$repo/$item"
done < "$SCRIPT_DIR/public-files.txt"
for file in "Cyan-Copy-CEP-$VERSION.zip" "Cyan-Copy-$VERSION-macOS.dmg"; do install -m 644 "$ROOT_DIR/dist/$file" "$assets/$file"; done
(cd "$assets" && shasum -a 256 "Cyan-Copy-CEP-$VERSION.zip" "Cyan-Copy-$VERSION-macOS.dmg" > SHA256SUMS.txt)
mv -- "$STAGED_REPO" "$OUTPUT_DIR"
ditto -c -k --norsrc --noextattr --noacl --keepParent "$OUTPUT_DIR" "$OUTPUT_ARCHIVE"
print -- "GitHub release folder: ${OUTPUT_DIR}"
print -- "GitHub release archive: ${OUTPUT_ARCHIVE}"
