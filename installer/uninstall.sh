#!/bin/zsh
set -euo pipefail

source "${0:A:h}/identity.sh"
TARGET_HOME="${CCLONE_TEST_ROOT:-${HOME}}"
EXTENSION_ROOT="${TARGET_HOME}/Library/Application Support/Adobe/CEP/extensions"
DESTINATION="${EXTENSION_ROOT}/${CYAN_ID}"

[[ "${TARGET_HOME}" == /* && "${TARGET_HOME}" != "/" ]] || fail "用户目录无效，已停止卸载。"

if ! exists "$DESTINATION"; then
  print -- "Cyan Copy is not installed; nothing was changed."
  exit 0
fi

physical_dir "$EXTENSION_ROOT" || fail "Invalid CEP directory; nothing changed."
managed "$DESTINATION" "$CYAN_ID" || fail "Not a verified Cyan Copy installation; nothing changed."

VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${DESTINATION}/CSXS/manifest.xml" | head -n 1)"
TRASH_ROOT="${TARGET_HOME}/.Trash"
mkdir -p "${TRASH_ROOT}"
[[ -d "${TRASH_ROOT}" && ! -L "${TRASH_ROOT}" ]] || fail "废纸篓目录无效，未执行。"
TRASH_DESTINATION="${TRASH_ROOT}/Cyan Copy ${VERSION} — Uninstalled $(date +%Y%m%d-%H%M%S)-${$}"
! exists "$TRASH_DESTINATION" || fail "废纸篓目标重名，未执行。"

mv -- "${DESTINATION}" "${TRASH_DESTINATION}"
[[ ! -e "${DESTINATION}" ]] || fail "卸载后校验失败。"
print -- "Cyan Copy ${VERSION} was safely moved to Trash. No other Adobe extensions or CEP settings were changed."
