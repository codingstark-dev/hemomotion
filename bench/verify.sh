#!/bin/sh
# Decode both example videos with ffmpeg and compare frames with the renderer's own stills.
# A mismatch between our reconstruction and a real decoder would grow over a GOP and fail this.
set -eu
cd "$(dirname "$0")/.."
frames=0,29,59,60,119,149
for s in scene scene3d; do
    bin/$s render out/$s.mp4
    ffmpeg -v error -xerror -i out/$s.mp4 -f null -
    bin/$s stills out/stills-$s $frames
    for f in $(echo $frames | tr , ' '); do
        db=$(ffmpeg -v info -i out/$s.mp4 -i out/stills-$s/frame-$(printf %05d $f).png -filter_complex \
            "[0]select=eq(n\,$f)[a];[1]scale=out_color_matrix=bt709:out_range=tv:flags=area,format=yuv420p[b];[a][b]psnr" \
            -frames:v 1 -f null - 2>&1 | sed -n 's/.* y:\([0-9.inf]*\) .*/\1/p')
        echo "$s frame $f: luma PSNR $db dB"
        python3 -c "import sys; sys.exit(float('$db') < 50)"
    done
done
