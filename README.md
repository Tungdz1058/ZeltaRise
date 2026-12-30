# ZeltaRise

Game 2D pixel art bắn zombie co-op tối đa 4 người, bối cảnh đấu trường hậu tận thế. Làm bằng Godot 4.7.2 và GDScript.

**Trạng thái:** bản 1.4.1. Co-op qua IP, tự vào lại khi rớt mạng, 4 nhân vật có kỹ năng riêng, 12 loại zombie, xác văng theo cách chết, thanh Áp lực từng người và Tự tin cả đội, 5 tầng với nhiệm vụ buộc cả đội phối hợp và mini game riêng, Boss 3 giai đoạn, bỏ phiếu độ khó, **khu vực 2 Đầm Lầy Độc với 4 phòng, zombie mới, thanh nhiễm độc và lửa, siêu Boss The Mireborn 4 giai đoạn**, cốt truyện hai khu vực với cảnh mở đầu, hồi ức, thoại trong trận và MC Mister V, 5 loại súng và phụ kiện, nguyên liệu, túi đồ có trọng lượng, chế tạo, kho chung và nâng cấp đội, tiến trình lâu dài (bản vẽ, nghiên cứu, nâng cấp nhân vật, phần thưởng sau Boss), Phoenix Core, file lưu, bảng cài đặt.

Thay đổi từng bản: xem [CHANGELOG.md](CHANGELOG.md).

## Chạy game

1. Tải Godot 4.7.2 (bản thường, không phải .NET).
2. Mở Godot, chọn **Import** và trỏ tới file `project.godot`.
3. Bấm F5.

Cách chơi cùng bạn bè, phím điều khiển và cấu trúc mã nguồn: xem [HUONG_DAN.md](HUONG_DAN.md).

## Kiểm tra luật chơi

```
godot --headless --path . res://tests/rules.tscn
godot --headless --path . res://tests/skills.tscn
godot --headless --path . res://tests/defend.tscn
godot --headless --path . res://tests/boss.tscn
godot --headless --path . res://tests/missions.tscn
godot --headless --path . res://tests/gear.tscn
godot --headless --path . res://tests/pressure.tscn
godot --headless --path . res://tests/legacy.tscn
godot --headless --path . res://tests/story.tscn
godot --headless --path . res://tests/swamp.tscn
godot --headless --path . res://tests/mire.tscn
godot --headless --path . res://tests/ui.tscn
```

Phông chữ: Zelta Pixel (`assets/font/pixel.ttf`), sửa từ VT323, giấy phép SIL OFL 1.1 (`assets/font/GIAY_PHEP.txt`). Hình do mã trong `tools/art2` vẽ. Âm thanh ghép từ bản thu có giấy phép CC0 và CC BY, nhạc viết riêng cho game bằng nhạc cụ CC0, nguồn ghi ở `assets/sfx/NGUON.md`.
