# Nhật ký thay đổi

## 3D 1.0.1 (2026-12-31): Ngồi, nhảy và tiếng chân nhỏ lại

### Thêm
- **Nhảy (Space):** tốn 14 thể lực, cao khoảng 0,8 mét. Đang ở trên không thì không dính sóng chạy sát đất của The Furnace Warden và The Mireborn. Đạn bắn lúc bay tản hơn.
- **Ngồi (giữ Ctrl hoặc C):** đi chậm còn một nửa, bắn chụm hơn khoảng một phần ba, đạn bay ra thấp hơn, tiếng chân nhỏ hơn. Chọn được kiểu bấm một lần.
- Đồng đội nhìn thấy nhau ngồi và nhảy.
- Thanh **Tiếng bước chân** trong Cài đặt, Âm thanh.
- Bài kiểm tra `tests/stance.tscn`.

### Sửa
- Tiếng chân của mình nhỏ đi nhiều, tiếng chân zombie nhỏ đi một ít.
- **Né chuyển từ Space sang Shift.** Ai đã tự đổi phím né thì giữ nguyên.

### Xóa
- Không có.

### Cách sử dụng
- Đang có bản 3D 1.0 thì chỉ cần tải lại phần 1, giải nén đè lên thư mục cũ. File `ZeltaRise3D_du_lieu.pck` giữ nguyên.
- Cả nhóm phải cùng lên 3D 1.0.1 mới vào chung phòng được.

## 3D 1.0 (2026-12-31): Cả game chuyển sang 3D góc nhìn thứ nhất, từ tầng 1 tới The Mireborn

Bản này đứng riêng ở nhánh `3d`. Bản 2D 1.4.1 ở nhánh `main` giữ nguyên.

### Thêm
- **Góc nhìn thứ nhất** cho toàn bộ nội dung: 5 tầng khu vực 1, The Furnace Warden, 4 phòng Đầm Lầy Độc, The Mireborn 4 giai đoạn, phòng nghỉ, cảnh cắt và đoạn kết.
- **Mô hình thật:** 4 nhân vật, 11 loại zombie, tinh anh, Kẻ Tái Sinh, hai Boss và Mister V đều có thân người 3D, động tác, vết thương, mặt mũi riêng.
- **5 khẩu súng 3D** có tay cầm, giật, nạp đạn, vỏ đạn rơi. Chuột phải để ngắm, súng ngắm có ống kính.
- **Bắn theo bộ phận:** trúng đầu đau hơn, trúng chân yếu hơn, đạn có độ cao thật và bị vật cản thấp che.
- **Xác quái ngã theo lực đạn,** đứt tay chân, nổ đầu, máu loang trên tường và sàn.
- **Đèn pin, bóng đổ, khói, sương, lửa, nước và bùn** dựng theo thời gian thực. Bốn mức chất lượng hình và tự giữ khung hình.
- **Tiếng súng thu thật** và âm thanh định hướng theo ba chiều.
- **61 tranh truyện, chân dung, biểu tượng súng và đồ, màn hình chính** dựng lại từ mô hình 3D.
- Mũi thoi chỉ đường trên màn hình có số mét, tên và máu đồng đội thấy qua tường.
- Cài đặt mới: độ nhạy chuột, góc nhìn, chất lượng hình, tự hạ đồ họa khi giật, nhún khi đi.

### Sửa
- Zombie chậm hơn khoảng 20%, số lượng ít hơn khoảng một phần ba. Tiền cả tầng giữ như cũ.
- Đạn bay nhanh và xa hơn, Shotgun có lực ở tầm xa hơn.
- Cú vồ của Kẻ Vồ và cú lao của The Furnace Warden chậm lại một chút cho kịp né ở góc nhìn thứ nhất.
- Giao diện đổi sang khung kính tối và phông chữ mới, đọc rõ hơn ở độ phân giải cao.
- Mang được nhiều đạn hơn (súng trường 300 viên dự trữ, trước là 180) và mỗi hộp đạn cho nhiều hơn khoảng một nửa.
- Trận The Mireborn: bệ lắp súng biến mất hẳn từ giai đoạn 3, không còn vật cản vô hình trên đảo.
- Vật cản nào chặn người thì đều có hình đúng chỗ đó.

### Xóa
- Hình pixel art, máy quay nhìn từ trên và bóng tối 2D (vẫn còn ở nhánh `main`).
- Phím T cho đèn pin, đổi thành V.

### Cách sử dụng
- Giải nén cả hai file zip vào cùng một thư mục, mở `ZeltaRise3D.exe`. Cả nhóm phải dùng cùng bản này, không vào chung phòng với bản 2D được.
- File lưu tách riêng khỏi bản 2D. Muốn chơi thẳng khu vực 2 thì chọn ở menu, dòng **Chơi mới ở**.
- Máy yếu: vào **Cài đặt, Hình ảnh**, hạ **Chất lượng hình**. Bấm F3 để xem số khung hình.

## 1.4.1 (2026-12-30): Đội 2 người luôn có một người rảnh tay dụ The Mireborn

### Thêm
- Bảng giữ áp suất hiện dòng "Đang chờ người ở đồng hồ bên kia" khi đội từ 3 người mà mới có một người giữ được kim.

### Sửa
- **Giai đoạn 2, đội 2 người:** lắp đồng hồ áp suất chỉ cần một người, giữ cái nào cũng được. Người kia rảnh để dụ Boss và dọn quái.
- **Giai đoạn 3, đội 2 người:** quay trụ xoay chỉ cần một người, và cần ít nhịp hơn một chút (11 thay vì 14). Khiêng trụ vẫn cần hai người.
- Lời nhắc trên màn hình nói rõ bước nào một người làm là đủ, bước nào phải hai người.
- Chơi một mình: đồng hồ thứ hai trước đây bị ẩn nhưng vẫn chắn đường, giờ hiện ra và dùng được.

### Xóa
- Luật buộc cả hai người cùng giữ đồng hồ và cùng quay trụ khi đội chỉ có 2 người. Đội 3, 4 người giữ như cũ.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.4.1. File lưu cũ chơi tiếp được.
- Muốn dụ Boss lúc bạn mình làm việc: bắn mạnh vào tay nó khi tay đang kẹt trên bờ. Nó sẽ nhắm sang bạn trong 4 giây, 8 giây sau mới kéo lại được.

## 1.4 (2026-12-30): Siêu Boss The Mireborn, bốn giai đoạn, và đoạn kết khu vực 2

### Thêm
- **Trận The Mireborn** ở phòng 5 của Đầm Lầy Độc, bốn giai đoạn liền nhau, khoảng 12 tới 15 phút:
  1. **Con đường chìm:** dụ tay Boss đập vào trụ điện, tranh thủ lướt sang ba bệ đá lấy phụ kiện.
  2. **Pháo lửa:** lắp súng, một người bắn, một người tiếp nhiên liệu. Bắn hạ rùa rồi nhảy lên mai để tránh cú quét cả đảo.
  3. **Cạn hồ:** dụ tay phá tường, hai người khiêng trụ xoay, quay van rút nước.
  4. **Lòng hồ cạn:** đánh thẳng mặt, động đất, bão độc tím, rồi tự tay bắn phát cuối.
- **Thanh Nổi điên của Boss** ở cả bốn giai đoạn, thay cho thanh Tự tin. Né càng giỏi thì nó càng tức, xong chiêu thì nó kiệt sức cho cả đội bắn.
- **Kéo người đã bị loại dậy** trong trận này: 1 Medkit và giữ E 8 giây.
- **Boss nhắm người đang làm mini game.** Bắn nhiều thì kéo được sự chú ý của nó trong 4 giây.
- Kẻ Tái Sinh ra một lần ở mỗi giai đoạn, mỗi lần chuộng một chiêu khác.
- **Cốt truyện:** cảnh tới Hồ Số Năm, cảnh Boss trồi lên, thoại trong cả bốn giai đoạn, và đoạn kết khu vực 2 với bốn tranh mới. Gặp lại Boss thì cảnh rút ngắn.
- Sân đấu rộng gần gấp đôi, đổi hình theo từng giai đoạn. Hình mới: Boss không còn lớp nhầy, tay Boss, rùa, khẩu pháo, trụ xoay, máy xả nước.
- Bảng thắng khu vực 2, RP và phần thưởng.
- Bài kiểm tra mới `tests/mire.tscn` (92 mục) và bản thiết kế `design/1.4-the-mireborn.md`.

### Sửa
- Hạ xong phòng 4 thì đi tiếp vào trận Boss, không còn dừng ở cảnh Boss xuất hiện.
- Kịch bản khu vực 2 (`design/1.2-kich-ban-region-2.docx`) viết lại phần phòng 5 cho khớp trận đấu.
- Mini game nhớ đèn, giữ nhịp, nối dây, giữ áp suất dùng được ở trận Boss với nhiều mức khó.

