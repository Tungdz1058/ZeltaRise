# Tài nguyên không kèm trong repo

Mô hình có giấy phép không cho đăng lại, và ảnh vật liệu quá nặng, nên các thư mục `models/`, `guns/`, `props/`, `mat/` để trống. Nguồn từng món ở `CREDITS.md`.

- `props/` và `mat/*_diff, _arm, _nor_gl`: Poly Haven, tải bản glTF 1K cho đồ vật và JPG 2K cho bề mặt, giữ nguyên tên. `mat/env.hdr` là HDRI `empty_warehouse_01`.
- `mat/Leaking003_1K-JPG_Opacity.jpg`: ambientCG.
- `guns/ak.glb`, `guns/spas.glb`: hai khẩu súng của quick_loop, tách băng đạn và ốp lên đạn bằng `tools/dung/split.py`.
- `models/walker.scn`, `runner.scn`, `arms.scn`: dựng từ mô hình gốc bằng các script trong `tools/dung/` rồi `tools/build.gd`, `tools/arms.gd`. Đường dẫn trong script trỏ tới máy đã dựng, cần sửa lại.
- `models/leaper.glb`: Kẻ Vồ.
- Động tác Mixamo: `walk idle attack attack2 run run2 death dying scream crawl runcrawl bite neck eat` (đuôi `.fbx`).
