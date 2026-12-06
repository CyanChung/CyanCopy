#!/bin/zsh
# Fixed payload: never sweep the working tree into a public installer.
set -eu
root="${0:A:h:h}"
dest="${1:?Expected an empty staging folder}"
for file in CSXS/manifest.xml css/styles.css js/CSInterface.js js/main.js js/collect-files.js js/collect-panel.js jsx/date-clone.jsx icons/icon-48.png icons/easter-stars.png index.html LICENSE README.md README.zh-CN.md; do
  [[ -f "$root/$file" && "${root}/$file" == "${${:-$root/$file}:A}" ]] || exit 1
  mkdir -p "$dest/${file:h}"
  install -m 644 "$root/$file" "$dest/$file"
done
touch "$dest/.cyan-copy-managed-plugin"
