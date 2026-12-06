#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${ROOT_DIR}/CSXS/manifest.xml" | head -n 1)"
DMG_PATH="${ROOT_DIR}/dist/Cyan-Copy-${VERSION}-macOS.dmg"
TEST_ROOT="$(mktemp -d /private/tmp/cclone-dmg-test.XXXXXX)"
EXTRACT_DIR="${TEST_ROOT}/extracted"
FAKE_HOME="${TEST_ROOT}/home"
OTHER_EXTENSION="${FAKE_HOME}/Library/Application Support/Adobe/CEP/extensions/com.example.keepme"

cleanup() {
  if [[ -d "${TEST_ROOT}" && "${TEST_ROOT}" == /private/tmp/cclone-dmg-test.* ]]; then rm -rf -- "${TEST_ROOT}"; fi
}
trap cleanup EXIT

[[ -f "${DMG_PATH}" ]] || { print -u2 -- "Missing DMG: ${DMG_PATH}"; exit 1; }
mkdir -p "${EXTRACT_DIR}" "${OTHER_EXTENSION}"
print -- "keep" > "${OTHER_EXTENSION}/KEEP.txt"
bsdtar -xf "${DMG_PATH}" -C "${EXTRACT_DIR}"

INSTALL_SCRIPT="${EXTRACT_DIR}/Install Cyan Copy.app/Contents/Resources/install.sh"
UNINSTALL_SCRIPT="${EXTRACT_DIR}/Uninstall Cyan Copy.app/Contents/Resources/uninstall.sh"
[[ -x "${INSTALL_SCRIPT}" && -x "${UNINSTALL_SCRIPT}" ]]

# Simulate an actual 1.59 managed installation, including its old marker.
ROOT="${OTHER_EXTENSION:h}"
LEGACY="$ROOT/com.cclone.dateclone"
mkdir -p "$LEGACY/CSXS"
sed -e 's/com\.cyan\.copy/com.cclone.dateclone/g' -e 's/1\.60\.0/1.59.0/g' \
  "${INSTALL_SCRIPT:h}/payload/com.cyan.copy/CSXS/manifest.xml" > "$LEGACY/CSXS/manifest.xml"
print -- "recoverable" > "$LEGACY/OLD-FILE.txt"
if CCLONE_TEST_ROOT="$FAKE_HOME" "$INSTALL_SCRIPT" >/dev/null 2>&1; then
  print -u2 -- "Installer accepted an unmarked legacy installation."; exit 1
fi
[[ -f "$LEGACY/OLD-FILE.txt" && ! -e "$ROOT/com.cyan.copy" ]]
touch "$LEGACY/.creator-dateclone-managed-plugin"
CCLONE_TEST_ROOT="${FAKE_HOME}" "${INSTALL_SCRIPT}"
[[ ! -e "$LEGACY" ]]
backups=("$FAKE_HOME"/Library/Application\ Support/Cyan\ Copy/Backups/upgrade.*/com.cclone.dateclone/OLD-FILE.txt(N))
[[ ${#backups[@]} == 1 && "$(cat "$backups[1]")" == recoverable ]]
TARGET="${FAKE_HOME}/Library/Application Support/Adobe/CEP/extensions/com.cyan.copy"
[[ -f "${TARGET}/.cyan-copy-managed-plugin" ]]
grep -Fq 'ExtensionBundleId="com.cyan.copy"' "${TARGET}/CSXS/manifest.xml"
[[ -f "${OTHER_EXTENSION}/KEEP.txt" ]]

CCLONE_TEST_ROOT="${FAKE_HOME}" "${UNINSTALL_SCRIPT}"
[[ ! -e "${TARGET}" ]]
[[ -f "${OTHER_EXTENSION}/KEEP.txt" ]]
find "${FAKE_HOME}/.Trash" -maxdepth 2 -name '.cyan-copy-managed-plugin' -print -quit | grep -q .

CCLONE_TEST_ROOT="${FAKE_HOME}" "${INSTALL_SCRIPT}"
rm -f -- "${TARGET}/.cyan-copy-managed-plugin"
if CCLONE_TEST_ROOT="${FAKE_HOME}" "${UNINSTALL_SCRIPT}" >/dev/null 2>&1; then
  print -u2 -- "Uninstaller accepted an unmarked target."
  exit 1
fi
[[ -d "${TARGET}" && -f "${OTHER_EXTENSION}/KEEP.txt" ]]

print -- "DMG install/uninstall isolation tests passed."
