# Shared by the DMG and source installers. Only these two identities are ours.
readonly CYAN_ID=com.cyan.copy CYAN_LEGACY_ID=com.cclone.dateclone
readonly CYAN_MARKER=.cyan-copy-managed-plugin CYAN_LEGACY_MARKER=.creator-dateclone-managed-plugin
fail() { print -u2 -- "$1"; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
physical_dir() { [[ -d "$1" && ! -L "$1" && "${1:A}" == "$1" ]]; }
manifest_matches() {
  local base="$1" id="$2" doc="$1/CSXS/manifest.xml"
  [[ -d "$base" && ! -L "$base" && ! -L "$base/CSXS" && -f "$doc" && ! -L "$doc" ]] || return 1
  local expr="boolean(/ExtensionManifest[@ExtensionBundleId='$id'][count(ExtensionList/Extension)=1][ExtensionList/Extension/@Id='$id.panel'][count(DispatchInfoList/Extension)=1][DispatchInfoList/Extension/@Id='$id.panel'])"
  [[ "$(xmllint --nonet --xpath "$expr" "$doc" 2>/dev/null)" == true ]]
}
managed() {
  local dir="$1" id="$2" marker
  case "$id" in
    "$CYAN_ID") marker="$CYAN_MARKER" ;;
    "$CYAN_LEGACY_ID") marker="$CYAN_LEGACY_MARKER" ;;
    *) return 1 ;;
  esac
  [[ "$dir" == "$EXTENSION_ROOT/$id" && -f "$dir/$marker" && ! -L "$dir/$marker" ]] && manifest_matches "$dir" "$id"
}
