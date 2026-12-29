# ZeltaRise 1.2.2

Mở game, góc phải dưới màn hình chính phải ghi **Phiên bản 1.2.2**. Ghi số khác nghĩa là bạn đang mở nhầm bản cũ: giải nén vào một thư mục mới và xóa thư mục cũ.

## Chơi cùng bạn bè qua Radmin VPN

1. Cả nhóm cài Radmin VPN và vào chung một mạng.
2. Cả nhóm dùng cùng một file `ZeltaRise.exe`. Khác phiên bản sẽ không vào được phòng.
3. Host mở game, bấm **Tạo phòng**, rồi gửi IP bắt đầu bằng `26.` hiện trên màn hình cho mọi người.
4. Người khác nhập IP đó và bấm **Vào phòng**.
5. Mỗi người bỏ phiếu độ khó. Hòa phiếu thì lấy mức thấp hơn.
6. Host chọn khu vực ở dòng **Chơi mới ở**, rồi bấm **Bắt đầu**.

Lần đầu tạo phòng, Windows hỏi về tường lửa: hãy cho phép cả mạng riêng lẫn mạng công cộng, vì Windows thường coi Radmin VPN là mạng công cộng. Game dùng cổng UDP 27015.

Rớt mạng thì game tự vào lại trong khoảng 5 phút. Nếu đã tắt game, mở lại và vào phòng bằng IP cũ: bạn nhận lại đúng nhân vật, máu, súng và túi đồ.

## Hình ảnh và âm thanh

- Máy bị giật thì vào **Cài đặt, Hình ảnh**, tắt **Bóng đổ của đèn**. Màn hình quá tối thì tăng **Độ sáng trong trận** ở cùng chỗ.
- Nhạc và hiệu ứng chỉnh âm lượng riêng ở **Cài đặt, Âm thanh**.
- Nên đeo tai nghe: nhạc dồn lên khi đàn đang tới gần, và mỗi loại zombie kêu một kiểu.
- **Nhạc riêng của bạn:** bỏ file .mp3, .ogg hoặc .wav vào thư mục `nhac` cạnh `ZeltaRise.exe`, đặt đúng tên trong bảng. Có file nào thì bài đó thay nhạc của game, chỉ trên máy bạn.

| Tên file | Phát ở đâu |
|---|---|
| `nha_may` | Trận đấu ở khu vực 1 |
| `dam_lay` | Trận đấu ở Đầm Lầy Độc |
| `boss` | Tầng Boss |
| `menu` | Màn hình chính |
| `phong_nghi` | Phòng nghỉ |

Ví dụ `nhac/nha_may.mp3`. Đang mở game thì vào **Cài đặt, Âm thanh**, bấm **Đọc lại**. Xóa file rồi bấm **Đọc lại** để về nhạc gốc.

## Cốt truyện

Lần đầu chơi, game chiếu mở đầu (khoảng 5 tới 6 phút nếu đọc hết). Sau đó truyện nằm xen giữa lúc chơi:

- **Phòng nghỉ:** bốn người nói chuyện, mỗi phòng có một hồi ức. Tài liệu nhặt được ở tầng trước cũng đọc ở đây, không nhặt thì không thấy.
- **Vào mỗi tầng:** trận dừng hẳn để Mister V nói nhiệm vụ. Đọc xong bấm Enter thì trận mới chạy. Từ lần chơi thứ hai chỉ còn một câu ngắn.
- **Boss xuất hiện:** một cảnh cắt khoảng 1 phút 15 giây, tự chạy, bấm Enter để sang đoạn nhanh hơn. Gặp lại Boss thì chỉ còn bản ngắn.
- **Trong trận:** lời thoại hiện trong một khung ở góc trái màn hình, mỗi lần một câu. Trận không dừng, và khung tự mờ đi khi nhân vật của bạn đứng dưới nó. Kenza là người chỉ cách làm: dòng mục tiêu phía trên chỉ ghi rõ sau khi anh nói.
- **Thang máy:** đủ người vào thì có đoạn nói chuyện ngắn rồi thang mới chạy.
- **Trước và sau Boss.**

Chơi một mình thì câu thoại chờ bạn bấm. Chơi nhóm thì đủ người bấm là sang câu, không ai bấm thì tự chuyển. Quá nửa đội giữ Enter thì bỏ qua cả đoạn.

Mỗi cảnh chỉ chiếu một lần cho mỗi tiến trình (một mình và nhóm tính riêng). Xem lại ở nút **Cốt truyện** ngoài menu. Trong **Cài đặt**, mục trợ giúp, có thể cho chiếu lại mỗi lần chơi hoặc tắt lời thoại trong trận.

