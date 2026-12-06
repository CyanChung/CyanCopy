#!/bin/zsh
set -euo pipefail

# Renders GitHub-facing visual guides from the exact button artwork used by Cyan Copy.
# The soundtrack is generated locally. Voice models are used only during rendering
# and are never included in the source tree or the published release.

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
OUT_DIR="${ROOT_DIR}/docs/images"
WORK_DIR="$(mktemp -d /private/tmp/cclone-guide.XXXXXX)"
VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${ROOT_DIR}/CSXS/manifest.xml" | head -n 1)"

cleanup() {
  [[ -d "${WORK_DIR}" && "${WORK_DIR}" == /private/tmp/cclone-guide.* ]] && rm -rf -- "${WORK_DIR}"
}
trap cleanup EXIT

[[ -x "$(command -v swift)" ]] || { print -u2 "Swift is required to render the guide images."; exit 1; }
[[ -x "$(command -v ffmpeg)" ]] || { print -u2 "ffmpeg is required to encode the guide video."; exit 1; }
PIPER_PYTHON="${CYAN_COPY_PIPER_PYTHON:-}"
PIPER_ENV="${CYAN_COPY_PIPER_ENV:-}"
PIPER_VOICE_DIR="${CYAN_COPY_PIPER_VOICE_DIR:-}"
[[ -n "${PIPER_PYTHON}" && -x "${PIPER_PYTHON}" ]] || { print -u2 "Set CYAN_COPY_PIPER_PYTHON to a Python runtime with piper-tts installed."; exit 1; }
[[ -n "${PIPER_ENV}" && -d "${PIPER_ENV}" ]] || { print -u2 "Set CYAN_COPY_PIPER_ENV to piper-tts dependencies."; exit 1; }
[[ -n "${PIPER_VOICE_DIR}" && -d "${PIPER_VOICE_DIR}" ]] || { print -u2 "Set CYAN_COPY_PIPER_VOICE_DIR to temporary Piper voice models."; exit 1; }
[[ -f "${PIPER_VOICE_DIR}/zh_CN-huayan-medium.onnx" ]] || { print -u2 "Mandarin Piper model is missing."; exit 1; }
[[ -f "${PIPER_VOICE_DIR}/en_US-amy-medium.onnx" ]] || { print -u2 "English Piper model is missing."; exit 1; }
mkdir -p "${OUT_DIR}"

CLANG_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
SWIFT_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
swift "${SCRIPT_DIR}/generate-github-guides.swift" "${ROOT_DIR}" "${OUT_DIR}" "${VERSION}"

# The video starts from an icon-free version of the guide artwork.  It then
# composites the original C bodies and animates only the moon/star/sun marks.
VIDEO_BG_DIR="${WORK_DIR}/video-backgrounds"
mkdir -p "${VIDEO_BG_DIR}"
CLANG_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
SWIFT_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
swift "${SCRIPT_DIR}/generate-github-guides.swift" "${ROOT_DIR}" "${VIDEO_BG_DIR}" "${VERSION}" --without-icons

# One short bilingual narration per five-second guide section.
MANDARIN_VOICE_LINES=(
  "这款工具面向日常序列版本管理。"
  "安装后，在窗口的扩展旧版中打开面板。"
  "选中序列，点击月亮按钮，按入点和出点更新时长标注。"
  "选中素材箱，点击星星按钮，复制直属序列并递进日期与版本号。"
  "媒体、剪辑、效果和原序列，始终保持不变。"
)
ENGLISH_VOICE_LINES=(
  "Cyan Copy streamlines daily versioning in Premiere Pro."
  "After installation, open Cyan Copy from Window, Extensions Legacy."
  "Select a sequence. Moon C updates its duration label from In and Out."
  "Select a bin. Star C clones direct sequences and advances date and version."
  "Media, edits, effects, and originals remain unchanged."
)