### Xóa
- Đoạn kết tạm của bản 1.3 ở phòng 5.
- Cửa ra ở phòng 5: trận này chỉ kết thúc khi Boss chết hoặc cả đội gục.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.4. Tiến trình và file lưu cũ dùng tiếp được: đang ở phòng nghỉ cuối của khu vực 2 thì **Chơi tiếp** là vào thẳng trận.
- **Cả đội gục hết thì đánh lại từ đầu trận Boss.** Sang giai đoạn mới không ai tự sống dậy, phải cứu nhau.
- Cách qua từng giai đoạn: xem mục Boss The Mireborn trong HUONG_DAN.md.
- Muốn thử riêng một giai đoạn khi chơi một mình: `ZeltaRise.exe -- --solo --floor=10 --go --mb=4 --pc=300 --mats=40` (đổi số 4 thành 2 hoặc 3). Lệnh này xóa file lưu chơi đơn cũ.

## 1.3 (2026-12-29): Xác văng, hai thanh Áp lực và Tự tin, phụ kiện súng, làm khó lại cả hai khu vực

### Thêm
- **Xác quái văng theo cách chết:** súng trường và tiểu liên bắn rụng tay chân, đôi khi nổ đầu; súng ngắm nổ đầu; shotgun ở gần nổ tung; lựu đạn hất mảnh văng tròn; lửa đốt cháy đen. Quái lớn vỡ thành mảng. Chỉ là hình, không cộng sát thương. Cài đặt có **Mức máu me**: Đầy đủ, Vừa, Tắt.
- **Thanh Áp lực của riêng từng người:** mất máu, bị vây, đồng đội gục thì tăng. Cao thì bắn tản và nạp đạn chậm, không làm chậm chân. Đứng gần đồng đội và dùng Medkit thì giảm nhanh.
- **Thanh Tự tin của cả đội:** chơi giỏi thì đầy, khán giả chê và Mister V thả thêm quái, tối đa 3 lần mỗi tầng, lần sau nặng hơn. Qua được thì có thưởng TF và thùng tiếp tế.
- **Phụ kiện súng:** băng đạn lớn (Súng trường 45 viên, Tiểu liên 50, Shotgun 8), tay cầm, báng súng. Mở bản vẽ một lần, mỗi ván lắp bằng nguyên liệu. Thấy được trên tay nhân vật.
- **Ba zombie mới:** Kẻ Xé Thịt (cắn chảy máu), Kẻ Tru (làm đàn nhanh và đau hơn), Kẻ Bọc Nhựa (chỉ lửa giết được).
- **Boss The Furnace Warden:** đòn **Phun than** vào người đứng xa, và từ 2 người có **Mưa than hồng** buộc cả đội tản ra.
- **Kẻ Tái Sinh:** thêm Rễ đâm, Kéo và Bật nhảy.
- **Hai sự kiện ở khu vực 2:** Khói nuốt phòng và Nợ nhầy.
- **Ba mini game mới:** giữ nhịp, xoay ống, nhớ đèn.

### Sửa
- **Đạn bay xa thì tản dần.** Trong khoảng 3 thân người vẫn chụm như cũ. Đứng yên chụm hơn, tâm ngắm nở ra đúng bằng độ tản.
- **Kẻ Vồ** nhảy ngắn hơn: 135 xuống 105 pixel.
- **Tầng 3:** đợt cuối dài 80 giây, Kẻ Bọc Giáp ra sớm hơn và ở cổng gần máy, nên nó tới được máy.
- **Tầng 4:** Kẻ Bọc Giáp ra ngay khi bắt đầu nối dây trạm thứ hai.
- **Boss:** từ 2 người thì không dí một người quá 12 giây, và Kẻ Bọc Giáp ra cùng nó đủ máu.
- **Độc ở khu vực 2 mạnh hơn hẳn:** đầy trong 6 giây, đầy thì mất 6 máu mỗi giây.
- **Phòng 1:** vòng sạch thu nhỏ dần, cửa sập phải quay đúng nhịp, bình rò để lại vệt khói, máy lọc nghẹt ba lần với ba mini game.
- **Phòng 2 làm lại:** nước luôn cao, cả đội sống trên thuyền, zombie trèo lên từ mọi phía. Qua ba cổng tới cuối hồ, nối máy bơm và giữ 30 giây để rút nước. Thuyền to hơn.
- **Phòng 3:** ổ quật rễ, phun nhầy, và khép vỏ, phải bắn vỡ mắt nhầy mới đốt tiếp được. Kẻ Vùi Bùn đông hơn.
- **Phòng 4:** trụ 1 làm đèn chập chờn, trụ 2 bị rễ quấn. Trụ 1 sáng thì Kẻ Tái Sinh bắt đầu rình trong khói, đủ ba trụ thì nó mới đánh thật.
- **Lỗi có từ bản 1.2:** két ở phòng 1 khu vực 2 không bao giờ cho bản vẽ súng phun lửa như hướng dẫn ghi. Đã sửa.
- Dòng tin ở góc phải không còn đè lên dòng mục tiêu.

### Xóa
- Luật khán giả chê cũ (xét 40 giây một lần). Thanh Tự tin thay cho nó.
- Luật nước lên xuống và lối vòng trên bờ ở phòng 2.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.3. Tiến trình (bản vẽ, RP, nâng cấp) và file lưu cũ dùng tiếp được.
- Phụ kiện: ở phòng nghỉ bấm **B**, thẻ **Phụ kiện**. Bị cắn chảy máu thì đứng yên giữ **E**.
- Cách qua từng phòng và cách né từng đòn: xem HUONG_DAN.md.
- Trận Boss The Mireborn sẽ có ở bản 1.4.

## 1.2.2 (2026-12-29): Âm thanh thu thật, nhạc mới cho từng khu vực, dáng chạy tự nhiên hơn

### Thêm
- **Nhạc viết mới, chơi bằng nhạc cụ thu thật.** Nhà máy và Đầm Lầy Độc có hai bài khác nhau, mỗi bài ba lớp dồn dần theo số quái vây quanh. Nhạc menu, phòng nghỉ và Boss cũng làm mới.
- **Thư mục `nhac` cạnh file game:** bỏ file nhạc của bạn vào, đặt tên `nha_may`, `dam_lay`, `boss`, `menu` hoặc `phong_nghi` (đuôi .mp3, .ogg hay .wav) thì bài đó thay nhạc của game.
- **Giọng người thật khi mất máu:** 4 nhân vật có giọng riêng, mỗi người 4 tiếng, Renna là giọng nữ. Gục và ho cũng là giọng thật.
- **Thay đạn riêng cho từng khẩu,** đúng nhịp nạp. Shotgun nghe từng viên. Né hoặc đổi súng giữa chừng thì tiếng cũng dừng. Bắn xong nghe vỏ đạn rơi.
- Cài đặt, mục Âm thanh: nút **Mở thư mục nhac**, **Đọc lại** và **Nguồn âm thanh** (tên tác giả các bản thu).
- Bài kiểm tra mới `tests/sound.tscn`.

### Sửa
- **Tiếng súng thu thật.** Súng trường và Tiểu liên có 3 tiếng thay phiên nên bắn liên thanh không bị đều đều.
- **Còi hú** là còi phòng không thật, hú lên rồi hạ dần. Chuông báo động, tiếng nổ, đập, kim loại va, nước, lửa cũng là tiếng thật.
- **Tiếng gầm của quái lớn** trầm hơn, không còn hú kéo dài.
- **Dáng chạy của nhân vật:** vẽ lại 12 hình mỗi vòng, sải chân dài, có nhún người. Chân chậm còn một nửa. Tốc độ di chuyển giữ nguyên.
- **Zombie:** bước dài và chậm hơn, tốc độ giữ nguyên.
- Công cụ vẽ hình `tools/art2` còn gọi một ảnh đã xóa nên không chạy lại được.

### Xóa
- Ba tiếng sinh vật hú ở xa và tiếng rên trong tiếng nền đầm lầy.
- Nhạc tạo bằng máy của bản 1.2.1 và `tools/audio/music.py`.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.2.2. File lưu và tiến trình cũ dùng tiếp được. Luật chơi và độ khó giữ nguyên bản 1.2.
- Muốn dùng nhạc riêng: xem mục Hình ảnh và âm thanh trong HUONG_DAN.md. Mỗi người tự bỏ file vào máy mình, không gửi qua mạng.
- Tạo lại âm thanh và nhạc từ đầu: `sh tools/audio/lay_nguon.sh <thư mục trống>`.

