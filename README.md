# ZeltaRise

Nhánh `3d`: bản 3D góc nhìn thứ nhất của ZeltaRise, game bắn zombie co-op tối đa 4 người, bối cảnh đấu trường hậu tận thế. Làm bằng Godot 4.7.2 và GDScript. Bản 2D nằm ở nhánh `main`.

**Trạng thái:** bản 3D 1.0.1, có toàn bộ nội dung của bản 2D 1.4.1. Co-op qua IP, tự vào lại khi rớt mạng, 4 nhân vật có kỹ năng riêng, 12 loại zombie, xác văng theo cách chết, thanh Áp lực từng người và Tự tin cả đội, 5 tầng với nhiệm vụ buộc cả đội phối hợp và mini game riêng, Boss 3 giai đoạn, bỏ phiếu độ khó, **khu vực 2 Đầm Lầy Độc với 4 phòng, zombie mới, thanh nhiễm độc và lửa, siêu Boss The Mireborn 4 giai đoạn**, cốt truyện hai khu vực với cảnh mở đầu, hồi ức, thoại trong trận và MC Mister V, 5 loại súng và phụ kiện, nguyên liệu, túi đồ có trọng lượng, chế tạo, kho chung và nâng cấp đội, tiến trình lâu dài (bản vẽ, nghiên cứu, nâng cấp nhân vật, phần thưởng sau Boss), Phoenix Core, file lưu, bảng cài đặt.

Thay đổi từng bản: xem [CHANGELOG.md](CHANGELOG.md).

## Chạy game

1. Tải Godot 4.7.2 (bản thường, không phải .NET).
2. Mở Godot, chọn **Import** và trỏ tới file `project.godot`.
3. Bấm F5.

Mô hình, vật liệu và súng 3D **không nằm trong kho mã** vì nặng và một phần không được phép phát lại riêng. Danh sách nguồn và cách dựng lại ghi ở [DOC_3D.md](DOC_3D.md). Muốn chơi ngay thì dùng bản Windows đã đóng gói.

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
godot --headless --path . res://tests/stance.tscn
```

Nguồn mô hình, vật liệu, âm thanh, phông chữ và giấy phép: xem [CREDITS.md](CREDITS.md) và `assets/sfx/NGUON.md`.