for index in {1..5}; do
  printf '%s\n' "${MANDARIN_VOICE_LINES[${index}]}" | \
    env PYTHONPATH="${PIPER_ENV}${PYTHONPATH:+:${PYTHONPATH}}" "${PIPER_PYTHON}" -m piper \
      -m "${PIPER_VOICE_DIR}/zh_CN-huayan-medium.onnx" \
      -c "${PIPER_VOICE_DIR}/zh_CN-huayan-medium.onnx.json" \
      --length-scale 1.02 \
      -f "${WORK_DIR}/voice-zh-${index}.wav" >/dev/null
  printf '%s\n' "${ENGLISH_VOICE_LINES[${index}]}" | \
    env PYTHONPATH="${PIPER_ENV}${PYTHONPATH:+:${PYTHONPATH}}" "${PIPER_PYTHON}" -m piper \
      -m "${PIPER_VOICE_DIR}/en_US-amy-medium.onnx" \
      -c "${PIPER_VOICE_DIR}/en_US-amy-medium.onnx.json" \
      --length-scale 0.98 \
      -f "${WORK_DIR}/voice-en-${index}.wav" >/dev/null
  [[ -s "${WORK_DIR}/voice-zh-${index}.wav" && -s "${WORK_DIR}/voice-en-${index}.wav" ]] || { print -u2 "Voice-over rendering produced an empty file."; exit 1; }
done

# A small original ambient cue assembled from local sine-wave layers.
ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i 'sine=frequency=220:sample_rate=48000:duration=25' \
  -f lavfi -i 'sine=frequency=277.18:sample_rate=48000:duration=25' \
  -f lavfi -i 'sine=frequency=329.63:sample_rate=48000:duration=25' \
  -filter_complex '[0:a]volume=0.030[a0];[1:a]volume=0.020[a1];[2:a]volume=0.014[a2];[a0][a1][a2]amix=inputs=3:normalize=0,afade=t=in:st=0:d=1.2,afade=t=out:st=23:d=2[audio]' \
  -map '[audio]' -c:a aac -b:a 160k "${WORK_DIR}/original-ambient.m4a"

# Isolate each right-hand mark from the exact PNG artwork.  The chroma masks
# preserve the source mark while removing the surrounding C, so the video can
# reproduce the panel's symbol-only bounce rather than scaling the full icon.
ffmpeg -hide_banner -loglevel error -y \
  -i "${ROOT_DIR}/artwork/export/CClone-C-Moon-4096.png" \
  -vf "crop=1280:1408:2816:384,format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='if(gt(r(X,Y)-g(X,Y)\\,25)*gt(g(X,Y)-b(X,Y)\\,70)\\,alpha(X,Y)\\,0)',scale=512:-2:flags=lanczos" \
  -frames:v 1 -pix_fmt rgba "${WORK_DIR}/icon-moon.png"
ffmpeg -hide_banner -loglevel error -y \
  -i "${ROOT_DIR}/artwork/export/CClone-C-Star-4096.png" \
  -vf "crop=1280:1408:2560:384,format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='if(lt(abs(g(X,Y)-b(X,Y))\\,45)*gt(g(X,Y)-r(X,Y)\\,45)\\,alpha(X,Y)\\,0)',scale=512:-2:flags=lanczos" \
  -frames:v 1 -pix_fmt rgba "${WORK_DIR}/icon-star.png"
ffmpeg -hide_banner -loglevel error -y \
  -i "${ROOT_DIR}/artwork/export/CClone-C-Sun-4096.png" \
  -vf "crop=1408:1408:2560:384,format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='if(gt(r(X,Y)-g(X,Y)\\,25)*gt(g(X,Y)-b(X,Y)\\,70)\\,alpha(X,Y)\\,0)',scale=512:-2:flags=lanczos" \
  -frames:v 1 -pix_fmt rgba "${WORK_DIR}/icon-sun.png"
ffmpeg -hide_banner -loglevel error -y \
  -i "${ROOT_DIR}/artwork/export/CClone-C-Moon-4096.png" \
  -vf "format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='if(gt(r(X,Y)-g(X,Y)\\,25)*gt(g(X,Y)-b(X,Y)\\,70)\\,0\\,alpha(X,Y))',scale=512:512:flags=lanczos" \
  -frames:v 1 -pix_fmt rgba "${WORK_DIR}/icon-cbody.png"

