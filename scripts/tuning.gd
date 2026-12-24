class_name Tuning
## Mọi con số cân bằng nằm ở đây. Chỉnh xong chạy lại game là thấy.
## Cả nhóm phải dùng cùng một bản, vì host và máy khách cùng đọc file này.

# --- Người chơi ---
const SPEED := 92.0            # pixel/giây, nhân với CHAR_SPEED
const SPEED_SHOOTING := 0.72   # hệ số tốc độ khi đang bắn
const SPEED_CRAWL := 16.0      # tốc độ bò khi Downed
const STAMINA_REGEN := 24.0
const DODGE_COST := 34.0
const DODGE_TIME := 0.34
const DODGE_SPEED := 235.0
const HURT_GRACE := 0.3        # thời gian miễn đòn sau khi trúng đòn

# --- Súng ---
const MAG := 30
const RESERVE_MAX := 180
const RELOAD_TIME := 1.45
const FIRE_DELAY := 0.115
const BULLET_SPEED := 620.0
const BULLET_LIFE := 0.55
const BULLET_DMG := 24
const SPREAD := 0.035
const KNOCKBACK := 95.0

# --- Downed / Medkit ---
const BLEED := [30.0, 22.0, 15.0]  # thời gian chờ cứu ở lần gục 1, 2, 3 trở đi
const REVIVE_TIME := 3.0
const REVIVE_RANGE := 26.0
const REVIVE_HP := 35
const RETURN_HP := 30          # HP khi Eliminated trở lại ở Round sau
const MEDKIT_START := 1
const MEDKIT_MAX := 3

# --- Zombie: [thường, nhanh, nổ] ---
const Z_HP := [60, 36, 90]
const Z_SPEED_MIN := [40.0, 82.0, 32.0]
const Z_SPEED_MAX := [64.0, 96.0, 40.0]
const Z_DMG := [12, 8, 0]
const Z_WINDUP := [0.38, 0.28, 0.85]  # báo trước khi đánh hoặc nổ, là lúc để né
const Z_RECOVER := [0.55, 0.4, 0.1]
const Z_REACH := 21.0
const Z_MIX := [[0.0, 0.0], [0.2, 0.0], [0.2, 0.08], [0.25, 0.1], [0.3, 0.12]]  # tỷ lệ [nhanh, nổ] theo Round
const BOOM_RADIUS := 50.0
const BOOM_DMG_PLAYER := 38
const BOOM_DMG_ZOMBIE := 110
const BOOM_CHAIN := 0.14       # nổ dây chuyền sau bao lâu
const DROP_AMMO := 0.09
const DROP_MEDKIT := 0.006
const AMMO_PICKUP := 45
const LOW_AMMO := 24            # tổng đạn còn dưới mức này thì có tiếp tế ở giữa sân
const SUPPLY_CD := 10.0

# --- Round ---
const ROUNDS := 5
const ROUND_ZOMBIES := [30, 50, 75, 105, 140]  # tổng số khi đủ 4 người
const ROUND_ALIVE := [18, 32, 50, 75, 100]     # số zombie cùng lúc khi đủ 4 người
const PLAYER_FACTOR := [0.4, 0.6, 0.8, 1.0]    # 1, 2, 3, 4 người
const REST_TIME := 40.0        # cả đội bấm Sẵn sàng thì vào Round ngay
const RESUME_TIME := 10.0      # nghỉ trước khi chơi lại Round hoặc chơi tiếp từ file lưu
const REST_HEAL := 50

