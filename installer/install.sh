#!/bin/zsh
set -euo pipefail
SCRIPT_DIR="${0:A:h}"
source "${SCRIPT_DIR}/identity.sh"
TARGET_HOME="${CCLONE_TEST_ROOT:-${HOME}}"
EXTENSION_ROOT="${TARGET_HOME}/Library/Application Support/Adobe/CEP/extensions"
DESTINATION="${EXTENSION_ROOT}/${CYAN_ID}"
LEGACY="${EXTENSION_ROOT}/${CYAN_LEGACY_ID}"
PAYLOAD_DIR="${SCRIPT_DIR}/payload/${CYAN_ID}"
if [[ "${1:-}" == --from-source ]]; then PAYLOAD_DIR="${SCRIPT_DIR:h}"; fi

[[ "$TARGET_HOME" == /* && "$TARGET_HOME" != / ]] || fail "Invalid home directory."
manifest_matches "$PAYLOAD_DIR" "$CYAN_ID" || fail "Invalid Cyan Copy payload."
mkdir -p "$EXTENSION_ROOT"
physical_dir "$EXTENSION_ROOT" || fail "Invalid CEP extensions directory."
legacy_present=false
if exists "$LEGACY"; then
  # An empty directory has no CEP registration. Leave it alone (including on
  # hosts where the directory itself is protected). Never ignore hidden files.
  entries=("$LEGACY"/*(DN))
  if ! physical_dir "$LEGACY" || [[ ! -r "$LEGACY" || ! -x "$LEGACY" || ${#entries} != 0 ]]; then
    legacy_present=true
  fi
fi
for id in "$CYAN_ID" "$CYAN_LEGACY_ID"; do
  if [[ "$id" == "$CYAN_LEGACY_ID" ]] && ! $legacy_present; then continue; fi
  if exists "$EXTENSION_ROOT/$id"; then
    managed "$EXTENSION_ROOT/$id" "$id" || fail "Unverified extension at $id; nothing was replaced."
  fi
done

stage="$(mktemp -d /private/tmp/cyan-copy-install.XXXXXX)"
cleanup() {
  if [[ -d "$stage" && ! -L "$stage" && "$stage" == /private/tmp/cyan-copy-install.?????? ]]; then rm -rf -- "$stage"; fi
}
trap cleanup EXIT
payload="$stage/$CYAN_ID"
mkdir "$payload"
for file in CSXS css icons js jsx index.html LICENSE README.md README.zh-CN.md; do
  ditto "$PAYLOAD_DIR/$file" "$payload/$file"
done
touch "$payload/$CYAN_MARKER"
manifest_matches "$payload" "$CYAN_ID" || fail "Staged bundle validation failed."

previous=false
if $legacy_present || exists "$DESTINATION"; then
  backupRoot="$TARGET_HOME/Library/Application Support/Cyan Copy/Backups"
  [[ "${backupRoot:A}" == "$backupRoot" ]] || fail "Backup path contains a symlink."
  mkdir -p "$backupRoot"
  physical_dir "$backupRoot" || fail "Invalid backup directory."
  backup="$(mktemp -d "$backupRoot/upgrade.XXXXXX")"
  if $legacy_present; then
    mv -- "$LEGACY" "$backup/$CYAN_LEGACY_ID" || fail "Could not move the old plugin; no new panel was installed."
  fi
  if exists "$DESTINATION"; then
    if ! mv -- "$DESTINATION" "$backup/$CYAN_ID"; then
      if exists "$backup/$CYAN_LEGACY_ID"; then mv -- "$backup/$CYAN_LEGACY_ID" "$LEGACY"; fi
      fail "Could not move the existing plugin; no new panel was installed."
    fi
    previous=true
  fi
fi
restore_previous() {
  if $previous && ! exists "$DESTINATION"; then mv -- "$backup/$CYAN_ID" "$DESTINATION"; fi
  if [[ -n "${backup:-}" ]] && exists "$backup/$CYAN_LEGACY_ID" && ! exists "$LEGACY"; then mv -- "$backup/$CYAN_LEGACY_ID" "$LEGACY"; fi
}
if ! mv -- "$payload" "$DESTINATION"; then
  restore_previous
  fail "New bundle was not installed; check the upgrade backup."
fi
if ! managed "$DESTINATION" "$CYAN_ID"; then
  mv -- "$DESTINATION" "$payload"
  restore_previous
  fail "Could not finish the upgrade. Previous installation retained."
fi
if [[ -n "${backup:-}" ]]; then print -r -- "Previous installation retained at: $backup"; fi

# An existing working CEP installation does not need a preferences change.
if [[ -z "${CCLONE_TEST_ROOT:-}" && -z "${backup:-}" ]]; then
  defaults write com.adobe.CSXS.12 PlayerDebugMode 1 || print -u2 -- "CEP debug mode could not be updated."
fi
print -- "Cyan Copy installed: $DESTINATION. Restart Premiere Pro and reopen Cyan Copy."
