# ZeltaRise

Game 2D pixel art bắn zombie co-op tối đa 4 người, bối cảnh đấu trường hậu tận thế. Làm bằng Godot 4.7.2 và GDScript.

**Trạng thái:** bản 0.1, mốc 1. Đã có kết nối qua IP, tự vào lại khi rớt mạng, bắn, né, Downed, cứu bằng Medkit và 5 Round.

## Chạy game

1. Tải Godot 4.7.2 (bản thường, không phải .NET).
2. Mở Godot, chọn **Import** và trỏ tới file `project.godot`.
3. Bấm F5.

Cách chơi cùng bạn bè, phím điều khiển và cấu trúc mã nguồn: xem [HUONG_DAN.md](HUONG_DAN.md).

## Kiểm tra luật chơi

    godot --headless --path . res://tests/rules.tscn