## Điều khiển

Đổi được trong **Cài đặt → Điều khiển**. Mặc định:

| Phím | Việc |
|---|---|
| WASD hoặc mũi tên | Di chuyển |
| Chuột | Ngắm, giữ chuột trái để bắn |
| Space hoặc Shift | Né. Không trúng đòn ở 2/3 đầu cú lăn, lăn liên tiếp tốn thêm thể lực |
| R | Nạp đạn |
| Q | Kỹ năng của nhân vật |
| **Giữ F** | **Dùng Medkit để tự hồi 60 HP, mất 2 giây.** Vẫn đi chậm được, không bắn được. Trúng đòn thì khựng lại, chưa xong thì không mất Medkit |
| Giữ E | Cứu đồng đội (4 giây, tay không, phải đứng yên), bật cầu dao, giữ cần gạt, gỡ bánh răng, hàn, vặn van, mở két, nhận Phoenix Core, sửa máy khi chơi một mình |
| Bấm E | Chơi mini game, nhặt, ném và đặt linh kiện, bấm máy dập, kéo cần cẩu, mở bàn chế tạo, mở thùng đồ. Bấm liên tục để thoát khi bị Kẻ Vồ đè hoặc bị móc xích |
| 1, 2 hoặc lăn chuột | Đổi súng |
| 3 | Đặt bẫy gai |
| 4 | Đặt mìn |
| Tab | Mở túi đồ |
| 1 đến 9 | Trong mini game: nhập mã và nối dây |
| Enter, Space hoặc chuột trái | Sang câu trong cảnh truyện. Giữ Enter để bỏ qua |
| Enter | Tắt câu thoại đang hiện trong trận |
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
| 1. Kho hàng | Bật 3 cầu dao, rồi cầm cự 30 giây chờ thang máy | Một cầu dao ngẫu nhiên sẽ hú còi. Giữ lựu đạn cho lúc đó. Khi chờ thang máy, zombie tới từ hai phía |
| 2. Dây chuyền | Lấy 3 linh kiện, ghép và hàn, nghiền Kẻ Bọc Giáp đỏ, nhặt thẻ | Xem phần Tầng 2 bên dưới |
| 3. Phòng máy | Giữ máy phát điện qua 3 đợt | Máy quá tải thì van ở góc sáng lên: một người chạy tới giữ E, một người đi theo che. Từ 3 người, lần cuối có hai van cùng lúc. Máy không tự hồi: mỗi đợt nghỉ phải có một người ra sửa ngay |
| 4. Tầng hầm | Tìm giấy ghi mã, mở cổng, nối dây và khởi động 2 trạm điện, diệt hết đàn | Quét đèn pin quanh phòng, giấy sẽ lóe sáng. Từ 2 người thì mã xé hai nửa, phải đọc cho nhau. Trạm chỉ chạy khi có người trong vòng sáng, zombie ùa ra 3 đợt từ 3 hướng. Trạm thứ hai gọi Kẻ Bọc Giáp, nên dọn sạch rồi hãy bật |
| 5. Trạm biến áp | Hạ Boss | Xem phần Boss |

- **Thang máy** chỉ chạy khi mọi người đều đứng vào, kể cả người đang mất kết nối. Nếu bạn đó không vào lại được nữa, host đóng phòng rồi **Chơi tiếp** từ file lưu với những người còn lại.
- **Cả đội gục hết, hoặc máy phát điện bị phá:** chơi lại đúng tầng đó. Cả đội về phòng nghỉ ngay trước tầng, đầy máu, đồ và tiền như lúc bước vào tầng, ai cũng có ít nhất 1 Medkit. Tiền và đồ nhặt trong lượt thua thì mất. Bản vẽ, tài liệu và mẫu vật đã lấy thì giữ.
- Trên màn hình thua, host bấm **Chơi lại tầng này** hoặc **Chơi lại từ đầu khu vực**. Muốn đổi độ khó thì cả đội bầu ngay ở đó.
- Phòng nghỉ sau tầng 3 có 1 **Phoenix Core**. Người giữ nó được tự hồi sinh một lần với 35% HP, nên cả đội hãy bàn ai giữ.

## Chơi phối hợp

Ai đang làm nhiệm vụ thì có biểu tượng trên đầu và bị zombie nhắm tới. Những người còn lại đứng quanh mà bắn: hạ zombie ở gần người đó được thêm điểm đóng góp.

### Tầng 2: Dây chuyền

Ba món ra lần lượt, thứ tự mỗi ván một khác:

