# ZeltaRise 0.4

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
| Giữ E | Cứu đồng đội (cần Medkit, phải đứng yên), sửa máy phát điện, nhận Phoenix Core |
| G | Ném lựu đạn tới chỗ con trỏ |
| B | Mở xưởng, chỉ ở khu nghỉ |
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

## Các Round

| Round | Nhiệm vụ | Thua Round thì sao |
|---|---|---|
| 1, 3 | Tiêu diệt toàn bộ zombie | Cả đội gục hết: chơi lại từ đầu Region |
| 2, 4 | Giữ máy phát điện (4 người: 60 và 80 giây) | Máy bị phá: chơi lại Round đó. Cả đội gục hết: chơi lại từ đầu Region |
| 5 | Hạ Boss Mutated Brute | Cả đội gục hết: chơi lại từ đầu Region |

Sau Round 3 có 1 **Phoenix Core** ở khu nghỉ. Người giữ nó được tự hồi sinh một lần với 35% HP, nên cả đội hãy bàn ai giữ.

## Boss Mutated Brute

1. Bắn vỡ giáp (thanh xám). Boss choáng và lộ lõi, lúc này mới mất HP (thanh đỏ).
2. Giáp mọc lại sau 7 giây, kèm một đợt zombie.
3. Thấy vùng đỏ thì ra khỏi đó hoặc lăn: vòng tròn quanh Boss là đập đất, dải dài là cú lao, vòng nhỏ là đá rơi.
4. Đứng sao cho tường hoặc container nằm sau lưng bạn rồi né: Boss đâm vào đó sẽ choáng. Khiên của Fort có tác dụng tương tự.

## Xưởng

| Tiền | Kiếm từ đâu | Dùng để |
|---|---|---|
| PC, của riêng bạn | Zombie bị hạ (cả đội nhận như nhau), thưởng đóng góp cuối Round | Medkit, áo giáp, lựu đạn |
| TF, quỹ chung | Qua mỗi Round | Nâng cấp cả đội, phải đủ phiếu |

## Lưu và chơi tiếp

Game tự lưu trên máy host khi vào khu nghỉ và khi bắt đầu Round. Muốn chơi tiếp: host bấm **Tạo phòng**, chờ mọi người vào, rồi bấm **Chơi tiếp Round ...**. Thoát giữa Round thì chơi lại từ đầu Round đó.

- Phải cùng một người làm host, vì file lưu nằm trên máy host.
- Đổi nhân vật được, đồ vẫn đi theo người chơi.
- Trên Windows, file lưu nằm ở `%APPDATA%\Godot\app_userdata\ZeltaRise`.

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
| `scripts/brute.gd` | Luật của Boss |
| `scripts/bank.gd` | Tiền, xưởng, bỏ phiếu |
| `scripts/save_game.gd` | Đọc và ghi file lưu |
| `scripts/skills.gd` | Luật kỹ năng và thiết bị, chỉ chạy trên máy host |
| `scripts/settings.gd` | Cài đặt và phím bấm |
| `scripts/door.gd` | Kiểm tra phiên bản khi vào phòng. Không đổi các hàm trong file này |
| `scripts/net.gd` | Kết nối, phòng chờ, vào lại khi rớt mạng |
| `scripts/game.gd` | Điều khiển và hiển thị trên từng máy |
| `scripts/arena.gd` | Bản đồ, va chạm, tìm đường |
| `tests/` | Kiểm tra luật và giả lập mạng xấu |

Kiểm tra tự động: `godot --headless --path . res://tests/rules.tscn` (tương tự với `skills.tscn`, `defend.tscn`, `boss.tscn` và `ui.tscn`)

Tự thử hai người trên một máy, chạy hai cửa sổ dòng lệnh:

```
ZeltaRise.exe -- --host --profile=1
ZeltaRise.exe -- --join=127.0.0.1 --profile=2
```