# The timing and scale envelopes reproduce the live CSS feedback: a fast
# overshoot, a small settling bounce, then rest.  Moon/star/sun use their
# respective signed rotation directions from the panel.
VIDEO_FILTER="
[0:v]fps=30,format=yuv420p[v0];[1:v]fps=30,format=yuv420p[v1];[2:v]fps=30,format=yuv420p[v2];[3:v]fps=30,format=yuv420p[v3];[4:v]fps=30,format=yuv420p[v4];
[v0][v1][v2][v3][v4]concat=n=5:v=1:a=0[base];
[16:v]format=rgba,scale='52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'57.75*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='-0.244*exp(-pow((t-0.30)/0.15,2))+0.105*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS-STARTPTS[moon0];
[17:v]format=rgba,scale='52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.314*exp(-pow((t-0.30)/0.15,2))-0.122*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS-STARTPTS[star0];
[18:v]format=rgba,scale='57.75*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':'57.75*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.175*exp(-pow((t-0.30)/0.15,2))-0.070*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS-STARTPTS[sun0];
[19:v]format=rgba,scale='51.25*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'56.375*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='-0.244*exp(-pow((t-0.30)/0.15,2))+0.105*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+5/TB[moon1];
[20:v]format=rgba,scale='51.25*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'51.25*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.314*exp(-pow((t-0.30)/0.15,2))-0.122*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+5/TB[star1];
[21:v]format=rgba,scale='56.375*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':'56.375*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.175*exp(-pow((t-0.30)/0.15,2))-0.070*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+5/TB[sun1];
[22:v]format=rgba,scale='52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'57.75*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='-0.244*exp(-pow((t-0.30)/0.15,2))+0.105*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+10/TB[moon2];
[23:v]format=rgba,scale='52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'52.5*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.314*exp(-pow((t-0.30)/0.15,2))-0.122*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+15/TB[star3];
[24:v]format=rgba,scale='48.75*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'53.625*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='-0.244*exp(-pow((t-0.30)/0.15,2))+0.105*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+20/TB[moon4];
[25:v]format=rgba,scale='48.75*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':'48.75*(1+0.58*exp(-pow((t-0.30)/0.15,2))+0.26*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.314*exp(-pow((t-0.30)/0.15,2))-0.122*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+20/TB[star4];
[26:v]format=rgba,scale='53.625*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':'53.625*(1+0.62*exp(-pow((t-0.30)/0.15,2))+0.34*exp(-pow((t-0.60)/0.16,2)))':eval=frame,rotate='0.175*exp(-pow((t-0.30)/0.15,2))-0.070*exp(-pow((t-0.60)/0.16,2))':ow=rotw(iw):oh=roth(ih):c=none,setpts=PTS+20/TB[sun4];
[27:v]format=rgba,scale=168:168,setpts=PTS-STARTPTS[body0];[28:v]format=rgba,scale=168:168,setpts=PTS-STARTPTS[body1];[29:v]format=rgba,scale=168:168,setpts=PTS-STARTPTS[body2];
[30:v]format=rgba,scale=164:164,setpts=PTS+5/TB[body3];[31:v]format=rgba,scale=164:164,setpts=PTS+5/TB[body4];[32:v]format=rgba,scale=164:164,setpts=PTS+5/TB[body5];
[33:v]format=rgba,scale=168:168,setpts=PTS+10/TB[body6];[34:v]format=rgba,scale=168:168,setpts=PTS+15/TB[body7];
[35:v]format=rgba,scale=156:156,setpts=PTS+20/TB[body8];[36:v]format=rgba,scale=156:156,setpts=PTS+20/TB[body9];[37:v]format=rgba,scale=156:156,setpts=PTS+20/TB[body10];
[base][body0]overlay=252:467:eof_action=pass:repeatlast=0[v01];
[v01][moon0]overlay='367.5-(w-52.5)/2':'482.75-(h-57.75)/2':eof_action=pass:repeatlast=0[v02];
[v02][body1]overlay=876:467:eof_action=pass:repeatlast=0[v03];
[v03][star0]overlay='981-(w-52.5)/2':'485.375-(h-52.5)/2':eof_action=pass:repeatlast=0[v04];
[v04][body2]overlay=1500:467:eof_action=pass:repeatlast=0[v05];
[v05][sun0]overlay='1605-(w-57.75)/2':'482.75-(h-57.75)/2':eof_action=pass:repeatlast=0[v06];
[v06][body3]overlay=186:486:eof_action=pass:repeatlast=0[v07];
[v07][moon1]overlay='298.75-(w-51.25)/2':'501.375-(h-56.375)/2':eof_action=pass:repeatlast=0[v08];
[v08][body4]overlay=362:486:eof_action=pass:repeatlast=0[v09];
[v09][star1]overlay='464.5-(w-51.25)/2':'503.9375-(h-51.25)/2':eof_action=pass:repeatlast=0[v10];
[v10][body5]overlay=538:486:eof_action=pass:repeatlast=0[v11];
[v11][sun1]overlay='640.5-(w-56.375)/2':'501.375-(h-56.375)/2':eof_action=pass:repeatlast=0[v12];
[v12][body6]overlay=240:482:eof_action=pass:repeatlast=0[v13];
[v13][moon2]overlay='355.5-(w-52.5)/2':'497.75-(h-57.75)/2':eof_action=pass:repeatlast=0[v14];
[v14][body7]overlay=240:482:eof_action=pass:repeatlast=0[v15];
[v15][star3]overlay='345-(w-52.5)/2':'500.375-(h-52.5)/2':eof_action=pass:repeatlast=0[v16];
[v16][body8]overlay=244:510:eof_action=pass:repeatlast=0[v17];
[v17][moon4]overlay='351.25-(w-48.75)/2':'524.625-(h-53.625)/2':eof_action=pass:repeatlast=0[v18];
[v18][body9]overlay=488:510:eof_action=pass:repeatlast=0[v19];
[v19][star4]overlay='585.5-(w-48.75)/2':'527.0625-(h-48.75)/2':eof_action=pass:repeatlast=0[v20];
[v20][body10]overlay=732:510:eof_action=pass:repeatlast=0[v21];
[v21][sun4]overlay='829.5-(w-53.625)/2':'524.625-(h-53.625)/2':eof_action=pass:repeatlast=0,format=yuv420p[video];
[5:a]volume=0.20,asplit=2[music-zh][music-en];[6:a]adelay=650:all=1[zh0];[7:a]adelay=5650:all=1[zh1];[8:a]adelay=10650:all=1[zh2];[9:a]adelay=15650:all=1[zh3];[10:a]adelay=20650:all=1[zh4];[11:a]adelay=650:all=1[en0];[12:a]adelay=5650:all=1[en1];[13:a]adelay=10650:all=1[en2];[14:a]adelay=15650:all=1[en3];[15:a]adelay=20650:all=1[en4];
[music-zh][zh0][zh1][zh2][zh3][zh4]amix=inputs=6:normalize=0:duration=first,alimiter=limit=0.92[audio-zh];[music-en][en0][en1][en2][en3][en4]amix=inputs=6:normalize=0:duration=first,alimiter=limit=0.92[audio-en]"