## 1.2.1 (2026-12-29): Vẽ lại toàn bộ hình ảnh, nhạc kinh dị, ánh sáng và giao diện mới

### Thêm
- **Nhạc kinh dị tận thế:** nhạc menu, nhạc phòng nghỉ, nhạc Boss riêng. Nhạc trận đấu có 3 lớp, quái càng đông và càng gần thì nhạc càng dồn dập.
- **Tiếng nền** riêng cho nhà máy và đầm lầy, thỉnh thoảng có tiếng động xa. Mỗi loại zombie có tiếng kêu riêng. Sắp chết thì nghe tiếng tim đập.
- **Ánh sáng:** đèn pin và đèn tầng hắt bóng qua tường, thùng, container. Nòng súng, lửa, mắt quái, thân Boss tự phát sáng.
- **Hiệu ứng:** khói và lửa mới, máu loang giữ lại trên sàn, vỏ đạn văng, bụi và sương trôi trong ánh đèn. Yếu máu thì mép màn hình rỉ máu, nhiễm độc thì ngả xanh.
- Cài đặt, mục Hình ảnh: **Bóng đổ của đèn**, tắt được cho máy yếu.

### Sửa
- **Vẽ lại toàn bộ hình** bằng pixel chi tiết gấp 3 lần trước, tỉ lệ người thật: 4 nhân vật, các loại súng, mọi zombie, tinh anh, The Furnace Warden, The Mireborn (có lớp chất nhầy bọc ngoài), bản đồ 10 tầng và phòng nghỉ, vật thể, chân dung, 57 tranh cốt truyện, biểu tượng game.
- **Giao diện mới:** menu chính, phòng chờ, menu phím B, cài đặt, màn hình thắng thua, thanh máu và đạn trong trận, khung thoại. Nền menu đổi theo khu vực đang chọn. Phông chữ pixel đủ dấu tiếng Việt.
- **Khung thoại góc trái che nhân vật:** khi nhân vật bạn điều khiển đi vào chỗ khung thoại, khung tự mờ đi, ra khỏi thì rõ lại.
- **Mất avatar khi nói thoại ở tầng cuối của hai khu vực:** đã hiện lại đủ.
- Nâng cấp Kho chung và Máy phát điện trong menu phím B có hình đúng món.

### Xóa
- Toàn bộ hình, nhạc, âm thanh cũ và công cụ vẽ cũ (`tools/art.py`, `tools/swamp.py`, `tools/sfx.py`, `tools/music.py`).

### Cách sử dụng
- Cả nhóm phải cùng bản 1.2.1. File lưu và tiến trình cũ dùng tiếp được. Luật chơi và độ khó giữ nguyên bản 1.2.
- Máy bị giật: vào **Cài đặt, Hình ảnh**, tắt **Bóng đổ của đèn**.
- Trận Boss The Mireborn chưa có trong bản này.
- Vẽ lại hình: `sh tools/art2/all.sh`. Tạo lại âm thanh: `python3 tools/audio/sfx.py assets/sfx`, nhạc: `python3 tools/audio/music.py assets/music`.

## 1.2 (2026-12-28): Khu vực 2, Đầm Lầy Độc (bản chơi thử, chưa có trận Boss)

### Thêm
- **Bốn phòng mới**, đi qua cửa lớn thay cho thang máy, giữa các phòng vẫn có phòng nghỉ:
  - **Trạm kiểm soát:** lấy 3 bình lọc, mỗi tủ một sự cố ngẫu nhiên (vỡ ống, sập cửa, bình rò, rễ bào tử), rồi giữ máy lọc 40 giây.
  - **Hồ nước độc:** nước cạn thì quay bánh xe mở cổng và bảo vệ thuyền, nước lên thì thuyền trôi qua.
  - **Đầm lầy:** vác thùng dầu đốt 3 ổ sinh sản giữa bùn.
  - **Trạm nghiên cứu:** một người mang đèn lọc khí dẫn cả đội đi trong khói dày, tìm 3 trụ điện theo tiếng rè.
- **Cảnh The Mireborn xuất hiện** ở phòng 5. Bản này dừng ở đó.
- **Thanh nhiễm độc** dưới thanh máu, khí độc rò ngẫu nhiên có báo trước 2 giây, bùn làm đi chậm, nước dâng.
- **Lửa:** thùng dầu bắn nổ được, lựu đạn lửa, súng phun lửa. Đốt được khí độc, chất nhầy và ổ. Người chơi cũng bị bỏng, bằng nửa zombie.
- **Zombie mới:** zombie thường và nhanh vẽ lại cho đầm lầy, Kẻ Mang Bào Tử, Kẻ Phun Độc, Kẻ Nhầy, Kẻ Vùi Bùn, và mini boss Kẻ Tái Sinh.
- **Đồ mới:** Dầu đặc, Chất nhầy, Súng phun lửa (bản vẽ ở két phòng 1), nhiên liệu, Lựu đạn lửa, Áo chống độc.
- **Truyện khu vực 2:** 18 cảnh, 15 tranh mới, 75 câu thoại trong trận. Kịch bản ở `design/1.2-kich-ban-region-2.docx`.
- Menu có dòng **Chơi mới ở** để chọn khu vực. Hạ The Furnace Warden xong có nút **Sang khu vực 2**. Mục Cốt truyện chia theo khu vực.
- Bài kiểm tra mới `tests/swamp.tscn`.

### Sửa
- Medkit xóa hết độc, dùng được cả khi đầy máu nhưng đang nhiễm độc nặng.
- Nút **Chơi lại từ đầu khu vực** đưa về đầu khu vực đang chơi.
- Mẫu vật hiếm ở khu vực 1 không ra bản vẽ súng phun lửa, vì ở đó chưa dùng được.

### Xóa
- Ở khu vực 2 không có Kẻ Vồ, Kẻ mặc giáp vụn, Kẻ Nhả Tơ, Kẻ Bọc Giáp, Hóa chất và lựu đạn thường. Khu vực 1 giữ nguyên.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.2. File lưu và tiến trình cũ dùng tiếp được.
- Ở menu hoặc phòng chờ, chọn **Khu vực 2: Đầm Lầy Độc** rồi bắt đầu. Bản này mở sẵn, không cần qua khu vực 1.
- Cách qua từng phòng: xem mục Khu vực 2 trong HUONG_DAN.md.

## 1.1.3 (2026-12-28): Tầng 3 bớt khó cho đội 3 và 4 người

### Sửa
- **Máy phát điện ở tầng 3** chịu đòn tốt hơn khi đội có 3 hoặc 4 người (nhận ít sát thương hơn khoảng 17% và 19%). Đo lại thấy ở mức Thường tầng này khó hơn hẳn các tầng khác.
- Mức Khó và Ác mộng: đội 3 và 4 người dễ hơn một chút, chơi một mình và đội 2 người thì máy nhận nhiều sát thương hơn khoảng 12%.
- Sửa số đo của bản 1.1.1 trong `design/1.1.2-can-bang-doi.md`: trước đó chỉ ghi một trong hai lượt đo.

### Cách sử dụng
- Cả nhóm phải cùng bản 1.1.3. File lưu và tiến trình cũ dùng tiếp được.

## 1.1.2 (2026-12-28): Bớt quái chồng đàn, Medkit tự hồi máu, chơi lại đúng tầng vừa thua, tăng Shotgun và súng ngắm

### Thêm
- **Dùng Medkit cho mình:** giữ F trong 2 giây để hồi 60 HP. Đi chậm được, không bắn được. Trúng đòn thì khựng lại, chưa xong thì không mất Medkit. Đổi phím được trong cài đặt.
- **Chơi lại đúng tầng vừa thua:** cả đội gục thì về phòng nghỉ trước tầng đó, đầy máu, đồ và tiền như lúc bước vào tầng, ai cũng có ít nhất 1 Medkit. Bầu lại độ khó ngay trên màn hình thua. File lưu không còn bị xóa khi thua.
- **Nhịp nghỉ:** dọn xong một đàn lớn thì khoảng 7 giây không có quái mới.
- Boss: đội 2 người cũng được tiếp tế Medkit mỗi giai đoạn, như các đội khác.

