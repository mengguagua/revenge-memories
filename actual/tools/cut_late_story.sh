#!/bin/bash
# The AI sheets are preserved outside Godot's resource tree (source/.gdignore).
# Erode only the sheet separators, then take a centered 70:31 aperture per shot.
set -euo pipefail
cd "$(dirname "$0")/.."
source_dir=source/late-story
target=assets/late-story
mkdir -p "$target"
python3 -c 'import json
for sheet, names in json.load(open("source/late-story/panels.json")).items():
 for n,name in enumerate(names):
  if name: print(sheet,n,name)' | while read -r sheet n name; do
    if [[ "${1:-}" != "" && "$sheet" != "$1" ]]; then continue; fi
    [[ $(magick identify -format '%wx%h' "$source_dir/$sheet.png") == '1536x1024' ]]
    x=$((768 * (n % 2) + 9))
    y=$((1024 * (n / 2) / 3 + 5))
    magick "$source_dir/$sheet.png" -crop "750x332+$x+$y" +repage \
        -sample 280x124 -strip -define png:compression-level=9 "PNG24:$target/$name.png"
    oxipng -o 2 --strip safe -q "$target/$name.png"
done
# The portrait sheet has a different native grid. Align eyes and shoulders independently.
if [[ -z "${1:-}" || "$1" == "portraits" ]]; then
    [[ $(magick identify -format '%wx%h' "$source_dir/portraits.png") == '1254x1254' ]]
    mkdir -p "$target/faces"
    while read -r name x y grid; do
        magick "$source_dir/portraits.png" -crop "600x600+$x+$y" +repage \
            -filter Box -resize "${grid}x${grid}" -sample 48x48 +dither -colors 42 \
            -strip "PNG8:$target/faces/$name.png"
        oxipng -o 2 --strip safe -q "$target/faces/$name.png"
    done <<'FACES'
island_shipowner 14 1 144
fort_artisan 636 1 96
bell_clerk 14 631 96
viser 636 619 96
FACES
fi
