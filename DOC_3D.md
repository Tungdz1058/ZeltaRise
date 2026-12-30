# Bản 3D: cách tổ chức và cách dựng lại

## Luật chơi giữ nguyên, thay phần nhìn

`Game`, `Sim`, `Net`, nhiệm vụ, Boss, người chơi máy vẫn là mã của bản 2D. Lớp `View3` (`scripts/v3/view3.gd`) đọc trạng thái của `Game` mỗi khung hình rồi dựng hình 3D. Phần vẽ 2D vẫn chạy ngầm để tính nhịp các cảnh, nhưng không hiện.

- 16 đơn vị của luật chơi là 1 mét. Điểm (x, y) của luật chơi là (x/16, 0, y/16).
- Đạn có độ cao và độ dốc, vật cản thấp che được chân nhưng không che được đầu.
- `--flat`: chơi bằng hình 2D cũ để so sánh. `--v3`: dựng lớp 3D cả khi chạy không màn hình (để thử lỗi).

| File trong `scripts/v3` | Việc |
|---|---|
| `land`, `bog`, `lake3` | Nhà xưởng, đầm lầy, Hồ Số Năm |
| `mob`, `beast`, `boomer`, `big`, `giant` | Zombie, Kẻ Vồ, Kẻ Nổ, tinh anh và The Furnace Warden, The Mireborn |
| `man`, `misterv`, `gun` | Đồng đội, Mister V, súng và tay |
| `doll`, `fx3`, `gore3`, `decals3` | Xác ngã, hiệu ứng, vết máu |
| `things`, `trap`, `tags`, `film3` | Máy móc và đồ rơi, bẫy, tên người, cảnh cắt |

## Thư mục không có trong kho mã

`models/` (người và động tác), `guns/`, `lite/` (đồ vật đã giảm lưới), `mat/` (bề mặt), `props/`. Nguồn ở `CREDITS.md`.

Dựng lại:

1. Rocketbox: `tools/dung/rocketbox.py` đọc FBX, `tools/dung/dead.py` nhuộm và khoét vết thương, `tools/person.gd` ghép thành `models/*.scn`.
2. Poly Haven: tải bản 1K vào `props/`, chạy `tools/lite.gd` để giảm lưới sang `lite/`.
3. Súng: `tools/dung/split.py` tách băng đạn, ốp lót tay, khóa nòng.
4. Mặt nạ Mister V: `tools/dung/matna.py`. Tiếng súng: `tools/dung/snd3d.py`.
5. Chân dung `soi/chandung.tscn`, biểu tượng `soi/bieutuong.tscn` rồi `tools/dung/bieutuong.py`, tranh truyện `soi/tranh.tscn` rồi `tools/dung/tranh.py`.

Tranh truyện cần thêm bộ người sống: `python3 tools/dung/dead.py zcon:song:lcon zold:song:lold zoff:song:loff zshirt:song:lshirt zgirl:song:lgirl zlady:song:llady zsol:song:lsol zdoc:song:ldoc zlab:song:llab`, chụp xong thì xóa.

## Thử nhanh

```
godot --path . -- --solo --floor=8 --go          # vào thẳng phòng 3 của khu vực 2
godot --path . -- --solo --floor=10 --go --mb=4  # The Mireborn, giai đoạn 4
godot --path . -- --solo --floor=5 --go --bot    # xem người chơi máy đánh Boss
```

## Đóng gói Windows

```
godot --headless --path . -s tools/dong_goi.gd                                  # build/ZeltaRise3D_du_lieu.pck (thư mục mat)
godot --headless --path . --export-release "Windows" build/ZeltaRise3D.exe      # phần còn lại
```
Ba file phải nằm cạnh nhau. `scripts/dev.gd` nạp gói dữ liệu lúc mở game.