ffmpeg -hide_banner -loglevel error -y \
  -loop 1 -framerate 30 -t 5 -i "${VIDEO_BG_DIR}/01-overview.png" \
  -loop 1 -framerate 30 -t 5 -i "${VIDEO_BG_DIR}/02-open-panel.png" \
  -loop 1 -framerate 30 -t 5 -i "${VIDEO_BG_DIR}/03-moon-duration.png" \
  -loop 1 -framerate 30 -t 5 -i "${VIDEO_BG_DIR}/04-star-clone.png" \
  -loop 1 -framerate 30 -t 5 -i "${VIDEO_BG_DIR}/05-safety.png" \
  -i "${WORK_DIR}/original-ambient.m4a" \
  -i "${WORK_DIR}/voice-zh-1.wav" \
  -i "${WORK_DIR}/voice-zh-2.wav" \
  -i "${WORK_DIR}/voice-zh-3.wav" \
  -i "${WORK_DIR}/voice-zh-4.wav" \
  -i "${WORK_DIR}/voice-zh-5.wav" \
  -i "${WORK_DIR}/voice-en-1.wav" \
  -i "${WORK_DIR}/voice-en-2.wav" \
  -i "${WORK_DIR}/voice-en-3.wav" \
  -i "${WORK_DIR}/voice-en-4.wav" \
  -i "${WORK_DIR}/voice-en-5.wav" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-moon.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-star.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-sun.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-moon.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-star.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-sun.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-moon.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-star.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-moon.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-star.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-sun.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -loop 1 -framerate 30 -t 5 -i "${WORK_DIR}/icon-cbody.png" \
  -filter_complex "${VIDEO_FILTER}" \
  -map '[video]' -map '[audio-zh]' -map '[audio-en]' -c:v libx264 -preset medium -crf 19 -pix_fmt yuv420p -c:a aac -b:a 160k -metadata title='Cyan Copy Bilingual Tutorial' -metadata artist='Cyan Copy' -metadata:s:a:0 title='Mandarin voice-over' -metadata:s:a:0 handler_name='Mandarin voice-over' -metadata:s:a:0 language=zho -metadata:s:a:1 title='English voice-over' -metadata:s:a:1 handler_name='English voice-over' -metadata:s:a:1 language=eng -movflags +faststart -shortest \
  "${ROOT_DIR}/docs/Cyan-Copy-视频教程-中英双语.mp4"

print -- "Created bilingual GitHub guide images in ${OUT_DIR}"
print -- "Created bilingual tutorial video with original music plus Mandarin and English voice-over tracks: ${ROOT_DIR}/docs/Cyan-Copy-视频教程-中英双语.mp4"
