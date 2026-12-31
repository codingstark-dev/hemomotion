#!/bin/sh
# Time both engines on the same two scenes: whole process, start to finished MP4, in turns.
# Needs blood, node, Google Chrome, hyperfine, ffmpeg. Usage: bench/run.sh [rounds]
set -eu
cd "$(dirname "$0")/.."
rounds=${1:-5}
js=out/motion-js
mkdir -p out
if [ ! -d $js ]; then
    git clone -q https://github.com/aj47/motion-js $js
    git -C $js checkout -q b635657ccd8d8929d99d46b0366a2d6985024955
    (cd $js && npm install --silent)
fi
bench/build.sh
uptime
for s in scene scene3d; do
    rm -f out/$s-*.txt
    i=0
    while [ $i -lt "$rounds" ]; do
        (cd $js && hyperfine -N -w 1 -r 3 --export-json ../a.json "node kit/render.js examples $s.js render out/$s.mp4" >/dev/null 2>../err.txt) || { cat out/err.txt; echo "motion-js failed; run it by hand in $js to see why"; exit 1; }
        hyperfine -N -w 3 -r 20 --export-json out/b.json "bin/$s render out/$s.mp4" >/dev/null 2>out/err.txt
        python3 -c "import json;print(*json.load(open('out/a.json'))['results'][0]['times'],sep='\n')" >>out/$s-js.txt
        python3 -c "import json;print(*json.load(open('out/b.json'))['results'][0]['times'],sep='\n')" >>out/$s-hemo.txt
        i=$((i + 1))
    done
    python3 - $s $js <<'P'
import os, statistics as st, sys
s, js = sys.argv[1:]
a, b = ([float(x) * 1000 for x in open(f'out/{s}-{k}.txt')] for k in ('js', 'hemo'))
print(f"{s}: motion-js median {st.median(a):.0f} ms (best {min(a):.0f}, {len(a)} runs, {os.path.getsize(f'{js}/out/{s}.mp4')} bytes)")
print(f"{s}: hemomotion median {st.median(b):.1f} ms (best {min(b):.1f}, {len(b)} runs, {os.path.getsize(f'out/{s}.mp4')} bytes)")
print(f"{s}: median/median {st.median(a) / st.median(b):.0f}x, best/best {min(a) / min(b):.0f}x")
P
done
