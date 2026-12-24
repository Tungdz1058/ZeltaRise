# ZeltaRise 0.7

## Chơi cùng bạn bè qua Radmin VPN

1. Cả nhóm cài Radmin VPN và vào chung một mạng.
2. Cả nhóm dùng cùng một file `ZeltaRise.exe`. Khác phiên bản sẽ không vào được phòng.
3. Host mở game, bấm **Tạo phòng**, rồi gửi IP bắt đầu bằng `26.` hiện trên màn hình cho mọi người.
4. Người khác nhập IP đó và bấm **Vào phòng**.
5. Mỗi người bỏ phiếu độ khó. Hòa phiếu thì lấy mức thấp hơn.
6. Host bấm **Bắt đầu**.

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
| Giữ E | Cứu đồng đội (cần Medkit, phải đứng yên), bật cầu dao, giữ cần gạt, hàn, vặn van, nhận Phoenix Core, sửa máy khi chơi một mình |
| Bấm E | Chơi mini game, chụp bánh răng, nhặt, ném và đặt linh kiện, bấm máy dập, kéo cần cẩu, mở bàn chế tạo. Bấm liên tục để thoát khi bị Kẻ vồ đè |
| 1 đến 9 | Nhập mã và nối dây trong mini game |
| Enter | Qua câu thoại của MC |
| G | Ném lựu đạn tới chỗ con trỏ |
| B | Mở xưởng từ bất kỳ đâu trong phòng nghỉ |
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

## Các tầng

Phòng nghỉ (không tính giờ) → thang máy → tầng chiến đấu → thang máy → phòng nghỉ tiếp theo.

| Tầng | Nhiệm vụ | Mẹo |
|---|---|---|
| 1. Kho hàng | Bật 3 cầu dao, rồi cầm cự 30 giây chờ thang máy | Một cầu dao ngẫu nhiên sẽ hú còi. Giữ lựu đạn cho lúc đó |
| 2. Dây chuyền | Lấy 3 linh kiện, ghép và hàn, nghiền Kẻ bọc thép đỏ, nhặt thẻ | Xem phần Tầng 2 bên dưới |
| 3. Phòng máy | Giữ máy phát điện qua 3 đợt | Máy quá tải thì một van ở góc sáng lên: một người chạy tới giữ E, một người đi theo che. Để dành đạn cho 20 giây cuối |
| 4. Tầng hầm | Đọc mã, mở cổng, nối dây và khởi động 2 trạm điện, diệt hết đàn | Trạm chỉ chạy khi có người trong vòng sáng. Trạm thứ hai gọi Kẻ bọc thép, nên dọn sạch rồi hãy bật |
| 5. Trạm biến áp | Hạ Boss | Xem phần Boss |

- **Thang máy** chỉ chạy khi mọi người đều đứng vào, kể cả người đang mất kết nối. Nếu bạn đó không vào lại được nữa, host đóng phòng rồi **Chơi tiếp** từ file lưu với những người còn lại.
- **Máy phát điện bị phá:** về phòng nghỉ trước đó, tiền được hoàn lại.
- **Cả đội gục hết:** chơi lại từ đầu Region.
- Phòng nghỉ sau tầng 3 có 1 **Phoenix Core**. Người giữ nó được tự hồi sinh một lần với 35% HP, nên cả đội hãy bàn ai giữ.

## Chơi phối hợp

Ai đang làm nhiệm vụ thì có biểu tượng trên đầu và bị zombie nhắm tới. Những người còn lại đứng quanh mà bắn: hạ zombie ở gần người đó được thêm điểm đóng góp.

### Tầng 2: Dây chuyền

Ba món ra lần lượt, thứ tự mỗi ván một khác:

| Món | Cách lấy |
|---|---|
| Lõi điện | Hai người giữ E ở hai cần gạt cùng lúc 3 giây. Đội 1 hoặc 2 người: cần đã gạt tự gài 9 hoặc 7 giây, nên một người chạy qua lại được |
| Bánh răng | Đứng chờ trên băng chuyền, bấm E khi nó trôi tới. Lỡ thì chờ cái sau |
| Bảng mạch | Đuổi và hạ Kẻ tha đồ |

- Người mang đi chậm, không bắn và không lăn được. Bấm E để ném cho đồng đội theo hướng chuột.
- Ở bàn máy: bấm E để khớp, rồi giữ E để hàn. Làm 3 lần, mỗi lần kéo một đàn tới.
- **Kẻ bọc thép đỏ** chỉ chết vì máy dập: 3 lần, đội 1 hoặc 2 người thì 2 lần. Đứng ở nút phía xa để nó đi qua ô máy dập. Những người còn lại bắn vào lưng cho nó khuỵu xuống ngay trong ô.

## Boss Mutated Brute

Súng và lựu đạn không phá được giáp. Boss có 3 giai đoạn:

1. **Cột điện.** Đứng sao cho cột điện nằm giữa bạn và Boss, cách Boss một đoạn: nó sẽ ưu tiên lao vào bạn. Khi vùng đỏ dài hiện ra thì lăn sang bên. Trúng cột thứ nhất giáp nứt, trúng cột thứ hai giáp vỡ và lộ lõi 12 giây. Hết 2 cột thì tới hộp điện chơi canh kim để hồi lại, chỉ được một lần.
2. **Container.** Cột điện hỏng hẳn. Đứng ở cần kéo phía xa để Boss đi ngang qua ô đánh dấu ở giữa sân. Ô chuyển xanh thì bấm E. Trúng 2 lần thì giáp bể hẳn, Boss choáng và lộ lõi 12 giây.
3. **Hóa điên.** Boss mất giáp đến hết trận, nhanh hơn và lao 2 lần liên tiếp. Bắn được càng nhiều ở hai giai đoạn đầu thì giai đoạn này càng dễ.

