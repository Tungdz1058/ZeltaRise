#!/bin/sh
# Vẽ lại toàn bộ hình của game vào assets/img/hd (cần python3, numpy, opencv, pillow)
cd "$(dirname "$0")" && for f in people zed big gib tiles fixt mire doors faces uiart; do python3 $f.py || exit 1; done
python3 story.py && SCENE_W=960 SCENE_H=540 python3 story.py
python3 - <<'P'
import glob,os
D='../../assets/img/hd/'
for p in glob.glob(D+'*.png'):
    if not os.path.exists(p+'.import'): open(p+'.import','w').write('[remap]\n\nimporter="keep"\n')
P