# --- Round phòng thủ máy phát điện ---
const DEFEND := [false, true, false, true, false]  # Round nào là phòng thủ; Round cuối luôn là Boss
const HOLD_TIME := [0, 60, 0, 80, 0]               # giữ máy bao nhiêu giây
const HOLD_ALIVE := [0, 30, 0, 60, 0]              # số zombie cùng lúc khi đủ 4 người
const HOLD_GAP := [0.0, 0.5, 0.0, 0.27, 0.0]       # giây giữa hai zombie khi đủ 4 người
const GEN_HP := 1000.0
const GEN_TAKEN := 0.5         # hệ số sát thương zombie thường và nhanh gây cho máy
const GEN_BOOM := 90.0         # mỗi vụ nổ cạnh máy
const GEN_SIEGE := [0.65, 0.15, 1.0]  # tỷ lệ từng loại zombie nhắm vào máy
const GEN_DISTRACT := 46.0     # người chơi đứng gần hơn mức này thì zombie bỏ máy để đánh người
# Theo số người chơi [1, 2, 3, 4]: ít người thì máy bị vây nhẹ hơn, dễ sửa hơn
const HOLD_K := [0.24, 0.52, 0.8, 1.0]         # số zombie và tốc độ xuất hiện
const HOLD_TIME_K := [0.75, 0.9, 1.0, 1.0]
const BOOM_K := [0.35, 0.7, 0.9, 1.0]          # tỷ lệ zombie nổ, áp dụng cho mọi Round
const BOOM_SIEGE_K := [0.45, 0.8, 1.0, 1.0]    # tỷ lệ zombie nổ nhắm vào máy
const GEN_TAKEN_K := [0.5, 0.75, 0.9, 1.0]     # sát thương máy phải nhận
const FIX_K := [1.7, 1.3, 1.0, 1.0]
const FIX_RATE := 26.0         # HP máy hồi mỗi giây khi có người sửa
const FIX_KENZA := 1.8         # Kenza sửa nhanh hơn
const LOST_TIME := 4.0

# --- Boss: Mutated Brute (số liệu cho 4 người, nhân với BOSS_FACTOR) ---
const BOSS_FACTOR := [0.19, 0.44, 0.73, 1.0]
const BOSS_START := Vector2(512, 62)
const BOSS_HP := 14800.0
const BOSS_ARMOR := 2950.0
const BOSS_OPEN := 7.0             # lộ lõi bao lâu trước khi giáp mọc lại
const BOSS_BREAK_DAZE := 2.6
const BOSS_SPEED := [44.0, 50.0, 57.0]
const BOSS_SUMMON := [7, 12, 14]   # số zombie gọi thêm theo giai đoạn
const BOSS_SLAM_AT := 48.0
const BOSS_SLAM_RADIUS := 62.0
const BOSS_SLAM_WARN := 0.8
const BOSS_SLAM_DMG := 28
const BOSS_SLAM_CD := 2.4
const BOSS_CHARGE_WARN := 0.95
const BOSS_CHARGE_SPEED := 320.0
const BOSS_CHARGE_TIME := 1.0
const BOSS_CHARGE_DMG := 26
const BOSS_CHARGE_CD := 8.0
const BOSS_CRASH_WALL := 0.25      # lao vào tường: mất bao nhiêu phần giáp
const BOSS_CRASH_SHIELD := 0.5     # lao vào khiên của Fort
const BOSS_ROCK_WARN := 1.15
const BOSS_ROCK_RADIUS := 30.0
const BOSS_ROCK_DMG := 18
const BOSS_ROCK_CD := 6.0
const BOSS_JOLT_CD := 9.0          # bẫy xung chỉ làm khựng Boss một lần mỗi 9 giây

# --- Tiền và xưởng ---
const PC_KILL := [5, 7, 9]                     # zombie thường, nhanh, nổ
const PC_SHARE := [1.0, 0.67, 0.5, 0.4]        # theo số người, để thu nhập mỗi người như nhau
const TF_ROUND := [40, 70, 60, 90, 0]
const BONUS_MAX := 40
const WORK_KILL := 0.4                         # điểm đóng góp, 1 điểm = 1 PC
const WORK_SAVE := 10.0
const WORK_BLOCK := 0.06                       # mỗi sát thương khiên hoặc mồi chịu thay
const WORK_TRAP := 4.0
const WORK_FIX := 0.07                         # mỗi HP máy phát điện sửa được
const SHOP := ["Medkit", "Áo giáp", "Lựu đạn"]
const SHOP_COST := [40, 55, 30]
const SHOP_TEXT := ["Cứu đồng đội, mang tối đa 3", "Đỡ thay 50 sát thương, mặc lại thì đầy", "Nổ diện rộng, mang tối đa 3"]
const KENZA_CRAFT := 0.85                      # Kenza chế tạo rẻ hơn
const VEST_MAX := 50
const NADE_MAX := 3
const NADE_RANGE := 200.0
const NADE_DMG_PLAYER := 16
const UPG := ["Súng cả đội", "Máy phát điện", "Túi cứu thương"]
const UPG_COST := [[70, 110, 150], [50, 80], [60, 90]]
const UPG_TEXT := ["Đạn mạnh hơn 15% mỗi cấp", "Máy thêm 25% máu mỗi cấp", "Cứu nhanh hơn 20%, hồi thêm 15 HP mỗi cấp"]
const UPG_GUN := 0.15
const UPG_GEN := 0.25
const UPG_REVIVE := 0.2
const UPG_REVIVE_HP := 15