### Sửa
- **Số quái:** đội 2 tới 4 người bớt khoảng 10% ở mức Thường, 15% ở mức Khó, 22% ở mức Ác mộng; chơi một mình bớt khoảng 8%. Tiền kiếm được giữ nguyên.
- **Khán giả chê chán:** tối đa 2 mức thay vì 3, mỗi mức thêm 12% quái thay vì 20%, xét mỗi 40 giây thay vì 30.
- **Các đàn nối nhau chứ không đè lên nhau:** đang quá đông thì đàn sau phải chờ.
- **Cứu đồng đội bằng tay không,** giữ E 4 giây, đứng dậy với 50 HP thay vì 35. Chơi một mình thì vẫn dùng Medkit để tự đứng dậy.
- **Shotgun:** sát thương mỗi viên 20 lên 22, Kẻ mặc giáp vụn chỉ trừ 4 mỗi viên thay vì 8. Bắn sát thì 1 phát là hạ, trước đây còn đúng 4 máu.
- **Súng ngắm:** 110 lên 125, con thứ hai bị xuyên cũng chết nếu là Kẻ Vồ.
- Zombie đánh đau hơn 1 HP mỗi đòn, để game không thành quá dễ khi đã có Medkit tự hồi.
- Khó và Ác mộng: đánh đau hơn một chút thay vì đông hơn nhiều, máy phát điện chịu đòn tốt hơn, bớt zombie đặc biệt.
- Boss ít máu hơn, nhất là với đội 2 người. Đội 2 người còn được Boss ra đòn thưa hơn, tinh anh đi cùng yếu hơn.
- Máy phát điện bị phá thì cũng về phòng nghỉ với đầy máu.
- **Lỗi có từ trước:** zombie bị hất kẹt vào góc hay vào tường, làm tầng 4 còn đúng một con không với tới. Giờ nó tự thoát ra.

### Xóa
- Luật cả đội gục thì chơi lại từ đầu khu vực. Nút chơi lại từ đầu vẫn còn cho ai muốn.
- Việc cứu đồng đội tốn Medkit.
- Mức chán thứ ba của khán giả.

### Cách sử dụng
- Máu thấp: lùi ra chỗ thoáng rồi giữ F. Đồng đội gục: tới gần, đứng yên giữ E.
- Thua: host bấm **Chơi lại tầng**. File lưu và tiến trình của bản 1.1.1 dùng tiếp được.
- Cả nhóm phải cùng bản 1.1.2.

## 1.1.1 (2026-12-27): Kịch bản 1.5, cảnh Boss xuất hiện, mở tầng có dừng trận, khung thoại góc trái

### Thêm
- **Cảnh Boss xuất hiện:** đèn tắt dần theo tiếng chân, zombie bỏ chạy, cửa lò nổ tung, The Furnace Warden bước ra, thang máy đóng sập. Lần đầu khoảng 1 phút 15 giây nếu không bấm gì, gặp lại thì còn khoảng 15 giây.
- **Mister V mở tầng** (tầng 1 tới 4): trận dừng hẳn để đọc nhiệm vụ. Từ lần sau chỉ còn một câu.
- **18 tranh mới** cho hồi ức và manh mối: xe bánh, quán rượu, hồ sơ "Hủy/Giữ", nhà kho, bà của Kenza, mảnh giáp 08, vết khắc trên tường, phòng theo dõi, "NHÓM 04".
- **Lời chỉ dẫn lần đầu:** nhặt tài liệu, mở két, nhặt mẫu vật thì nhân vật nói dùng để làm gì. Màn hình ghi thêm bản vẽ và RP dùng ở đâu.
- Cửa lò ở tầng 5, tiếng thở, bút tích chữ nghiêng trên bốn tài liệu.

### Sửa
- **Lời thoại theo kịch bản 1.5** của tác giả: 374 câu, hồi ức kể chậm và liền mạch hơn, manh mối do bốn nhân vật tự nhận ra.
- **Chuyển tranh không còn lộ phòng nghỉ phía sau.** Tranh mới hiện dần trên tranh cũ.
- **Khung chữ không che tranh.** Tranh nằm trên, chữ nằm ở dải bên dưới.
- **Két mở được sau khi xong tầng,** cho tới lúc thang máy chạy. Renna nhắc nếu còn quên, có mũi tên chỉ đường.
- **Thoại trong trận nằm trong một khung ở góc trái,** mỗi lần một câu. Câu gục và cứu nhau được nói trước.
- Tầng 5: cả đội đứng ngay ngoài cửa thang máy khi bắt đầu.
- Cảnh truyện được chiếu lại từ đầu một lần vì lời đã viết lại. Bản vẽ, RP và nâng cấp giữ nguyên.

### Xóa
- Bong bóng trên đầu nhân vật, khung bộ đàm và khung Mister V giữa màn hình.
- Lời nhắc của Mister V trong phòng nghỉ, hai lời dẫn cũ trước trận Boss, các manh mối do tổ chức tự để lộ.

### Cách sử dụng
- Vào tầng: đọc xong bấm Enter để bắt đầu. Cảnh Boss tự chạy, Enter để nhanh hơn, giữ Enter để bỏ qua.
- Cả nhóm phải cùng bản 1.1.1.
- Xem lại các cảnh đã gặp: menu, nút **Cốt truyện**.

## 1.1.0 (2026-12-26): Cốt truyện Region 1: mở đầu năm 3067, hồi ức bốn nhân vật, thoại trong trận, Mister V và The Furnace Warden

### Thêm
- **Cảnh mở đầu** 4 đoạn: thế giới năm 3067, phòng tập kết, Mister V, viên thuốc. 25 tranh nền pixel.
- **Cảnh phòng nghỉ** trước mỗi tầng, mỗi phòng một hồi ức: Fort, Bucker, Renna, Kenza.
- **Nói chuyện trong thang máy** sau tầng 1 tới 4, hai lời dẫn trước trận Boss và đoạn kết sau Boss.
- **Thoại trong trận** không dừng trò chơi: bong bóng cho nhân vật có mặt, bộ đàm cho người ở lối bên kia, khung riêng cho Mister V. 102 câu theo từng tình huống: còi hú, linh kiện, van, móc xích, gục, cứu nhau, sắp hết đạn.
- **4 tài liệu** nhặt ở tầng 1 tới 4 giờ có nội dung, đọc ở phòng nghỉ kế tiếp.
- **Chân dung** mới cho 5 nhân vật, mỗi người 3 vẻ mặt.
- Nút **Cốt truyện** ở menu để xem lại cảnh đã gặp.
- Cài đặt **Cảnh truyện**: chỉ lần đầu, hoặc mỗi lần chơi.
- 50 bài kiểm tra mới (`tests/story.tscn`), kịch bản `design/1.1-kich-ban-region-1.docx`, công cụ sinh lời thoại và tranh trong `tools/story/`.

### Sửa
- **MC là Mister V** thay cho Maestro Velvet. Mister V không còn chỉ cách làm: **Kenza suy luận**, và dòng mục tiêu chỉ ghi rõ cách làm sau khi anh nói.
- **Boss tên The Furnace Warden**, thân đỏ như than, ống dẫn chất lỏng đen trên lưng. Cơ chế và chỉ số giữ nguyên.
- Tên quái theo kịch bản: Kẻ Bọc Giáp (trước là Kẻ bọc thép), Kẻ Vồ, Kẻ Tha Đồ, Kẻ Nhả Tơ.
- File tiến trình ghi thêm cảnh đã xem. File của bản 1.0 vẫn đọc được, lần chơi mới đầu tiên sẽ chiếu mở đầu.

### Xóa
- Toàn bộ lời thoại cũ của Maestro Velvet, `scripts/mc.gd` và `velvet.png`.

### Cách sử dụng
- Enter, Space hoặc chuột trái: sang câu. Giữ Enter: bỏ qua. Chơi nhóm cần quá nửa đội.
- Cả nhóm phải cùng bản 1.1.0.
- Muốn sửa lời: sửa file Word trong `design`, rồi chạy `python3 tools/story/lines.py design/1.1-kich-ban-region-1.docx`.

## 1.0.0 (2026-12-26): Tiến trình lâu dài: bản vẽ, nghiên cứu, nâng cấp nhân vật, phần thưởng sau Boss

### Thêm
- **Bản vẽ.** 7 công thức phải tìm mới chế được: Shotgun, Tiểu liên, Súng ngắm, Mìn, Giáp nặng, Balo cấp 2 và 3. Lần đầu chơi, cả đội chọn miễn phí một khẩu súng.
- **Két khóa** ở tầng 1 tới 4: đứng yên giữ E để mở, tiếng khoan kéo zombie tới. Mỗi tầng giữ những bản vẽ nhất định.
- **Điểm nghiên cứu (RP)** từ xong tầng, tài liệu giấu trong tầng, mẫu vật của tinh anh và Boss. Dùng để mua bản vẽ còn thiếu và 3 nhánh nghiên cứu: Vũ khí, Sinh tồn, Kỹ thuật.
- **Nâng cấp nhân vật:** 4 nâng cấp chung và 2 nâng cấp riêng cho kỹ năng của mỗi người, tối đa 10 điểm, chia lại miễn phí ở phòng nghỉ.
- **Phần thưởng sau Boss:** bảng thống kê có thêm thời gian và điểm đóng góp, mỗi người chọn 1 trong 3 phần thưởng. TF còn dư đổi sang RP, tối đa 20 RP.
- **Giữ tiến trình khi chơi lại,** kể cả khi cả đội gục. Chơi một mình và chơi nhóm có tiến trình riêng, file có bản dự phòng.
- Hai trang mới trong xưởng: Nghiên cứu và Nhân vật.
- Nút **Mở hết công thức** để thử nghiệm và nút **Xóa tiến trình** ở menu, phòng chờ.
- 83 bài kiểm tra mới, bản thiết kế `design/1.0-tien-trinh.md`.