| Món | Cách lấy |
|---|---|
| Lõi điện | Hai người giữ E ở hai cần gạt cùng lúc 3 giây. Đội 1 hoặc 2 người: cần đã gạt tự gài 9 hoặc 7 giây, nên một người chạy qua lại được |
| Bánh răng | Giữ E khoảng 1 giây và đi theo nó để gỡ ra. Nhả tay thì phải gỡ lại, chạm máy dập thì mất |
| Bảng mạch | Hạ Kẻ Tha Đồ. Nó chui ống 2 lần, mỗi lần gọi thêm zombie. Chia nhau canh, ống nháy đèn là chỗ nó sắp ló ra |

- Người mang đi chậm, không bắn và không lăn được. Bấm E để ném cho đồng đội theo hướng chuột.
- Ở bàn máy: bấm E để khớp, rồi giữ E để hàn. Làm 3 lần, mỗi lần kéo một đàn tới.
- **Kẻ Bọc Giáp đỏ** chỉ chết vì máy dập: 2 lần, đội 4 người thì 3 lần. Đứng ở nút phía xa để nó đi qua ô máy dập. Những người còn lại bắn vào lưng cho nó khuỵu xuống ngay trong ô.

## Kẻ Bọc Giáp

| Nó làm gì | Cách đối phó |
|---|---|
| Đường vàng hẹp: sắp phóng xích | Chờ nháy trắng rồi lăn khỏi đường đó. Đồng đội bị móc thì bắn vào dây xích |
| Đứng gầm | Bắn vào lưng để ngắt, nó sẽ choáng 2,6 giây |
| Vòng đỏ khi bạn đang bắn lưng nó | Lùi ra, nó sắp quét ngược |
| Dải đỏ dài | Nó bám theo hướng bạn chạy. Chờ nháy trắng rồi đổi hướng hoặc lăn, sau đó vòng ra sau lúc nó choáng |
| Vòng đỏ quanh nó, nó dấn tới | Chạy thẳng ra xa. Đừng lăn quá sớm vì có lúc nó giả đòn, và có lúc đập xong quét thêm một vòng rộng hơn |
| Vòng đỏ nhỏ sau lưng nó | Bạn bám lưng quá lâu, nó sắp đá hậu. Lùi ra khoảng 3 ô rồi bắn |
| Nổi điên khi còn 40% máu | Giáp đã vỡ, bắn chỗ nào cũng trúng. Nó lao hai lần liền |

Máu theo số người: 2200, 4200, 7000, 10500. Con ra cùng Boss ít máu hơn. Đạn tiếp tế rơi ra khi nó tới.

## Khu vực 2: Đầm Lầy Độc

Chọn ở menu, dòng **Chơi mới ở**, hoặc bấm **Sang khu vực 2** sau khi hạ The Furnace Warden. Bản này mở sẵn cho mọi người chơi thử. Vào khu vực 2 thì tiền, súng và đồ về từ đầu, còn bản vẽ, RP và nâng cấp nhân vật giữ nguyên.

Không còn thang máy: cả đội đứng trước **cửa lớn** thì cửa mở.

### Độc và lửa

- **Thanh xanh lá dưới máu là độc.** Đứng trong khí độc hoặc nước độc thì thanh đầy dần, đầy thì mất máu, giáp không đỡ được. Ra chỗ thoáng thì độc tan. Medkit xóa hết độc.
- Nghe tiếng xì và thấy vòng xanh lớn là khí sắp phun ở đó, có 2 giây để ra.
- **Lửa** đốt sạch khí độc, làm chảy lớp nhầy và là cách duy nhất phá ổ. Lửa cũng làm bạn đau, bằng một nửa zombie.
- Có ba nguồn lửa: bắn **thùng dầu đỏ**, ném **lựu đạn lửa**, dùng **súng phun lửa**.

### Bốn phòng

| Phòng | Nhiệm vụ | Mẹo |
|---|---|---|
| 1. Trạm kiểm soát | Lấy 3 bình lọc ở ba nhà kho, lắp vào máy lọc khí, giữ máy 40 giây | Đợi đủ đội rồi hãy mở tủ. Bình tắc thì giữ E ở máy để gỡ, đang tắc thì đồng hồ đứng yên |
| 2. Hồ nước độc | Mở 3 cổng đập, đưa thuyền qua hồ | Nước cạn thì quay bánh xe và bảo vệ thuyền. Nước lên thì đứng trên thuyền, bệ đá hoặc bờ. Không kịp thì chờ nước rút, bánh xe chỉ tuột lại một chút |
| 3. Đầm lầy | Đốt 3 ổ, rồi hạ Kẻ Tái Sinh | Vác thùng dầu tới sát ổ là tự đặt xuống, lùi ra rồi bắn. Lửa tắt lâu thì vỏ ổ liền lại. Đi trên đất khô để tránh Kẻ Vùi Bùn |
| 4. Trạm nghiên cứu | Mang đèn lọc khí đi tìm và sửa 3 trụ điện, hạ Kẻ Tái Sinh | Trụ còn sửa được có đèn vàng, tiếng rè và dây cáp phát sáng. Quanh trụ đã chạy thì hết khói |

