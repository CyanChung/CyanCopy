#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"

xmllint --noout "${ROOT_DIR}/CSXS/manifest.xml"

NODE_BIN="$(command -v node 2>/dev/null || true)"

if [[ -n "${NODE_BIN}" ]]; then
  "${NODE_BIN}" --check "${ROOT_DIR}/js/main.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/rules.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/clone-scope.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/theme.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/duration.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/interactions.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/collect.test.js"
  "${NODE_BIN}" "${ROOT_DIR}/tests/collect-panel.test.js"
  "${NODE_BIN}" --check "${ROOT_DIR}/js/collect-panel.js"
fi

zsh -n "${ROOT_DIR}/installer/identity.sh"
zsh -n "${ROOT_DIR}/installer/install.sh"
zsh -n "${ROOT_DIR}/installer/uninstall.sh"
zsh -n "${ROOT_DIR}/scripts/build-dmg.sh"
zsh -n "${ROOT_DIR}/scripts/test-dmg.sh"
zsh -n "${ROOT_DIR}/scripts/build-github-release.sh"
zsh -n "${ROOT_DIR}/scripts/generate-github-guides.sh"
zsh -n "${ROOT_DIR}/scripts/generate-product-film.sh"

for required in index.html css/styles.css js/CSInterface.js js/main.js jsx/date-clone.jsx icons/icon-48.png icons/easter-stars.png installer/install.sh installer/uninstall.sh installer/Install.applescript installer/Uninstall.applescript; do
  [[ -f "${ROOT_DIR}/${required}" ]] || { print -u2 "Missing: ${required}"; exit 1; }
done

grep -Fq 'ExtensionBundleId="com.cyan.copy"' "${ROOT_DIR}/CSXS/manifest.xml"
grep -Fq 'Extension Id="com.cyan.copy.panel"' "${ROOT_DIR}/CSXS/manifest.xml"
grep -q 'Host Name="PPRO" Version="\[25.0,99.9\]"' "${ROOT_DIR}/CSXS/manifest.xml"
grep -q 'id="sun-play"' "${ROOT_DIR}/index.html"
! grep -Eq 'showOpenDialog|readFile|writeFile|importNativeXml|mediaInventory|importXmlPlan|importMissingMedia|CCloneXml' "${ROOT_DIR}/js/main.js" "${ROOT_DIR}/jsx/date-clone.jsx" "${ROOT_DIR}/index.html"
! find "${ROOT_DIR}" -iname '*uxp*' -print -quit | grep -q .
! grep -Eq 'easter-ming|easter-shuowen' "${ROOT_DIR}/index.html" "${ROOT_DIR}/css/styles.css" "${ROOT_DIR}/js/main.js"
print "Cyan Copy verification passed."