### Sửa
- **Chơi một mình nhiều tiền hơn 60%:** nhiều zombie được trả tiền hơn ở mỗi tầng (tầng 1 khoảng 150 PC, trước khoảng 100).
- **Chơi một mình nhiều nguyên liệu hơn:** zombie rơi tối đa 9 đống mỗi tầng (trước 6), 3 thùng đồ (trước 2).
- Thùng đồ luôn có ít nhất một đống sắt vụn.
- **Cú lao của Boss** ở giai đoạn 2 và 3 bám theo hướng bạn chạy, nháy trắng rồi khóa hướng. Giai đoạn 1 vẫn lao thẳng để dụ vào cột điện. Các đòn khác giữ nguyên.
- Đội 3 và 4 người: máu Boss giảm khoảng 8% và 12%, vì lần đầu chơi đội không còn đủ mọi loại súng.
- Đội 3 người: máy dập chỉ cần nghiền Kẻ bọc thép đỏ 2 lần (trước 3).
- Menu chính và phòng chờ gọn lại để đủ chỗ cho dòng tiến trình.

### Xóa
- Không còn mở sẵn mọi công thức như bản 0.9. Muốn vậy thì bật "Mở hết công thức".

### Cách sử dụng
- Giải nén vào một thư mục mới. Góc phải dưới phải ghi "Phiên bản 1.0.0".
- Ở phòng nghỉ đầu tiên: bấm B, chọn trang **Nghiên cứu**, bỏ phiếu chọn khẩu súng miễn phí.
- Trong tầng: tìm két có ánh sáng xanh và mở **trước khi xong tầng**. Đi ngang tập tài liệu để nhặt.
- Trang có dấu (!) là còn điểm hoặc lựa chọn chưa dùng.

### Lưu ý
- Cả nhóm cần cùng bản 1.0.0. File lưu cũ vẫn chơi tiếp được, súng đang có vẫn giữ.
- Nội dung chữ trong tài liệu chưa có, chờ cốt truyện.
- Chưa thử trên máy Windows thật, qua Radmin VPN thật, và ở mức Khó, Ác mộng.

## 0.9.1 (2026-12-26): Tinh anh biết đón đầu, giảm lạm phát súng, MC tăng áp lực

### Thêm
- **Tinh anh ngắm theo hướng bạn chạy.** Vệt báo bám theo bạn rồi nháy trắng và khóa lại ở 0,3 giây cuối: lúc đó mới đổi hướng hoặc lăn. Có lúc nó đón đầu, có lúc nhắm thẳng.
- **Ba chiêu mới của tinh anh:** đá hậu khi bạn bám sát lưng quá 1 giây, giả đòn rồi mới đập, đập xong quét luôn một vòng. Lúc giơ tay đập nó còn dấn tới.
- **MC tăng áp lực.** Cứ 30 giây mà đội gần như không mất máu thì thêm zombie, tối đa 3 mức mỗi tầng, mỗi mức thưởng 6 TF. Đội gặp khó thì giữ nguyên, không giảm. MC xét máu đã mất nên giữ máu thấp không có tác dụng.
- **Kẻ mặc giáp vụn:** mỗi viên đạn trúng nó bị trừ 8 sát thương, nên Shotgun và Tiểu liên rất yếu trước nó. Súng trường, súng ngắm, lựu đạn, bẫy và mìn vẫn tốt.
- **Zombie quấy nhiễu** khi bạn gạt cầu dao, hàn, vặn van, nối dây. Có mũi tên vàng báo trước 1 giây. Bỏ dở thì tiến độ còn nguyên. Loại này không cho tiền.
- Người chơi máy trình độ khá để đo độ khó (`--skilled`), 38 bài kiểm tra mới, bản thiết kế `design/0.9.1-ap-luc.md`.

### Sửa
- **Shotgun:** băng 5 viên (trước 8), dự trữ 25 (trước 48), nạp từng viên, càng xa càng yếu, chỉ gây 60% sát thương lên giáp.
- **Súng ngắm:** dự trữ 15 (trước 30), yếu dần sau mỗi con xuyên qua.
- Đổi súng mất 0,5 giây (trước 0,28).
- **Chế tạo đắt hơn.** Phòng nghỉ đầu không còn đủ đồ chế súng. Mỗi phòng nghỉ chỉ chế được 2 gói đạn, mỗi gói ít viên hơn.
- **Máu tinh anh** 2200, 4200, 7000, 10500 theo số người (trước 1500, 3200, 5000, 7000). Con ra cùng Boss khi chơi một mình có 1210 máu (trước 450). Nó xoay người nhanh hơn, khi chơi một mình thì gần gấp đôi.
- **Lăn** ngắn hơn (55 px, trước 66), chỉ không trúng đòn ở 2/3 đầu, lăn liên tiếp tốn thêm 50% thể lực. Renna không bị tốn thêm.
- **Chơi một mình:** cầu dao 4,5 giây (trước 2,6), hàn 5 giây (trước 3), van 4 giây (trước 3), nối 6 dây (trước 4).
- **Đội 3 và 4 người** gặp nhiều zombie hơn, Boss nhiều máu hơn. Tiền mỗi con giảm tương ứng.
- Máy phát điện khi chơi một mình chịu ít sát thương hơn, để bù cho zombie đông hơn.
- Vệt báo đòn tự phát sáng, thấy rõ ở tầng hầm tối.

### Xóa
- Shotgun không còn xuyên zombie.

### Cách sử dụng
- Giải nén vào một thư mục mới. Mở game, góc phải dưới phải ghi "Phiên bản 0.9.1".
- Gặp tinh anh: chờ vệt báo nháy trắng rồi mới né. Né sớm thì nó chỉnh hướng theo.
- Đang làm nhiệm vụ mà thấy mũi tên vàng: bỏ tay ra, bắn hết rồi làm tiếp.
- Góc trái trên có ô "Áp lực" cho biết MC đã tăng mấy mức.

### Lưu ý
- Cả nhóm cần cùng bản 0.9.1. File lưu cũ vẫn dùng được.
- Chưa thử trên máy Windows thật, qua Radmin VPN thật, và ở mức Khó, Ác mộng.

## 0.9.0 (2026-12-25): Ba súng mới, nguyên liệu, túi đồ, chế tạo và kho chung

### Thêm
- **Ba súng mới, mỗi người mang 2 khẩu.** Mỗi loại có đạn riêng.
  - Shotgun: 8 viên một phát, đẩy lùi cả đám, hất Kẻ vồ khỏi người đang bị đè. Tầm ngắn.
  - Tiểu liên: bắn rất nhanh, gần như không bị chậm khi vừa chạy vừa bắn. Yếu trước Kẻ bọc thép và Boss.
  - Súng ngắm: xuyên 3 zombie, mạnh gấp đôi vào lưng Kẻ bọc thép và lõi Boss. Bắn chậm.
- **Nguyên liệu:** sắt vụn, linh kiện điện, hóa chất. Rơi từ zombie (có giới hạn mỗi tầng), Kẻ bọc thép và **thùng đồ** mới đặt rải rác ở tầng 1 tới 4.
- **Túi đồ 25 ô**, balo 3 cấp lên 30, 35, 40 ô.
- **Trọng lượng:** mang quá nửa sức thì chậm dần, quá tải thì rất chậm và không lăn được. Fort mang được nhiều nhất, Renna ít nhất.
- **Bàn chế tạo ở phòng nghỉ:** 4 súng, 4 loại đạn, bẫy gai, mìn, giáp nặng, balo. Mở sẵn mọi công thức để thử.
- **Bẫy gai và mìn**, nhân vật nào cũng đặt được, tối đa 3 cái cùng lúc.
- **Kho chung 20 ô** cho cả đội, nâng bằng phiếu TF lên 30, 45, 60 ô.
- Đưa đồ cho đồng đội, rã lấy nguyên liệu, bán, vứt.
- Phím mới, đổi được trong Cài đặt: 1 và 2 đổi súng (hoặc lăn chuột), 3 bẫy gai, 4 mìn, Tab túi đồ.
- Bản thiết kế `design/0.9-sung-tui-do-che-tao.md` và 125 bài kiểm tra mới.

