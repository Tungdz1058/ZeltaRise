#!/bin/sh
# Tải các bộ âm thanh và nhạc cụ thu thật về một thư mục (khoảng 2 GB), rồi tạo lại toàn bộ âm thanh của game.
# Dùng: sh tools/audio/lay_nguon.sh ../nguon_am_thanh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$1"; cd "$1"; D="$(pwd)"
g(){ [ -d "$2" ] || git clone -q --depth 1 --filter=blob:none --no-checkout "https://github.com/$1.git" "$2"; (cd "$2"; git config gc.auto 0; git ls-tree -r --name-only HEAD | grep -E "$3" | tr '\n' '\0' | xargs -0 git checkout -q HEAD --); }
g Fris0uman/CDDA-Soundpacks cc '.'
g karolpiczak/ESC-50 esc '^LICENSE|^meta/|^audio/(1-54084|1-18631|1-208757|1-30830|2-103423|2-103426|2-139748|2-139749|2-158746|3-164592|4-154793|4-169726|4-171207|4-99193|5-103416|5-210540)-'
g sfzinstruments/karoryfer.black-and-green-guitars karoryfer.black-and-green-guitars '^LICENSE|Samples/green/(ord|stac)/.*rr[12].wav'
g sfzinstruments/karoryfer.black-and-blue-basses karoryfer.black-and-blue-basses '^license|darkblack/reg/.*_f_rr[12].wav'
g sfzinstruments/virtuosity_drums virtuosity_drums '^LICENSE|Samples/(room|oh|kickmic|snaremic)/(kick|snare|htom|ltom|crash)/'
g sgossner/VSCO-2-CE VSCO-2-CE '^LICENSE|^Strings/(Cello Section|Violin Section|Solo Contrabass)/|^Percussion/(BDrum|Timpani)|VSCO 1 Percussion/(varMetal/Gong/gong_|varWood/log_drum)|Upright Nr1'
cd "$HERE/../.."
python3 tools/audio/sfx.py assets/sfx
python3 tools/audio/real.py "$D" assets/sfx assets/sfx/NGUON.md
python3 tools/audio/band.py "$D" assets/music
