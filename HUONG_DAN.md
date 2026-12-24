# ZeltaRise 0.2

## Chơi cùng bạn bè qua Radmin VPN

1. Cả nhóm cài Radmin VPN và vào chung một mạng.
2. Cả nhóm dùng cùng một file `ZeltaRise.exe`. Khác phiên bản sẽ không vào được phòng.
3. Host mở game, bấm **Tạo phòng**, rồi gửi IP bắt đầu bằng `26.` hiện trên màn hình cho mọi người.
4. Người khác nhập IP đó và bấm **Vào phòng**.
5. Host bấm **Bắt đầu**.

Lần đầu tạo phòng, Windows hỏi về tường lửa: hãy cho phép cả mạng riêng lẫn mạng công cộng, vì Windows thường coi Radmin VPN là mạng công cộng. Game dùng cổng UDP 27015.

Rớt mạng thì game tự vào lại trong khoảng 5 phút. Nếu đã tắt game, mở lại và vào phòng bằng IP cũ: bạn nhận lại đúng nhân vật, máu, đạn và Medkit.

## Điều khiển

Đổi được trong **Cài đặt → Điều khiển**. Mặc định:

| Phím | Việc |
|---|---|
| WASD hoặc mũi tên | Di chuyển |
| Chuột | Ngắm, giữ chuột trái để bắn |
| Space hoặc Shift | Né, không trúng đòn khi đang lăn |
| R | Nạp đạn |
| Q | Kỹ năng của nhân vật |
| Giữ E | Cứu đồng đội (cần Medkit, phải đứng yên) |
| Esc | Menu, cài đặt (trận online không dừng) |
| F3 | Thông số: FPS, ping, số zombie |
| F9 | Chỉ host: thả thêm 100 zombie để thử tải |
| F11 | Toàn màn hình |

## Nhân vật

| Nhân vật | HP | Kỹ năng (Q) | Mẹo |
|---|---|---|---|
| Fort | 140 | Khiên chặn zombie 12 giây, hồi 20 giây | Dựng ở cửa phòng, hoặc che người đang cứu đồng đội |
| Kenza | 100 | Đặt thiết bị, mang 2 cái, mỗi cái nạp 13 giây | Đổi thiết bị ở menu hoặc phòng chờ |
| Bucker | 110 | Cuồng nộ khi đầy thanh, 6 giây | Đừng để hết giờ khi đang bị vây, vì sau đó kiệt sức |
| Renna | 80 | Tăng tốc 5 giây, hồi 18 giây | Lăn đúng lúc zombie đánh để hồi thể lực |

## Zombie

| Loại | Từ Round | Cách đối phó |
|---|---|---|
| Thường | 1 | Vung tay trước khi đánh, né lúc đó |
| Nhanh | 2 | Ít máu, chạy nhanh hơn Fort: bắn trước |
| Nổ | 3 | Bắn từ xa để nổ lan cả bầy. Nó phồng lên và nhấp nháy là sắp nổ |

## Sửa game

Mở thư mục mã nguồn bằng Godot 4.7.2 (bản thường, không phải .NET).

| File | Nội dung |
|---|---|
| `scripts/tuning.gd` | Mọi con số cân bằng: máu, tốc độ, súng, số zombie, Medkit |
| `scripts/sim.gd` | Luật chơi, chỉ chạy trên máy host |
| `scripts/skills.gd` | Luật kỹ năng và thiết bị, chỉ chạy trên máy host |
| `scripts/settings.gd` | Cài đặt và phím bấm |
| `scripts/door.gd` | Kiểm tra phiên bản khi vào phòng. Không đổi các hàm trong file này |
| `scripts/net.gd` | Kết nối, phòng chờ, vào lại khi rớt mạng |
| `scripts/game.gd` | Điều khiển và hiển thị trên từng máy |
| `scripts/arena.gd` | Bản đồ, va chạm, tìm đường |
| `tests/` | Kiểm tra luật và giả lập mạng xấu |

Kiểm tra tự động: `godot --headless --path . res://tests/rules.tscn` (tương tự với `skills.tscn` và `ui.tscn`)

Tự thử hai người trên một máy, chạy hai cửa sổ dòng lệnh:

    ZeltaRise.exe -- --host --profile=1
    ZeltaRise.exe -- --join=127.0.0.1 --profile=2