Bốn sự cố có thể gặp khi mở tủ ở phòng 1. Mỗi ván ra ba loại khác nhau:

| Sự cố | Cách qua |
|---|---|
| Vỡ ống khí | Đứng trong vòng sạch cạnh tủ 20 giây, bắn những con chui ra từ khói |
| Sập cửa | Người ở ngoài giữ E ở tay quay cạnh cửa. Một mình thì cửa tự mở sau 12 giây |
| Bình bị rò | Người cầm bình ngấm độc. Ném qua lại cho nhau, một mình thì đặt xuống nghỉ |
| Rễ bào tử | Một người giữ E cắt rễ, người khác bắn túi. Còn túi thì cắt rất chậm |

Từ 3 người, hai bánh xe ở hồ phải quay cùng lúc, và trụ quay tay cần hai người. Một mình mang đèn lọc khí thì vẫn bắn được.

### Zombie của đầm lầy

| Loại | Cách đối phó |
|---|---|
| Kẻ Mang Bào Tử | Bụng phồng xanh. Chết thì thành đám khí 6 giây, nên bắn từ xa |
| Kẻ Phun Độc | Đeo bình trên lưng, phun từ xa. Rời vòng xanh, ưu tiên bắn trước |
| Kẻ Nhầy | Súng nào cũng chỉ còn 60% sát thương. Đốt một lần là chảy hết nhầy |
| Kẻ Vùi Bùn | Chỉ thấy bọt sủi trong bùn. Bị kéo thì bấm E liên tục, đồng đội bắn nó |
| Kẻ Tái Sinh | Đốt cho chảy lớp nhầy rồi bắn, có 8 giây. Hết máu nó nằm xuống: đốt ngay, không thì nó đứng dậy |

Ba chiêu của Kẻ Tái Sinh: vòng đỏ dưới chân bạn là nó sắp nhảy bổ tới, vòng đỏ quanh nó là quét tay, hình quạt là phun nhầy. Vệt đỏ bám theo hướng bạn chạy, nháy trắng thì lăn.

### Đồ mới

Dầu đặc và Chất nhầy thay cho Hóa chất.

| Công thức | PC | Sắt vụn | Linh kiện điện | Dầu đặc | Chất nhầy |
|---|---|---|---|---|---|
| Súng phun lửa | 100 | 12 | 5 | 7 |  |
| 60 nhiên liệu | 14 | 1 |  | 3 |  |
| Lựu đạn lửa | 20 | 3 |  | 3 |  |
| Áo chống độc: độc ngấm chậm hơn 40%, nặng 2 kg | 60 | 6 | 2 |  | 7 |
| Shotgun | 100 | 16 | 4 |  | 3 |
| Tiểu liên | 90 | 12 | 8 |  | 4 |
| Súng ngắm | 120 | 15 | 11 |  | 5 |
| Đạn súng trường, shotgun, tiểu liên | 14 | 4 |  |  | 1 |
| 5 viên đạn súng ngắm | 16 | 4 |  |  | 2 |
| Bẫy gai | 15 | 6 |  |  |  |
| Mìn | 20 | 3 | 2 | 3 |  |
| Giáp nặng | 70 | 16 | 3 |  | 4 |
| Balo cấp 1, 2, 3 | 40, 60, 90 | 10, 14, 18 | 0, 4, 8 | | 4, 6, 8 |

Bản vẽ súng phun lửa nằm ở két phòng 1, hoặc mua bằng 60 RP. Lựu đạn mua ở xưởng cũng là lựu đạn lửa.

Bản 1.2.2 dừng ở cảnh **The Mireborn** xuất hiện. Trận Boss sẽ có ở bản sau. Trận đang chơi vẫn được lưu ở phòng nghỉ cuối.

## Boss The Furnace Warden

Súng và lựu đạn không phá được giáp. Boss có 3 giai đoạn:

1. **Cột điện.** Đứng sao cho cột điện nằm giữa bạn và Boss, cách Boss một đoạn: nó sẽ ưu tiên lao vào bạn. Khi vùng đỏ dài hiện ra thì lăn sang bên. Trúng cột thứ nhất giáp nứt, trúng cột thứ hai giáp vỡ và lộ lõi 12 giây. Hết 2 cột thì tới hộp điện chơi canh kim để hồi lại, chỉ được một lần.
2. **Container.** Cột điện hỏng hẳn. Đứng ở cần kéo phía xa để Boss đi ngang qua ô đánh dấu ở giữa sân. Ô chuyển xanh thì bấm E. Trúng 2 lần thì giáp bể hẳn, Boss choáng và lộ lõi 12 giây.
3. **Hóa điên.** Boss mất giáp đến hết trận, nhanh hơn và lao tối đa 3 lần liên tiếp, đâm phải vật cản thì dừng chuỗi. Bắn được càng nhiều ở hai giai đoạn đầu thì giai đoạn này càng dễ.

Đầu giai đoạn 2 có một **Kẻ Bọc Giáp** ra cùng. Bắn vào lưng nó, hoặc dụ nó vào ô container: trúng thì mất nửa máu.

Đòn đánh: vòng đỏ quanh Boss là đập đất, dải dài là cú lao, vòng nhỏ là đá rơi. Khiên của Fort chặn được cú lao.

| Đòn | Giai đoạn | Cách né |
|---|---|---|
| Nhảy bổ vào người đứng xa nhất | 1, 2, 3 | Thấy vòng đỏ dưới chân thì chạy ra. Chơi một mình thì giai đoạn 2 không có |
| Sóng xung kích | 2, 3 | Lăn xuyên qua vòng sóng, hoặc nấp sau khiên của Fort |
| Lao bám hướng | 2, 3 | Dải đỏ bám theo hướng bạn chạy. Chờ nháy trắng rồi mới đổi hướng hoặc lăn. Giai đoạn 1 nó vẫn lao thẳng để bạn dụ vào cột |
| Ba cú đập liền, cú cuối rộng | 3 | Lùi ra, rồi bắn lúc nó mệt 2 giây |
| Vệt lửa sau cú lao | 3 | Đứng sát mép sân để lửa không cắt ngang giữa sân |

 Đồng đội gục ngay dưới chân Boss thì kéo Boss đi chỗ khác rồi hãy cứu.

## Mini game

| Mini game | Ở đâu | Cách chơi |
|---|---|---|
| Canh kim | Hộp điện của Boss | Bấm E khi kim ở vạch xanh, 3 lần (một mình: 1 lần). Trượt thì bị giật nhẹ |
| Giữ áp suất | Máy phát điện, từ 2 người | Bấm E để bắt đầu, rồi giữ và nhả E để kim nằm trong vùng xanh. Đủ 4 giây được hồi thêm |
| Ghép linh kiện | Bàn máy ở tầng 2 | Bấm E khi mấu trùng khe xanh rồi giữ E để hàn, 3 lượt |
| Nhập mã | Cổng tầng hầm | Mã 4 số hiện ở màn hình phòng góc dưới bên trái |
| Nối dây | 2 trạm điện tầng hầm | Bấm số của đầu dây cùng màu, cùng hình |

Trận đấu không dừng lại khi chơi mini game. Di chuyển để thoát.

Khi gạt cầu dao, hàn, vặn van hay nối dây, zombie sẽ chui lên gần đó hai lần để quấy nhiễu. Mũi tên vàng quanh nhân vật chỉ hướng trước 1 giây. Cứ bỏ tay ra bắn: tiến độ hàn, vặn van và cầu dao còn nguyên.

## Áp lực từ MC

Cứ 40 giây mà cả đội gần như không mất máu thì Mister V thả thêm khoảng 12% zombie, tối đa 2 mức mỗi tầng. Đã tăng thì giữ tới hết tầng. Mỗi mức thưởng thêm 9 TF khi xong tầng.

Các đàn lớn (còi hú, lấy linh kiện, hàn...) nối nhau chứ không đè lên nhau: đang quá đông thì đàn sau phải chờ. Dọn xong một đàn lớn thì được nghỉ khoảng 7 giây, tranh thủ hồi máu và làm nhiệm vụ. Ô "Áp lực" ở góc trái trên cho biết đang ở mức mấy.

## Súng

Mỗi người mang 2 khẩu khác loại. Không khẩu nào mạnh hơn hẳn, mỗi khẩu hợp một tình huống.

| Súng | Băng / dự trữ | Dùng khi |
|---|---|---|
| Súng trường | 30 / 180 | Mọi lúc |
| Shotgun | 5 / 25 | Bị vây sát, hoặc có người bị Kẻ Vồ đè. Nạp từng viên, càng xa càng yếu, quá 9 ô sàn thì đạn không tới. Bắn sát thì hạ Kẻ mặc giáp vụn trong 1 phát, yếu trước Kẻ Bọc Giáp |
| Tiểu liên | 40 / 280 | Vừa chạy vừa bắn, hộ tống đồng đội. Yếu trước giáp |
| Súng ngắm | 5 / 15 | Zombie xếp hàng (con sau ăn ít hơn), lưng Kẻ Bọc Giáp, lõi Boss |