### Sửa
- **Xưởng thành một bảng 4 trang:** Mua bán và bỏ phiếu, Chế tạo, Túi đồ, Kho chung.
- **Qua tầng không còn nạp đầy đạn** mà bù tới 60% dự trữ cho hai khẩu đang mang.
- Hộp đạn cho súng trường 60 viên (trước là 45), khẩu còn lại được một nửa mức của nó.
- Medkit và lựu đạn giờ chiếm ô và có trọng lượng.
- Áo giáp nhặt hoặc mua khi đang mặc giáp nặng thì vá thêm 50, không thay giáp.
- Kenza mua và chế tạo rẻ hơn 20% (trước là 15%), rã đồ được 60% nguyên liệu thay vì 40%.
- Số đạn dự trữ do máy host giữ, nên rớt mạng rồi vào lại không bị lệch.

### Xóa
- Ô đạn dự trữ cũ của riêng súng trường, thay bằng đạn trong túi đồ.

### Cách sử dụng
- Giải nén vào một thư mục mới. Mở game, góc phải dưới phải ghi "Phiên bản 0.9.0".
- Ở phòng nghỉ đầu tiên, tới bàn chế tạo bấm E: tiền và nguyên liệu có sẵn đủ chế một khẩu Shotgun hoặc Tiểu liên.
- Trong trận bấm 1, 2 hoặc lăn chuột để đổi súng, tới thùng đồ màu xanh bấm E để mở.
- Tab mở túi đồ bất cứ lúc nào. Trận không dừng lại.

### Lưu ý
- Cả nhóm cần cùng bản 0.9.0. File lưu của bản cũ vẫn mở được, giữ nguyên súng trường, đạn, Medkit, lựu đạn, và được tặng số nguyên liệu ban đầu.
- Chưa thử trên máy Windows thật và qua Radmin VPN thật.

## 0.8.1 (2026-12-25): Vá lỗi Boss kẹt khi hóa điên, hiện số phiên bản

### Thêm
- Số phiên bản ở góc phải dưới màn hình chính và góc trái trên trong trận, để biết ngay đang chạy bản nào.
- 3 bài kiểm tra cho lỗi Boss kẹt.

### Sửa
- **Boss hóa điên không còn húc liên tục vào một chỗ.** Đâm phải vật cản thì hết chuỗi lao, choáng xong nó đi bộ vòng qua.
- **Boss hóa điên không lao vào cột điện chắn giữa đường** mà đi vòng. Giai đoạn 1 và 2 giữ nguyên, vẫn dụ được nó vào cột.

### Xóa
- Không có.

### Cách sử dụng
- Giải nén vào một thư mục mới và xóa thư mục bản cũ. Mở game, góc phải dưới phải ghi "Phiên bản 0.8.1".

### Lưu ý
- Cả nhóm cần cùng bản 0.8.1. File lưu cũ vẫn dùng được.

## 0.8.0 (2026-12-25): Tinh anh có kỹ năng, Boss có đòn mới, bốn tầng áp lực hơn

### Thêm
- **Kẻ bọc thép có 4 kỹ năng mới:**
  - Móc xích: kéo người đứng xa về chân nó rồi đập. Đồng đội bắn đứt dây xích để cứu, hoặc tự bấm E liên tục.
  - Gầm thúc quân: zombie quanh đó chạy nhanh hơn 6 giây. Bắn đủ vào lưng lúc nó gầm thì ngắt được và nó choáng.
  - Quét ngược: ăn nhiều đạn vào lưng thì quay lại quét một vòng.
  - Nổi điên khi còn 40% máu: vỡ giáp, nhanh hơn, lao hai lần liên tiếp. Con giáp đỏ thì vẫn còn giáp.
- **Boss có 5 đòn mới:** nhảy bổ vào người đứng xa nhất, sóng xung kích (từ giai đoạn 2), lao đón đầu (từ giai đoạn 2), chuỗi 3 cú đập rồi mệt 2 giây (giai đoạn 3), vệt lửa 5 giây sau cú lao (giai đoạn 3).
- **Tầng 2:** Kẻ tha đồ chạy ngoằn ngoèo và chui ống thông gió 2 lần trước khi chết. Ống nó sắp ló ra thì nháy đèn.
- **Tầng 3:** đội từ 3 người, lần quá tải cuối sáng hai van cùng lúc.
- **Tầng 4:** mã cổng ghi trên mảnh giấy ở chỗ ngẫu nhiên, lóe sáng khi đèn pin quét qua. Từ 2 người thì xé làm hai nửa ở hai phòng, ai đọc thì chỉ người đó thấy số.
- Đạn tiếp tế rơi ra khi Kẻ bọc thép xuất hiện.
- Bản thiết kế `design/0.8-ky-nang-va-ap-luc.md`, thêm 56 bài kiểm tra.

### Sửa
- **Máu Kẻ bọc thép** tăng khoảng 3 tới 4 lần: 1500, 3200, 5000 và 7000 theo số người. Con ra cùng Boss ít máu hơn. Con giáp đỏ cần nhiều đạn hơn mới khuỵu.
- **Tầng 1** đông zombie hơn, nhất là khi chơi một mình. Lúc chờ thang máy, zombie tới từ hai phía và có Kẻ vồ.
- **Bánh răng ở tầng 2** phải giữ E và đi theo để gỡ, không chụp bằng một lần bấm nữa. Nó trôi nhanh hơn và máy dập giáng dày hơn.
- **Sửa máy phát điện:** mỗi lúc chỉ một người sửa được, và sửa chậm hơn.
- **Quá tải ở tầng 3** nhiều lần hơn khi có từ 2 người.
- **Khởi động trạm ở tầng 4:** zombie ùa ra thành 3 đợt, mỗi đợt một hướng. Chơi một mình thì chờ 15 giây thay vì 10 giây.
- Chơi một mình được thêm 1 Medkit mỗi khi Boss sang giai đoạn mới, và Boss ít máu hơn một chút.

### Xóa
- Máy phát điện tự hồi 35% máu giữa hai đợt.
- Màn hình hiện mã ở phòng góc dưới bên trái của tầng 4.

### Cách sử dụng
- **Giữ E** khi đứng cạnh bánh răng và đi theo nó. **Bấm E liên tục** khi bị móc xích.
- Tầng 4: chiếu đèn pin quanh các phòng để tìm giấy, rồi đọc số cho nhau nghe.
- Chi tiết từng tầng và từng đòn: xem `HUONG_DAN.md`.

### Lưu ý
- Không chơi chung được với bản 0.7. Cả nhóm cần cập nhật. File lưu cũ vẫn dùng được.

## 0.7.0 (2026-12-25): Phối hợp, một người làm thì cả đội phải bắn

### Thêm
- **Luật phối hợp ở mọi tầng.** Người đang làm nhiệm vụ có biểu tượng trên đầu và bị zombie nhắm tới. Đàn zombie kéo tới đúng lúc có người làm. Hạ zombie ở gần người đó được cộng điểm đóng góp.
- **Tầng 2, ba linh kiện với ba cách lấy**, thứ tự xáo mỗi ván, mỗi lần chỉ ra một món:
  - Lõi điện: hai người giữ hai cần gạt cùng lúc 3 giây để mở lồng.
  - Bánh răng: chụp trên băng chuyền trước khi máy dập nghiền mất.
  - Bảng mạch: hạ **Kẻ tha đồ** đang ôm nó chạy trốn.
- **Ném linh kiện** cho đồng đội bằng phím E.
- **Hàn** sau mỗi bước ghép: đứng yên giữ E, mỗi bước kéo một đàn tới.
- **Kẻ bọc thép đỏ** ở tầng 2: súng không làm nó mất máu, chỉ máy dập mới giết được. Bắn đủ vào lưng thì nó khuỵu 2,4 giây để cả đội canh máy dập.
- **Tầng 3, bốn van xả áp** ở bốn góc: máy quá tải thì một van sáng lên, một người chạy tới vặn, cả đội che. Quãng nghỉ giữa hai đợt có tiếp tế.
- **Tầng 4, trạm điện phải khởi động** khoảng 20 giây và chỉ chạy khi có người đứng trong vòng sáng.
- **Kẻ nhả tơ:** bắn tơ làm chậm và cấm lăn 3 giây.
- **Boss:** một Kẻ bọc thép ra ở đầu giai đoạn 2. Nó không lao cùng lúc với Boss, và container thả trúng thì nó mất nửa máu.
- Bản thiết kế `design/0.7-phoi-hop.md`, thêm lời dẫn mới của Maestro Velvet.

