class_name Tuning
## Mọi con số cân bằng nằm ở đây. Chỉnh xong chạy lại game là thấy.
## Cả nhóm phải dùng cùng một bản, vì host và máy khách cùng đọc file này.

# --- Người chơi ---
const HP_MAX := 100
const SPEED := 92.0            # pixel/giây
const SPEED_SHOOTING := 0.72   # hệ số tốc độ khi đang bắn
const SPEED_CRAWL := 16.0      # tốc độ bò khi Downed
const STAMINA_MAX := 100.0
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

# --- Zombie ---
const Z_HP := 60
const Z_SPEED_MIN := 40.0
const Z_SPEED_MAX := 64.0
const Z_DMG := 12
const Z_WINDUP := 0.38         # vung tay trước khi đánh, là lúc để né
const Z_RECOVER := 0.55
const Z_REACH := 21.0
const DROP_AMMO := 0.09
const DROP_MEDKIT := 0.006
const AMMO_PICKUP := 45

# --- Round ---
const ROUNDS := 5
const ROUND_ZOMBIES := [30, 50, 75, 105, 140]  # tổng số khi đủ 4 người
const ROUND_ALIVE := [18, 32, 50, 75, 100]     # số zombie cùng lúc khi đủ 4 người
const PLAYER_FACTOR := [0.4, 0.6, 0.8, 1.0]    # 1, 2, 3, 4 người
const REST_TIME := 15.0
const REST_HEAL := 50

# --- Nhân vật (mốc 1 chỉ khác hình, kỹ năng làm ở mốc 2) ---
const CHARS := ["Fort", "Kenza", "Bucker", "Renna"]
const COLORS := [Color("f08a3c"), Color("3fc1b8"), Color("e04a52"), Color("f0cf4a")]
