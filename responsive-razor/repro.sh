#!/bin/sh
# A 4 s graphic (one blue rectangle, Scale keyframed 10 % -> 100 % over frames 0-99 at 25 fps) with
# Responsive Design - Time intro 1 s / outro 1 s, rendered uncut and with a razor cut at 2.0 s.
# Prints the frames it wrote. Needs filmcraft-cli and jq on PATH.
# Usage: sh repro.sh
set -e
CLI="${FILMCRAFT_CLI:-filmcraft-cli}"
OUT="${TMPDIR:-/tmp}/responsive-razor-repro"; mkdir -p "$OUT"
TPF=10160640000   # ticks per frame at 25 fps
for cut in uncut razor; do
  P="$OUT/$cut.fcproj"
  CLIP=$(printf '%s\n' \
    '{"id":"file.newSequence","params":{"name":"repro","width":1920,"height":1080,"fps":25}}' \
    '{"id":"graphics.newRectangle","params":{"position":[960,540],"size":[800,200],"seconds":4,"time":0,"track":0}}' \
    | "$CLI" --compact --save-as "$P" run - | tail -n 1 | jq -r '.. | .clip? // empty' | head -n 1)
  {
    echo "{\"id\":\"graphics.set\",\"params\":{\"clip\":$CLIP,\"layer\":0,\"props\":{\"fill_color\":\"#0000ff\"}}}"
    for kf in "0 10" "99 100"; do
      set -- $kf; T=$(($1 * TPF))
      echo "{\"id\":\"effects.addKeyframe\",\"params\":{\"clip\":$CLIP,\"effect\":3,\"param\":\"scale\",\"time\":$T}}"
      echo "{\"id\":\"effects.setKeyframe\",\"params\":{\"clip\":$CLIP,\"effect\":3,\"param\":\"scale\",\"mediaTime\":$T,\"value\":$2}}"
    done
    echo "{\"id\":\"graphics.setResponsiveTime\",\"params\":{\"clip\":$CLIP,\"introFrames\":25,\"outroFrames\":25}}"
    [ "$cut" = razor ] && echo "{\"id\":\"timeline.razor\",\"params\":{\"time\":$((50 * TPF)),\"track\":\"V1\"}}"
    true
  } | "$CLI" --compact --project "$P" --save run - >/dev/null
  for f in 24 25 49 50; do
    "$CLI" --project "$P" render --seconds "$(echo "scale=2; $f/25" | bc)" --out "$OUT/${cut}_f$f.png" >/dev/null 2>&1
    echo "$OUT/${cut}_f$f.png"
  done
done
