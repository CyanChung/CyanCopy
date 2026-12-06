#!/bin/zsh
set -euo pipefail

# Creates the 24-second Cyan Copy product film.  The picture uses only the
# extension's exported button artwork.  Voice rendering happens only while the
# film is built; no credentials, voices, or models are copied into the release.

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
OUTPUT="${ROOT_DIR}/docs/Cyan-Copy-品牌短片-中英双语.mp4"
WORK_DIR="$(mktemp -d /private/tmp/cclone-product-film.XXXXXX)"
EDGE_TTS_PYTHON="${CYAN_COPY_EDGE_TTS_PYTHON:-}"
EDGE_TTS_ENV="${CYAN_COPY_EDGE_TTS_ENV:-}"
FFMPEG_BIN="$(command -v ffmpeg 2>/dev/null || true)"

cleanup() {
  [[ -d "${WORK_DIR}" && "${WORK_DIR}" == /private/tmp/cclone-product-film.* ]] && rm -rf -- "${WORK_DIR}"
}
trap cleanup EXIT

[[ -x "${FFMPEG_BIN}" ]] || { print -u2 "ffmpeg is required to encode the product film."; exit 1; }
[[ -n "${EDGE_TTS_PYTHON}" && -x "${EDGE_TTS_PYTHON}" ]] || { print -u2 "Set CYAN_COPY_EDGE_TTS_PYTHON to a Python runtime with edge-tts installed."; exit 1; }
[[ -n "${EDGE_TTS_ENV}" && -d "${EDGE_TTS_ENV}" ]] || { print -u2 "Set CYAN_COPY_EDGE_TTS_ENV to temporary edge-tts dependencies."; exit 1; }

CLANG_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
SWIFT_MODULE_CACHE_PATH="${WORK_DIR}/module-cache" \
swift "${SCRIPT_DIR}/generate-product-film.swift" "${ROOT_DIR}" "${FFMPEG_BIN}" "${WORK_DIR}/picture.mp4"

# The compact copy gives the master voice room to breathe.  The Chinese track
# is the master; the English track is an alternate language track.
MANDARIN=(
  "每一次交付前，都是另一种开始。"
  "日期往前，版本归位。"
  "入点和出点，回到它该有的时长。"
  "素材、剪辑、效果，不必动。"
  "Cyan Copy。下一版，仍是你的剪辑。"
)
ENGLISH=(
  "Before every delivery, there is another beginning."
  "Date forward. Version in place."
  "In and Out return to the duration they belong to."
  "Media. Edits. Effects. They do not move."
  "Cyan Copy. The next version is still your cut."
)

for index in {1..5}; do
  env PYTHONPATH="${EDGE_TTS_ENV}${PYTHONPATH:+:${PYTHONPATH}}" "${EDGE_TTS_PYTHON}" -m edge_tts \
    --voice zh-CN-YunxiNeural --rate=-4% --pitch=-6Hz --text "${MANDARIN[${index}]}" --write-media "${WORK_DIR}/zh-${index}.mp3"
  env PYTHONPATH="${EDGE_TTS_ENV}${PYTHONPATH:+:${PYTHONPATH}}" "${EDGE_TTS_PYTHON}" -m edge_tts \
    --voice en-US-GuyNeural --rate=-3% --pitch=-3Hz --text "${ENGLISH[${index}]}" --write-media "${WORK_DIR}/en-${index}.mp3"
done