Đầu giai đoạn 2 có một **Kẻ bọc thép** ra cùng. Bắn vào lưng nó, hoặc dụ nó vào ô container: trúng thì mất nửa máu.

Đòn đánh: vòng đỏ quanh Boss là đập đất, dải dài là cú lao, vòng nhỏ là đá rơi. Khiên của Fort chặn được cú lao. Đồng đội gục ngay dưới chân Boss thì kéo Boss đi chỗ khác rồi hãy cứu.

## Mini game

| Mini game | Ở đâu | Cách chơi |
|---|---|---|
| Canh kim | Hộp điện của Boss | Bấm E khi kim ở vạch xanh, 3 lần (một mình: 1 lần). Trượt thì bị giật nhẹ |
| Giữ áp suất | Máy phát điện, từ 2 người | Bấm E để bắt đầu, rồi giữ và nhả E để kim nằm trong vùng xanh. Đủ 4 giây được hồi thêm |
| Ghép linh kiện | Bàn máy ở tầng 2 | Bấm E khi mấu trùng khe xanh rồi giữ E để hàn, 3 lượt |
| Nhập mã | Cổng tầng hầm | Mã 4 số hiện ở màn hình phòng góc dưới bên trái |
| Nối dây | 2 trạm điện tầng hầm | Bấm số của đầu dây cùng màu, cùng hình |

Trận đấu không dừng lại khi chơi mini game. Di chuyển để thoát.

## Xưởng

| Tiền | Kiếm từ đâu | Dùng để |
|---|---|---|
| PC, của riêng bạn | Zombie bị hạ (cả đội nhận như nhau), thưởng đóng góp khi xong tầng | Medkit, áo giáp, lựu đạn |
| TF, quỹ chung | Xong mỗi tầng | Nâng cấp cả đội, phải đủ phiếu |

## Lưu và chơi tiếp

Game tự lưu trên máy host khi xong tầng và khi bước vào phòng nghỉ. Muốn chơi tiếp: host bấm **Tạo phòng**, chờ mọi người vào, rồi bấm **Chơi tiếp tầng ...**. Thoát giữa tầng thì trở lại phòng nghỉ trước tầng đó.

- Phải cùng một người làm host, vì file lưu nằm trên máy host.
- Đổi nhân vật được, đồ vẫn đi theo người chơi.
- Trên Windows, file lưu nằm ở `%APPDATA%\Godot\app_userdata\ZeltaRise`.

## Zombie

| Loại | Từ tầng | Cách đối phó |
|---|---|---|
| Thường | 1 | Vung tay trước khi đánh, né lúc đó |
| Nhanh | 1 | Ít máu nhưng chạy nhanh hơn bạn: bắn trước |
| Phun axit | 1 | Rời vòng xanh lá, ưu tiên bắn nó trước. Khiên của Fort hứng được axit |
| Vồ | 1 | Lăn khi nó chồm tới. Đồng đội bị đè thì bắn nó ngay |
| Nổ | 2 | Bắn từ xa để nổ lan cả bầy. Nó phồng lên và nhấp nháy là sắp nổ |
| Tha đồ | 2 | Ôm bảng mạch chạy trốn, không đánh lại. Chặn hai đầu mà bắn |
| Nhả tơ | 2 | Trúng tơ thì đi chậm và không lăn được 3 giây. Bắn nó trước khi đàn tới |
| Bọc thép | 2 | Vòng cung sáng dưới chân là mặt giáp. Bắn vào phía vạch đỏ, nhất là lúc nó choáng sau cú lao |

## Độ khó

| Mức | Zombie | Tiền | Phòng nghỉ |
|---|---|---|---|
| Thường | Như thiết kế | x1 | Medkit chung |
| Khó | Đông hơn 25%, đánh nhanh hơn | x1,2 | Thêm 1 món |
| Ác mộng | Đông hơn 45%, nhiều zombie đặc biệt, thêm Kẻ bọc thép | x1,35 | Thêm 2 món |

Độ khó giữ nguyên hết Region. Cả đội gục hết thì được bầu lại.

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
| `scripts/arena.gd` | Bản đồ từng tầng, va chạm, tìm đường |
| `scripts/mini.gd` | Các mini game |
| `scripts/mission.gd` | Nhiệm vụ tầng 1 tới 4 |
| `scripts/elite.gd` | Luật của Kẻ bọc thép |
| `scripts/mc.gd` | Lời thoại của Maestro Velvet, sửa chữ ở đây |
| `scripts/fixture.gd` | Hình cầu dao, cột điện, cần cẩu, thang máy |
| `design/` | Bản thiết kế |
| `tests/` | Kiểm tra luật và giả lập mạng xấu |

Kiểm tra tự động: `godot --headless --path . res://tests/rules.tscn` (tương tự với `skills.tscn`, `defend.tscn`, `boss.tscn`, `missions.tscn` và `ui.tscn`)

Tự thử hai người trên một máy, chạy hai cửa sổ dòng lệnh:

```
ZeltaRise.exe -- --host --profile=1
ZeltaRise.exe -- --join=127.0.0.1 --profile=2
```

Thử thẳng một tầng, chơi một mình (thêm `--go` để bỏ qua phòng nghỉ, `--pc` và `--tf` để có sẵn tiền):

```
ZeltaRise.exe -- --solo --floor=5 --pc=300 --tf=180
```

Lệnh này bắt đầu một lượt chơi đơn mới và xóa file lưu chơi đơn cũ.