Hộp đạn trên sàn cho đủ khẩu đang cầm và 60% cho khẩu còn lại, nên hãy cầm khẩu đang thiếu khi nhặt. Qua tầng được bù đạn tới 60%.

## Nguyên liệu, túi đồ và trọng lượng

- Nguyên liệu rơi từ zombie, Kẻ Bọc Giáp và thùng đồ màu xanh. Đi ngang thì nhặt, thùng đồ thì bấm E. Ai nhặt thì thuộc về người đó.
- Túi 25 ô. Món nhỏ xếp chồng, súng dự phòng chiếm 2 tới 3 ô. Đồ đang cầm và đang mặc không chiếm ô.
- Sức mang: Fort 60 kg, Bucker 48, Kenza 46, Renna 40.

| Mang | Hậu quả |
|---|---|
| Dưới 50% | Không |
| 50 tới 80% | Chậm 5% |
| 80 tới 100% | Chậm 10%, lăn tốn thêm 30% thể lực |
| Trên 100% | Chậm 28%, không lăn được |

Bấm Tab, chọn một món rồi chọn việc: cầm lên tay, đưa cho đồng đội (trong trận phải đứng gần), cất kho, rã, bán, vứt. Kho, rã và bán chỉ dùng được ở phòng nghỉ.

## Xưởng và chế tạo

Bấm B ở phòng nghỉ, hoặc tới bàn chế tạo bấm E.

| Tiền | Kiếm từ đâu | Dùng để |
|---|---|---|
| PC, của riêng bạn | Zombie bị hạ (cả đội nhận như nhau), thưởng đóng góp khi xong tầng, bán đồ | Mua đồ, chế tạo |
| TF, quỹ chung | Xong mỗi tầng | Nâng cấp cả đội và kho chung, phải đủ phiếu |

| Công thức | PC | Sắt vụn | Linh kiện điện | Hóa chất |
|---|---|---|---|---|
| Súng trường | 40 | 10 | | |
| Shotgun | 100 | 18 | 5 | |
| Tiểu liên | 90 | 14 | 10 | |
| Súng ngắm | 120 | 17 | 13 | |
| Đạn (45 súng trường, 8 shotgun, 60 tiểu liên) | 14 | 4 | | 1 |
| 5 viên đạn súng ngắm | 16 | 4 | | 2 |
| Bẫy gai: đâm và làm chậm, hỏng sau 16 lượt đâm | 15 | 6 | | |
| Mìn: nổ khi zombie tới gần | 20 | 3 | 2 | 4 |
| Giáp nặng: đỡ 100 sát thương, nặng 7 kg | 70 | 18 | 4 | |
| Balo cấp 1, 2, 3 | 40, 60, 90 | 10, 14, 18 | 0, 4, 8 | 4, 6, 8 |

Mỗi phòng nghỉ, mỗi người chế được tối đa 2 gói đạn. Kenza tốn ít hơn 20% và rã đồ được nhiều hơn. Kho chung cho cả đội lấy và cất, 20 ô lúc đầu.

## Bản vẽ, nghiên cứu và nâng cấp nhân vật

Những thứ này **giữ lại sau mỗi lần chơi, kể cả khi cả đội gục**. Tiền, súng, đồ và TF thì chỉ về lại từ đầu khi chơi lại từ đầu khu vực.

Tiến trình chơi một mình và chơi nhóm **tách riêng**. Tạo phòng là cả đội bắt đầu tiến trình của đội, nằm trên máy host.

### Bản vẽ

Có sẵn: súng trường, đạn, bẫy gai, balo cấp 1, lựu đạn lửa, áo chống độc. Tám thứ còn lại cần bản vẽ:

| Bản vẽ | Ở két | Hoặc mua bằng RP |
|---|---|---|
| Tiểu liên | Tầng 1 | 60 |
| Mìn | Tầng 1, sau Tiểu liên | 35 |
| Shotgun | Tầng 2 | 60 |
| Balo cấp 2 | Tầng 2 hoặc 4 | 40 |
| Súng ngắm | Tầng 3 | 70 |
| Giáp nặng | Tầng 3, sau Súng ngắm | 55 |
| Balo cấp 3 | Tầng 4 | 70 |
| Súng phun lửa và nhiên liệu | Phòng 1, khu vực 2 | 60 |

