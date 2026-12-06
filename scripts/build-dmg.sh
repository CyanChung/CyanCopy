#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
INSTALLER_DIR="${ROOT_DIR}/installer"
DIST_DIR="${ROOT_DIR}/dist"
VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${ROOT_DIR}/CSXS/manifest.xml" | head -n 1)"
BUILD_ROOT="$(mktemp -d /private/tmp/cclone-dmg.XXXXXX)"
VOLUME_DIR="${BUILD_ROOT}/Cyan Copy ${VERSION}"
INSTALL_APP="${VOLUME_DIR}/Install Cyan Copy.app"
UNINSTALL_APP="${VOLUME_DIR}/Uninstall Cyan Copy.app"
OUTPUT_DMG="${DIST_DIR}/Cyan-Copy-${VERSION}-macOS.dmg"

cleanup() {
  if [[ -n "${BUILD_ROOT:-}" && -d "${BUILD_ROOT}" && "${BUILD_ROOT}" == /private/tmp/cclone-dmg.* ]]; then
    rm -rf -- "${BUILD_ROOT}"
  fi
}
trap cleanup EXIT

"${SCRIPT_DIR}/verify.sh"
mkdir -p "${VOLUME_DIR}" "${DIST_DIR}"
osacompile -o "${INSTALL_APP}" "${INSTALLER_DIR}/Install.applescript"
osacompile -o "${UNINSTALL_APP}" "${INSTALLER_DIR}/Uninstall.applescript"

mkdir -p "${INSTALL_APP}/Contents/Resources/payload/com.cyan.copy"
zsh "${SCRIPT_DIR}/stage-runtime.sh" "${INSTALL_APP}/Contents/Resources/payload/com.cyan.copy"

install -m 755 "${INSTALLER_DIR}/install.sh" "${INSTALL_APP}/Contents/Resources/install.sh"
install -m 755 "${INSTALLER_DIR}/uninstall.sh" "${UNINSTALL_APP}/Contents/Resources/uninstall.sh"

for app in "${INSTALL_APP}" "${UNINSTALL_APP}"; do
  install -m 644 "${INSTALLER_DIR}/identity.sh" "${app}/Contents/Resources/identity.sh"
done

/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.cyan.copy.installer" "${INSTALL_APP}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.cyan.copy.installer" "${INSTALL_APP}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string ${VERSION}" "${INSTALL_APP}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "${INSTALL_APP}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.cyan.copy.uninstaller" "${UNINSTALL_APP}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.cyan.copy.uninstaller" "${UNINSTALL_APP}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string ${VERSION}" "${UNINSTALL_APP}/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "${UNINSTALL_APP}/Contents/Info.plist"

codesign --force --deep --sign - "${INSTALL_APP}"
codesign --force --deep --sign - "${UNINSTALL_APP}"
if ! hdiutil create -volname "Cyan Copy ${VERSION}" -srcfolder "${VOLUME_DIR}" -ov -format UDZO "${OUTPUT_DMG}"; then
  rm -f -- "${OUTPUT_DMG}" "${OUTPUT_DMG}.iso"
  hdiutil makehybrid -hfs -iso -joliet -hfs-volume-name "Cyan Copy ${VERSION}" -o "${OUTPUT_DMG}" "${VOLUME_DIR}"
  [[ -f "${OUTPUT_DMG}.iso" ]] || { print -u2 -- "Hybrid image was not created."; exit 1; }
  mv -- "${OUTPUT_DMG}.iso" "${OUTPUT_DMG}"
fi
print -- "Created: ${OUTPUT_DMG}"