### Sửa
- **Lỗi còi hú ở cầu dao cuối cùng của tầng 1** bị đợt chờ thang máy đè mất. Nay còi có 10 giây riêng rồi thang máy mới bắt đầu đếm 30 giây.
- **Mang linh kiện khó hơn:** đi chậm, không bắn, không lăn, bị zombie nhắm tới. Bù lại, nhận ít hơn 30% sát thương và Kẻ vồ không nhắm tới.
- **Tầng 3:** ba đợt có giờ riêng 40, 50 và 60 giây, nghỉ 10 giây giữa hai đợt. Quá tải 1, 1 và 2 lần.
- **Tầng 4:** đàn zombie đông hơn hẳn, trạm thứ hai gọi thêm Kẻ bọc thép.
- **Chơi một mình** được cân lại: tầng 1 tới 4 đông zombie hơn trước, đổi lại cần gạt tự gài 9 giây và ít zombie đặc biệt hơn.
- **Bản chạy thử nhanh `--speed`** nay giữ đúng bước mô phỏng 1/60 giây. Trước đây đạn nhảy qua zombie đứng sát nên số đo độ khó khi chơi đơn bị sai.

### Xóa
- Ba thùng linh kiện để sẵn ở tầng 2.
- Xả áp bằng cách sửa máy ở tầng 3, thay bằng bốn van.
- Việc máy dập trừ máu Kẻ bọc thép theo số máu cố định, thay bằng số lần nghiền.

### Cách sử dụng
- Bấm **E** để chụp bánh răng, nhặt linh kiện, ném cho đồng đội theo hướng chuột. Đứng ở bàn máy thì E là đặt xuống.
- Giữ **E** để giữ cần gạt, hàn và vặn van.
- Chi tiết từng tầng: xem `HUONG_DAN.md`.

### Lưu ý
- Không chơi chung được với bản 0.6. Cả nhóm cần cập nhật. File lưu cũ vẫn dùng được.
- Các đòn mới của Boss (nhảy bổ, lao đón đầu, sóng xung kích, chuỗi 3 đòn, vùng lửa) dời sang bản 0.8.

## 0.6.0 (2026-12-24): Maestro Velvet, nhiệm vụ từng tầng, zombie mới và độ khó

### Thêm
- **Maestro Velvet, MC của đấu trường.** Khung thoại có chân dung, chữ chạy dần, từ quan trọng được tô màu.
  - Ở phòng nghỉ: chỉ cách chơi tầng tiếp theo. Bấm Enter để qua câu.
  - Trong trận: báo còi hú, quá tải, Kẻ bọc thép sắp tới. Không dừng trận, có thể tắt trong Cài đặt.
- **3 zombie mới:**
  - **Kẻ phun axit:** bắn từ xa, để lại vũng axit 4 giây.
  - **Kẻ vồ:** chồm tới đè một người. Đồng đội bắn cứu, hoặc bấm E liên tục để thoát.
  - **Kẻ bọc thép (tinh anh):** mặt trước chặn đạn, phải bắn vào lưng. Lao xong thì bị choáng.
- **Tầng 1:** một trong 3 cầu dao (ngẫu nhiên) hú còi gọi cả đàn. Bật đủ 3 thì cầm cự 30 giây chờ thang máy. Vài container bật cửa phục kích.
- **Tầng 2:** mang 3 linh kiện về bàn máy, chơi mini game ghép, rồi nghiền Kẻ bọc thép bằng máy dập để lấy thẻ thang máy. Băng chuyền đổi chiều, máy dập nhỏ giáng xuống định kỳ.
- **Tầng 3:** 3 đợt tăng dần, giữa trận máy quá tải phải sửa để xả áp, cuối trận Kẻ bọc thép cùng một đàn dồn vào máy.
- **Tầng 4:** đọc mã ở màn hình, nhập ở cổng, nối dây 2 trạm điện. Mỗi trạm bật lên kéo một đàn tới.
- **3 mini game mới:** ghép linh kiện, nhập mã, nối dây (có cả màu và hình).
- **Bỏ phiếu độ khó** Thường, Khó, Ác mộng ở phòng chờ. Khó hơn thì tiền nhiều hơn (x1,2 và x1,35) và phòng nghỉ có thêm 1 hoặc 2 món.
- Kiểm tra tự động `tests/missions.tscn`, bản thiết kế `design/0.6-nhiem-vu-va-mc.md`.

### Sửa
- **Khó hơn hẳn bản 0.5 ở mọi tầng:** zombie đông hơn, nhanh hơn, đánh nhanh hơn. Zombie nhanh nay chạy nhanh hơn hầu hết người chơi.
- **Boss ra đòn dày hơn:** đi và lao nhanh hơn, nghỉ giữa các đòn ngắn hơn, giai đoạn 3 lao 3 lần liên tiếp.
- **Chống lạm phát:** mỗi tầng chỉ trả tiền cho một số zombie cố định, câu giờ không kiếm thêm được.
- File lưu ghi thêm độ khó. File lưu của các bản trước vẫn dùng được, tính là mức Thường.

### Xóa
- Nhiệm vụ "diệt hết zombie" ở tầng 1, 2 và 4.

### Lưu ý
- Không chơi chung được với bản 0.5. Cả nhóm cần cập nhật.
- Các đòn mới của Boss (nhảy bổ, sóng xung kích, vùng lửa) sẽ có ở bản 0.7.

## 0.5.0 (2026-12-24): Năm tầng, thang máy và Boss 3 giai đoạn

### Thêm
- **Region 1 chia thành 5 tầng**, mỗi tầng một địa hình: Kho hàng, Dây chuyền, Phòng máy, Tầng hầm, Trạm biến áp.
  - Kho hàng: lối hẹp giữa các dãy container, diệt zombie và bật 3 cầu dao.
  - Dây chuyền: băng chuyền đẩy cả người lẫn zombie.
  - Tầng hầm: tối, chỉ có đèn pin của người chơi, mắt zombie phát sáng.
- **Phòng nghỉ giữa các tầng, không tính giờ**, có bàn chế tạo và bàn nâng cấp. Phòng nghỉ đầu tiên cho sẵn mỗi người 60 PC.
- **Thang máy:** chạy khi mọi người đều đứng vào. Có người mất kết nối thì đợi họ vào lại.
- **Boss 3 giai đoạn**, súng không phá được giáp:
  1. Dụ Boss lao vào 2 cột điện để vỡ giáp, lộ lõi 12 giây. Canh kim ở hộp điện hồi 2 cột đúng một lần để làm lại lần nữa.
  2. Dụ Boss vào ô đánh dấu rồi thả container, trúng 2 lần thì giáp bể hẳn.
  3. Boss hóa điên, lộ lõi đến hết trận. Boss còn càng nhiều máu thì càng dữ.
  - Boss ưu tiên lao vào người đứng sau cột điện, và đi về phía người đứng ở cần kéo, nên cả đội chủ động dụ được nó.
  - Đội 3 hoặc 4 người được tiếp tế 1 Medkit mỗi khi Boss sang giai đoạn mới.
- **Mini game canh kim** ở hộp điện: 3 lần trúng, chơi một mình chỉ cần 1 lần.
- **Mini game giữ áp suất** khi sửa máy phát điện, chỉ có khi từ 2 người. Giữ đủ 4 giây ở vùng xanh thì máy được hồi thêm.
- Hình cầu dao, cột điện, hộp điện, cần cẩu, bàn chế tạo, băng chuyền, đèn pin; 2 âm thanh mới.
- `design/0.5-tang-va-boss.md`: bản thiết kế tầng và bảng chuyển trạng thái của Boss.

### Sửa
- **Phòng thủ máy phát điện** nay chỉ ở tầng 3 và khó hơn bản 0.4 khi ít người: nhiều zombie hơn, nhiều zombie nổ hơn, máy yếu hơn.
- **Máy phát điện bị phá** thì về phòng nghỉ trước đó, tiền đã tiêu được hoàn lại để mua cách khác.
- Lưu game khi xong tầng và khi bước vào phòng nghỉ. File lưu của bản 0.3 và 0.4 vẫn dùng được.
- Xong tầng thì không ai mất máu nữa, người đang gục hoặc bị loại đứng dậy với 30 HP.
- Đòn đập đất của Boss báo trước 1 giây (trước là 0,8 giây).
- Khiên của Fort vẫn chặn được cú lao và làm Boss choáng, nhưng không làm hỏng giáp.
- Bản đồ của tầng cũ được giải phóng khỏi bộ nhớ khi sang tầng mới.

### Xóa
- Đếm ngược 40 giây ở khu nghỉ và nút Sẵn sàng, thay bằng thang máy.
- Giáp Boss tính bằng máu, và việc Boss mất giáp khi đâm vào tường.
- Round phòng thủ thứ hai (Round 4 cũ), nay là Tầng hầm.