- **Lần đầu chơi**, mở trang Nghiên cứu (phím B) để cả đội chọn miễn phí một trong ba khẩu súng.
- **Két khóa** có ở tầng 1 tới 4, ánh sáng xanh, tới gần thì có mũi tên chỉ. Đứng yên giữ E khoảng 4 giây. Tiếng khoan kéo zombie tới hai nhịp. Bỏ dở thì tiến độ còn nguyên. Xong tầng rồi vẫn mở được cho tới khi thang máy chạy, lúc đó có mũi tên chỉ tới két.
- Đã có hết bản vẽ của két đó thì két cho 12 RP.
- Tinh anh đầu tiên ở mỗi tầng rơi mẫu vật, đôi khi là một bản vẽ còn thiếu.

### RP và nghiên cứu

| Nguồn RP | Được |
|---|---|
| Xong tầng 1, 2, 3, 4, hạ Boss | 10, 12, 14, 16, 40 |
| Xong phòng 1, 2, 3, 4 của khu vực 2 | 12, 14, 16, 18 |
| Tập tài liệu giấu trong mỗi tầng | 8 |
| Mẫu vật của tinh anh | 6 |
| TF còn lại khi hạ Boss | 5 TF đổi 1 RP, tối đa 20 RP |

Mức Khó nhân 1,4, Ác mộng nhân 1,8 cho phần xong tầng và Boss. RP dùng chung, muốn tiêu phải đủ phiếu. Ba nhánh, mỗi nhánh 3 cấp giá 50, 90, 140 RP:

- **Vũ khí:** đạn mạnh hơn 3% mỗi cấp.
- **Sinh tồn:** bớt 3% sát thương phải nhận, được cứu dậy thêm 8 HP mỗi cấp.
- **Kỹ thuật:** chế tạo rẻ hơn 5%, thêm 15% cơ hội nhặt dư 1 nguyên liệu mỗi cấp.

### Nâng cấp nhân vật

Mỗi tầng xong cho 10 kinh nghiệm, hạ Boss cho 25. Đủ thì có điểm, tối đa 10 điểm. Có 6 nâng cấp, mỗi cái 3 cấp, nên phải chọn. Lấy lại điểm để chia lại miễn phí ở phòng nghỉ. Bốn nhân vật dùng chung số điểm nhưng chia riêng.

| | Riêng cho kỹ năng |
|---|---|
| Fort | Khiên thêm máu, khiên hồi nhanh |
| Kenza | Nạp thiết bị nhanh, thiết bị có tác dụng lâu hơn |
| Bucker | Cuồng nộ lâu hơn, đầy thanh nhanh hơn |
| Renna | Adrenaline lâu hơn, hồi nhanh hơn |

Chung cho cả bốn: máu, thể lực, sức mang, cứu nhanh.

### Sau khi hạ Boss

Mỗi người chọn một trong ba: RP cho cả đội, kinh nghiệm cho riêng mình, hoặc một gói đồ cho lần chơi sau. Quên chọn thì nhận kinh nghiệm.

### Thử nghiệm

Nút **Mở hết công thức** ở menu và phòng chờ: lần chơi mới đó có đủ mọi công thức nhưng không nhận RP, bản vẽ và kinh nghiệm. Nút **Xóa tiến trình** (bấm hai lần) để bắt đầu lại từ số không.

## Lưu và chơi tiếp

Game tự lưu trên máy host khi xong tầng và khi bước vào phòng nghỉ. Muốn chơi tiếp: host bấm **Tạo phòng**, chờ mọi người vào, rồi bấm **Chơi tiếp tầng ...**. Thoát giữa tầng thì trở lại phòng nghỉ trước tầng đó.

- Phải cùng một người làm host, vì file lưu nằm trên máy host.
- Đổi nhân vật được, đồ vẫn đi theo người chơi.
- Tiến trình lâu dài nằm ở `progress_solo.json` và `progress_team.json`, có bản dự phòng `.bak`.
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
| Mặc giáp vụn | 1 | Mỗi viên đạn bị trừ 8 sát thương, riêng Shotgun chỉ trừ 4. Dùng súng ngắm, Shotgun ở tầm gần, súng trường, lựu đạn. Tiểu liên rất yếu trước nó |
| Bọc giáp | 2 | Vòng cung sáng dưới chân là mặt giáp. Bắn vào phía vạch đỏ, nhất là lúc nó choáng sau cú lao |

## Độ khó

| Mức | Zombie | Tiền | Phòng nghỉ |
|---|---|---|---|
| Thường | Như thiết kế | x1 | Medkit chung |
| Khó | Đông hơn 18%, đánh nhanh và đau hơn | x1,2 | Thêm 1 món |
| Ác mộng | Đông hơn 25%, nhiều zombie đặc biệt, thêm Kẻ Bọc Giáp | x1,35 | Thêm 2 món |