# Original post-industrial score: warm low pad, breathing pulse, short impact
# hits, button clicks and reverse transition swells.  No third-party music is used.
"${FFMPEG_BIN}" -hide_banner -loglevel error -y \
  -f lavfi -i 'sine=frequency=110:sample_rate=48000:duration=24' \
  -f lavfi -i 'sine=frequency=164.81:sample_rate=48000:duration=24' \
  -f lavfi -i 'sine=frequency=220:sample_rate=48000:duration=24' \
  -f lavfi -i 'sine=frequency=329.63:sample_rate=48000:duration=24' \
  -f lavfi -i 'sine=frequency=64:sample_rate=48000:duration=24' \
  -f lavfi -i 'sine=frequency=1280:sample_rate=48000:duration=0.11' \
  -f lavfi -i 'anoisesrc=color=white:sample_rate=48000:duration=0.42' \
  -filter_complex "
    [0:a]volume=0.050,lowpass=f=620[a0];
    [1:a]volume=0.036,lowpass=f=860[a1];
    [2:a]volume=0.028,lowpass=f=1050[a2];
    [3:a]volume='if(lt(mod(t,0.60),0.065),0.044*exp(-mod(t,0.60)*23),0)':eval=frame,highpass=f=650,lowpass=f=2100[a3];
    [4:a]volume='if(lt(mod(t,1.2),0.16),0.31*exp(-mod(t,1.2)*22),0)':eval=frame,lowpass=f=155[a4];
    [5:a]volume=0.15,afade=t=out:st=0.04:d=0.07,asplit=3[clickA][clickB][clickC];
    [clickA]adelay=6820:all=1[c1];[clickB]adelay=10850:all=1[c2];[clickC]adelay=19400:all=1[c3];
    [6:a]highpass=f=850,lowpass=f=6100,volume=0.070,afade=t=in:st=0:d=0.08,afade=t=out:st=0.20:d=0.22,asplit=3[swA][swB][swC];
    [swA]adelay=6150:all=1[s1];[swB]adelay=10400:all=1[s2];[swC]adelay=18800:all=1[s3];
    [a0][a1][a2][a3][a4][c1][c2][c3][s1][s2][s3]amix=inputs=11:normalize=0,afade=t=in:st=0:d=1.2,afade=t=out:st=22:d=2,alimiter=limit=0.78[music]" \
  -map '[music]' -c:a aac -b:a 192k "${WORK_DIR}/score.m4a"

"${FFMPEG_BIN}" -hide_banner -loglevel error -y \
  -i "${WORK_DIR}/picture.mp4" -i "${WORK_DIR}/score.m4a" \
  -i "${WORK_DIR}/zh-1.mp3" -i "${WORK_DIR}/zh-2.mp3" -i "${WORK_DIR}/zh-3.mp3" -i "${WORK_DIR}/zh-4.mp3" -i "${WORK_DIR}/zh-5.mp3" \
  -i "${WORK_DIR}/en-1.mp3" -i "${WORK_DIR}/en-2.mp3" -i "${WORK_DIR}/en-3.mp3" -i "${WORK_DIR}/en-4.mp3" -i "${WORK_DIR}/en-5.mp3" \
  -filter_complex "
    [1:a]volume=0.72,asplit=2[musicZh][musicEn];
    [2:a]adelay=600:all=1[zh1];[3:a]adelay=5050:all=1[zh2];[4:a]adelay=10550:all=1[zh3];[5:a]adelay=14800:all=1[zh4];[6:a]adelay=19100:all=1[zh5];
    [7:a]adelay=600:all=1[en1];[8:a]adelay=5050:all=1[en2];[9:a]adelay=10550:all=1[en3];[10:a]adelay=14800:all=1[en4];[11:a]adelay=19100:all=1[en5];
    [musicZh][zh1][zh2][zh3][zh4][zh5]amix=inputs=6:normalize=0:duration=first,alimiter=limit=0.93[audioZh];
    [musicEn][en1][en2][en3][en4][en5]amix=inputs=6:normalize=0:duration=first,alimiter=limit=0.93[audioEn]" \
  -map 0:v -map '[audioZh]' -map '[audioEn]' \
  -c:v copy -c:a aac -b:a 192k -shortest \
  -metadata title='Cyan Copy Product Film' -metadata artist='Cyan Copy' \
  -metadata:s:a:0 title='Mandarin voice-over' -metadata:s:a:0 handler_name='Mandarin voice-over' -metadata:s:a:0 language=zho \
  -metadata:s:a:1 title='English voice-over' -metadata:s:a:1 handler_name='English voice-over' -metadata:s:a:1 language=eng \
  -movflags +faststart "${OUTPUT}"

print -- "Created commercial Cyan Copy product film: ${OUTPUT}"