### Lưu ý
- Không chơi chung được với bản 0.4. Cả nhóm cần cập nhật.
- Tầng 2 và tầng 4 tạm là diệt zombie. Nhiệm vụ riêng (mật mã, nối dây, mang linh kiện) sẽ có ở bản 0.6.

## 0.4.0 (2026-12-24): Boss, tiền và xưởng, dễ hơn khi chơi một mình

### Thêm
- **Boss Mutated Brute** ở Round 5, thay cho Round tiêu diệt cuối.
  - Có giáp che lõi: phá giáp thì Boss choáng và lộ lõi 7 giây, lúc đó mới mất HP. Hết giờ thì giáp mọc lại và Boss gọi thêm zombie.
  - 3 giai đoạn, càng ít HP càng nhanh. Đòn đánh: đập đất, lao tới, ném đá. Đòn nào cũng có vùng đỏ báo trước.
  - Dụ Boss lao vào tường thì nó choáng và mất giáp. Khiên của Fort chặn được cú lao và làm Boss mất nửa giáp.
- **Tiền PC và quỹ TF:** hạ zombie thì cả đội nhận PC như nhau, cuối Round có thưởng riêng theo đóng góp (tối đa 40 PC). Qua Round thì đội nhận TF.
- **Xưởng ở khu nghỉ (phím B):**
  - Dùng PC mua Medkit, áo giáp, lựu đạn. Kenza trả ít hơn 15%.
  - Dùng TF nâng cấp súng cả đội, máy phát điện, túi cứu thương. Phải bỏ phiếu: 4 người cần 3 phiếu, 3 hoặc 2 người cần 2 phiếu.
  - Cả đội bấm Sẵn sàng thì vào Round ngay.
- **Lựu đạn (phím G)** ném tới chỗ con trỏ chuột, không làm hỏng khiên và máy phát điện.
- **Áo giáp** đỡ thay 50 sát thương.
- **Tiếp tế đạn:** khi có người sắp hết đạn trong Round, 2 hộp đạn xuất hiện ở giữa sân.
- Hình Boss, biểu tượng xưởng, 9 âm thanh mới, kiểm tra tự động `tests/boss.tscn`.

### Sửa
- **Round phòng thủ dễ hơn khi ít người.** Chơi một mình: khoảng 1/4 số zombie so với đội 4 người, ít zombie nổ hơn, giữ máy ngắn hơn 25%, máy chịu nửa sát thương và sửa nhanh hơn 70%.
- Khu nghỉ dài 40 giây để kịp mua đồ.
- File lưu ghi thêm tiền, đồ và nâng cấp. File lưu của bản 0.3 vẫn dùng được.
- `project.godot` được lưu theo đúng thứ tự của Godot, để Pull không bị báo trùng thay đổi.

### Xóa
- Round 5 không còn là Round tiêu diệt.

### Lưu ý
- Không chơi chung được với bản 0.3. Cả nhóm cần cập nhật.

## 0.3.0 (2026-12-24): Round phòng thủ, Phoenix Core và file lưu

### Thêm
- **Round phòng thủ** (Round 2 và Round 4): giữ máy phát điện giữa sân trong 60 và 80 giây.
  - Một phần zombie nhắm vào máy, zombie nổ luôn nhắm vào máy. Đứng sát thì chúng bỏ máy để đánh bạn.
  - Giữ E cạnh máy để sửa. Kenza sửa nhanh hơn 80%.
  - Giữ đủ giờ thì máy phóng điện quét sạch zombie.
  - Máy bị phá thì chỉ chơi lại Round đó, HP, đạn và Medkit trở về như trước Round.
- **Phoenix Core:** 1 viên mỗi Region, xuất hiện ở khu nghỉ sau Round 3, giữ E để nhận.
  - Hết giờ chờ cứu thì tự đứng dậy với 35% HP. Cả đội cùng gục thì kích hoạt ngay.
  - Đã dùng là mất, kể cả khi chơi lại Round hoặc chơi tiếp từ file lưu.
- **File lưu của host:** lưu khi vào khu nghỉ và khi bắt đầu Round.
  - Phòng chờ có nút **Chơi tiếp Round ...**. Chơi đơn có file lưu riêng, nút nằm ở menu chính.
  - Ai vào lại cũng nhận đúng HP, đạn, Medkit và Phoenix Core của mình.
- Thanh máu máy phát điện, mũi tên chỉ về máy, còi báo khi máy sắp hỏng, 6 âm thanh mới.
- Kiểm tra tự động `tests/defend.tscn`.

### Sửa
- Zombie chọn lại mục tiêu sau mỗi đòn. Trước đây chúng có thể đánh mãi một mục tiêu dù có người đứng ngay cạnh.
- Đèn của 4 người đứng gần nhau không còn cộng dồn làm hình cháy trắng.
- Medkit ở khu nghỉ nằm phía dưới máy phát điện.
- Người chơi và zombie đi vòng qua máy phát điện, đạn vẫn bay qua.

### Xóa
- Round 2 và Round 4 không còn là Round tiêu diệt.

### Lưu ý
- Không chơi chung được với bản 0.2. Cả nhóm cần cập nhật.
- Cả đội gục hết hoặc thắng thì file lưu bị xóa. Bấm **Chơi mới từ đầu** cũng xóa trận đang lưu.

## 0.2.0 (2026-12-24): kỹ năng, zombie mới và bảng cài đặt

### Thêm
- **Kỹ năng cho cả 4 nhân vật** (phím Q), mỗi người thêm một nội tại:
  - Fort: dựng khiên chặn zombie, đồng đội bắn xuyên qua được. Bất khuất: còn dưới 35% HP thì 4 giây chỉ nhận nửa sát thương.
  - Kenza: đặt thiết bị, mang tối đa 2. Chọn trước trận: bẫy kẹp (làm chậm), mồi âm thanh (kéo zombie), bẫy xung điện (làm choáng).
  - Bucker: bắn trúng để đầy thanh cuồng nộ, kích hoạt thì bắn nhanh và mạnh hơn 6 giây, sau đó kiệt sức 4 giây.
  - Renna: chạy nhanh 5 giây, sau đó 4 giây nhận nhiều sát thương hơn. Phản xạ: né đúng lúc bị đánh thì hồi thể lực.
- **Chỉ số riêng từng nhân vật:** HP 140 / 100 / 110 / 80, tốc độ và thể lực cũng khác nhau.
- **2 loại zombie:** zombie nhanh từ Round 2, zombie nổ từ Round 3. Zombie nổ gây nổ dây chuyền, bắn chết từ xa thì làm hại cả bầy.
- **Bảng cài đặt**, mở từ menu chính hoặc Esc trong trận:
  - Âm thanh: tổng, nhạc nền, hiệu ứng.
  - Điều khiển: đổi 9 phím, gán trùng thì hai việc tự đổi phím cho nhau.
  - Hình ảnh: toàn màn hình, V-Sync, giới hạn FPS, độ sáng, cỡ chữ, rung màn hình.
  - Trợ giúp: cứu đồng đội bằng một lần bấm, màu và cỡ tâm ngắm.
- **Nhạc nền:** một bản yên tĩnh, một bản chiến đấu, tự chuyển theo Round.
- **Kiểm tra lệch phiên bản:** khác phiên bản hoặc khác `tuning.gd` với host thì báo rõ lý do, không cho vào phòng.
- Kiểm tra tự động cho kỹ năng, cài đặt và giao diện; thư mục `tools/` chứa mã tạo hình và âm thanh.

### Sửa
- Zombie biết đánh khiên và mồi, không chỉ đánh người.
- Thanh máu tính theo HP tối đa của từng nhân vật.
- Dòng hướng dẫn trong trận hiện đúng phím bạn đã đổi.
- Menu chính và phòng chờ gọn hơn, có mô tả kỹ năng.
- `tuning.gd`: chỉ số zombie đổi thành danh sách theo loại `[thường, nhanh, nổ]`.

### Xóa
- `HP_MAX`, `STAMINA_MAX` không còn dùng chung cho mọi nhân vật, thay bằng `CHAR_HP`, `CHAR_STAMINA`.
- Số phiên bản mạng `PROTO` và bước chào hỏi cũ trong `net.gd`, thay bằng `door.gd`.

### Lưu ý
- Không chơi chung được với bản 0.1. Cả nhóm cần cập nhật.
- Khi đánh trận online, mở menu không làm trận dừng lại.

## 0.1.0 (2026-12-24): mốc 1

- 4 người chơi chung qua IP (Radmin VPN), phòng chờ, tự vào lại khi rớt mạng, chơi đơn.
- Bắn, nạp đạn, né, Downed, cứu bằng Medkit, Eliminated, 5 Round và khu nghỉ.