Độ khó giữ nguyên hết Region. Cả đội gục hết thì được bầu lại ngay trước khi chơi lại tầng.

## Sửa game

Mở thư mục mã nguồn bằng Godot 4.7.2 (bản thường, không phải .NET).

| File | Nội dung |
|---|---|
| `scripts/tuning.gd` | Mọi con số cân bằng: máu, tốc độ, súng, số zombie, Medkit |
| `scripts/sim.gd` | Luật chơi, chỉ chạy trên máy host |
| `scripts/brute.gd` | Luật của Boss |
| `scripts/bank.gd` | Tiền, xưởng, bỏ phiếu |
| `scripts/items.gd` | Số ô, trọng lượng, công thức, giá bán |
| `scripts/gear.gd` | Túi đồ, đổi súng, chế tạo, bẫy, kho chung, chỉ chạy trên máy host |
| `scripts/save_game.gd` | Đọc và ghi file lưu |
| `scripts/legacy.gd` | Tiến trình lâu dài: bản vẽ, RP, nâng cấp nhân vật, phần thưởng sau Boss |
| `scripts/skills.gd` | Luật kỹ năng và thiết bị, chỉ chạy trên máy host |
| `scripts/settings.gd` | Cài đặt và phím bấm |
| `scripts/door.gd` | Kiểm tra phiên bản khi vào phòng. Không đổi các hàm trong file này |
| `scripts/net.gd` | Kết nối, phòng chờ, vào lại khi rớt mạng |
| `scripts/game.gd` | Điều khiển và hiển thị trên từng máy |
| `scripts/arena.gd` | Bản đồ từng tầng, va chạm, tìm đường |
| `scripts/mini.gd` | Các mini game |
| `scripts/mission.gd` | Nhiệm vụ tầng 1 tới 4 |
| `scripts/elite.gd` | Luật của Kẻ Bọc Giáp |
| `scripts/hazard.gd`, `marsh.gd`, `reviver.gd` | Khu vực 2: độc và lửa, nhiệm vụ bốn phòng, Kẻ Tái Sinh |
| `scripts/swamp.gd` | Khu vực 2: phần nhìn và phím bấm trên từng máy |
| `scripts/lines.gd` | Toàn bộ lời thoại, sinh ra từ hai file Word kịch bản trong `design/` bằng `tools/story/lines.py` |
| `scripts/tale.gd` | Cảnh truyện: thứ tự, điều kiện từng câu, bấm tiếp và bỏ qua |
| `scripts/voice.gd` | Trong trận ai nói câu nào, lúc nào |
| `scripts/talk.gd`, `story_view.gd`, `story_list.gd` | Khung thoại góc trái trong trận; khung thoại lớn và tranh; mục xem lại |
| `scripts/boss_intro.gd` | Cảnh cắt lúc Boss xuất hiện |
| `scripts/fixture.gd` | Hình cầu dao, cột điện, cần cẩu, thang máy |
| `scripts/art.gd`, `fx.gd`, `ui.gd` | Nạp hình độ nét cao; hiệu ứng; khung, nút và chữ của giao diện |
| `scripts/sfx.gd` | Âm thanh, nhạc nhiều lớp, tiếng nền |
| `tools/art2/`, `tools/audio/` | Mã vẽ toàn bộ hình và tạo toàn bộ âm thanh, nhạc |
| `design/` | Bản thiết kế |
| `tests/` | Kiểm tra luật và giả lập mạng xấu |

Kiểm tra tự động: `godot --headless --path . res://tests/rules.tscn` (tương tự với `skills.tscn`, `defend.tscn`, `boss.tscn`, `missions.tscn`, `gear.tscn`, `pressure.tscn`, `legacy.tscn`, `story.tscn`, `swamp.tscn`, `sound.tscn` và `ui.tscn`)

Tự thử hai người trên một máy, chạy hai cửa sổ dòng lệnh:

```
ZeltaRise.exe -- --host --profile=1
ZeltaRise.exe -- --join=127.0.0.1 --profile=2
```

Thử thẳng một tầng, chơi một mình (thêm `--go` để bỏ qua phòng nghỉ, `--pc`, `--tf` và `--mats` để có sẵn tiền và nguyên liệu):

```
ZeltaRise.exe -- --solo --floor=5 --pc=300 --tf=180 --mats=40
```

Phòng 1 tới 5 của khu vực 2 là `--floor=6` tới `--floor=10`.

Lệnh này bắt đầu một lượt chơi đơn mới và xóa file lưu chơi đơn cũ.