# --- Phoenix Core ---
const CORE_AFTER := 3          # xuất hiện ở khu nghỉ sau Round này
const CORE_HP := 0.35
const CORE_GRACE := 2.0

# --- Nhân vật ---
const CHARS := ["Fort", "Kenza", "Bucker", "Renna"]
const CHAR_HP := [140, 100, 110, 80]
const CHAR_SPEED := [0.9, 1.0, 1.0, 1.1]
const CHAR_STAMINA := [100.0, 100.0, 100.0, 130.0]

# Fort: khiên (chủ động) và Bất khuất (nội tại)
const SHIELD_HP := 260
const SHIELD_LEN := 46.0
const SHIELD_DIST := 20.0
const SHIELD_LIFE := 12.0
const SHIELD_CD := 20.0
const GUARD_AT := 0.35         # HP còn dưới mức này thì kích hoạt
const GUARD_TIME := 4.0
const GUARD_TAKEN := 0.5
const GUARD_CD := 22.0

# Kenza: thiết bị (chủ động) và Thợ dã chiến (nội tại: đặt nhanh hơn 30%)
const RIGS := ["Bẫy kẹp", "Mồi âm thanh", "Bẫy xung điện"]
const RIG_CHARGES := 2
const RIG_ACTIVE := 2          # số thiết bị cùng lúc trên sàn
const RIG_CD := 13.0
const RIG_PLACE := 0.5
const RIG_PLACE_KENZA := 0.7
const RIG_LIFE := 35.0         # chờ kích hoạt tối đa
const RIG_ARM := 0.5
const SNARE_TRIGGER := 14.0
const SNARE_RADIUS := 46.0
const SNARE_TIME := 6.0
const SNARE_SLOW := 0.2        # tốc độ còn lại
const DECOY_TIME := 7.0
const DECOY_RADIUS := 230.0
const DECOY_HP := 170
const PULSE_TRIGGER := 34.0
const PULSE_RADIUS := 66.0
const PULSE_STUN := 1.8
const PULSE_DMG := 14
const PULSE_COUNT := 3
const PULSE_GAP := 2.6

# Bucker: Cuồng nộ
const RAGE_HIT := 2.4
const RAGE_KILL := 5.0
const RAGE_DECAY := 4.0        # mất mỗi giây khi ngừng gây sát thương
const RAGE_HOLD := 4.0         # chờ bao lâu mới bắt đầu mất
const RAGE_TIME := 6.0
const RAGE_DMG := 1.4
const RAGE_FIRE := 0.62        # thời gian giữa hai phát, càng nhỏ càng nhanh
const RAGE_TAKEN := 0.65
const TIRED_TIME := 4.0
const TIRED_SPEED := 0.82
const TIRED_REGEN := 0.35

# Renna: Adrenaline và Phản xạ (nội tại)
const RUSH_TIME := 5.0
const RUSH_SPEED := 1.45
const RUSH_DODGE := 0.5        # hệ số thể lực tốn khi né
const RUSH_CD := 18.0
const FRAIL_TIME := 4.0
const FRAIL_TAKEN := 1.5
const REFLEX_STAMINA := 45.0
const REFLEX_GRACE := 0.4
const REFLEX_CD := 0.6

const SKILLS := ["Khiên phòng thủ", "Thiết bị chiến thuật", "Cuồng nộ", "Adrenaline"]
const SKILL_TEXT := [
	"Dựng khiên chặn zombie, đồng đội bắn xuyên qua được. Nội tại: ít HP thì tạm thời chỉ nhận nửa sát thương.",
	"Đặt thiết bị đã chọn, mang tối đa 2. Nội tại: đặt nhanh hơn 30%.",
	"Bắn trúng để đầy thanh, rồi bắn nhanh và mạnh hơn. Hết giờ thì kiệt sức. Nội tại: tích cuồng nộ khi bắn.",
	"Chạy rất nhanh và né tốn ít sức, sau đó dễ mất máu hơn. Nội tại: né đúng lúc bị đánh thì hồi thể lực.",
]
const RIG_TEXT := [
	"Zombie dẫm vào thì cả vùng xung quanh đi rất chậm.",
	"Kêu to để kéo zombie về phía nó.",
	"Zombie tới gần thì phóng điện làm choáng, 3 lần.",
]
const COLORS := [Color("f08a3c"), Color("3fc1b8"), Color("e04a52"), Color("f0cf4a")]
