class_name Tuning
## Mọi con số cân bằng nằm ở đây. Chỉnh xong chạy lại game là thấy.
## Cả nhóm phải dùng cùng một bản, vì host và máy khách cùng đọc file này.

# --- Người chơi ---
const SPEED := 92.0            # pixel/giây, nhân với CHAR_SPEED
const SPEED_CRAWL := 16.0      # tốc độ bò khi Downed
const STAMINA_REGEN := 24.0
const DODGE_COST := 34.0
const DODGE_TIME := 0.34
const DODGE_SPEED := 195.0
const DODGE_SAFE := 0.66        # phần đầu cú lăn không trúng đòn
const DODGE_CHAIN := 0.9        # lăn tiếp trong bấy nhiêu giây thì tốn thêm thể lực, trừ Renna
const DODGE_CHAIN_COST := 1.5
const HURT_GRACE := 0.3        # thời gian miễn đòn sau khi trúng đòn

# --- Súng ---
const MAG := 30
const BULLET_LIFE := 0.55
const BULLET_DMG := 24
const KNOCKBACK := 95.0

# --- Bốn loại súng: [súng trường, shotgun, tiểu liên, súng ngắm] ---
const GUNS := ["Súng trường", "Shotgun", "Tiểu liên", "Súng ngắm", "Súng phun lửa"]
const GUN_TEXT := ["Dùng được mọi lúc", "Đẩy lùi cả đám, cứu người bị Kẻ Vồ đè. Tầm ngắn", "Bắn nhanh, chạy vẫn bắn tốt. Yếu trước giáp", "Xuyên 3 zombie, rất mạnh vào lưng và lõi. Bắn chậm", "Đốt sạch khí độc, chất nhầy và ổ. Tầm rất ngắn"]
const G_DMG := [24, 22, 15, 125, 9]
const G_PELLETS := [1, 8, 1, 1, 1]
const G_DELAY := [0.115, 0.75, 0.07, 0.8, 0.1]
const G_MAG := [30, 5, 40, 5, 60]
const G_RESERVE := [300, 40, 400, 24, 160]
const G_RELOAD := [1.45, 0.45, 1.3, 1.9, 2.0]
const G_SHELL := [false, true, false, false, false]   # nạp từng viên, bắn thì ngừng nạp
const G_SPREAD := [0.035, 0.2, 0.06, 0.004, 0.16]    # với shotgun là nửa góc xòe
const G_KICK := [0.012, 0.0, 0.009, 0.0, 0.0]
const G_SHAKE := [0.9, 3.0, 0.6, 3.0, 0.25]
const G_SPEED := [2400.0, 1900.0, 2200.0, 4000.0, 300.0]   # bản 3D: đạn bay gần như tức thì
const G_LIFE := [0.26, 0.137, 0.21, 0.23, 0.367]
const G_KNOCK := [1.0, 2.0, 0.6, 1.6, 0.25]
const G_PIERCE := [1, 1, 1, 3, 99]                 # xuyên được mấy zombie
const G_FADE := [1.0, 1.0, 1.0, 0.65, 1.0]          # sát thương còn lại sau mỗi con xuyên qua
const FALL := [70.0, 230.0, 0.35]               # Shotgun: gần hơn 55 px thì đủ lực, tới 150 px còn 40%
const G_ARMOR := [1.0, 0.6, 0.75, 2.0, 1.0]         # hệ số với Kẻ Bọc Giáp và Boss
const G_MOVE := [0.72, 0.72, 0.95, 0.6, 0.8]        # tốc độ khi đang bắn
const G_MAG_BIG := [45, 8, 50, 5, 60]            # khi lắp băng đạn lớn
const G_REACH := [624.0, 260.0, 462.0, 920.0, 110.0]  # bay xa nhất
const G_BOX := [90, 15, 120, 8, 40]                 # một hộp đạn cho bấy nhiêu
const G_BOX_SIDE := 0.6                        # khẩu không cầm trên tay được bấy nhiêu phần
const HEAT_MAX := 0.95                         # host cho bắn dồn tới mức này, vì gói tin tới không đều
const G_SWAP := 0.5                            # đổi súng mất bao lâu
const REFILL := 0.6                            # qua tầng thì bù đạn tới bấy nhiêu phần

# --- Độ chính xác: xem Game.spread() ---
const AIM_NEAR := 170.0                        # gần hơn mức này thì chụm như cũ
const AIM_FAR := 2.5                           # tới tầm xa nhất thì tản gấp bấy nhiêu
const AIM_MOVE := 1.35                         # vừa chạy vừa bắn
const AIM_STILL := 0.85
const AIM_SNIPER_MOVE := 0.035                 # súng ngắm chỉ chính xác khi đứng yên
# --- Phụ kiện: [băng đạn, tay cầm, báng súng]. Bản vẽ mở một lần, mỗi lần chơi lắp bằng nguyên liệu ---
const PARTS_TEXT := ["Băng đạn lớn", "Tay cầm", "Báng súng"]
const PARTS_HELP := ["%d viên thay vì %d, mang thêm 25%% đạn dự trữ", "Bớt 30% độ tản khi bắn liên thanh", "Bớt 30% độ tản khi bắn xa, bớt một nửa ảnh hưởng của Áp lực"]
const PARTS_COST := [[25, 8, 2], [15, 5, 0], [25, 8, 3]]   # PC, sắt vụn, linh kiện điện
const GRIP_K := 0.7
const STOCK_K := 0.7
# --- Bản 3D: đạn có độ cao. 16 đơn vị là 1 mét ---
const SIT_DROP := 0.60                             # ngồi thì mắt thấp đi bao nhiêu mét
const SIT_SPEED := 0.5                             # ngồi thì đi chậm còn một nửa
const SIT_AIM := 0.68                              # ngồi bắn chụm hơn
const JUMP_V := 4.5                                # lực bật và trọng lực: cao khoảng 0,78 mét, bay khoảng 0,7 giây
const JUMP_G := 13.0
const JUMP_COST := 14.0                            # thể lực mỗi cú nhảy
const JUMP_AIM := 1.8                              # đang bay thì đạn tản hơn
const JUMP_SAFE := 0.18                            # chân cao hơn chừng này mét thì sóng sát đất lướt qua dưới chân
const EYE := 1.62                                  # mắt người chơi cao bao nhiêu mét
const HEAD_K := [2.0, 1.35, 1.8, 2.6, 1.0]          # trúng đầu thì sát thương nhân bấy nhiêu, theo loại súng
const LEG_K := 0.75
const Z_TALL := [1.80, 1.80, 1.86, 1.80, 0.95, 1.62, 1.90, 1.84, 1.86, 1.95, 1.84]   # chiều cao từng loại
const Z_WIDE := [42.0, 40.0, 95.0, 42.0, 90.0, 44.0, 42.0, 50.0, 46.0, 42.0, 48.0]    # bình phương bán kính trúng đạn
const GORE_NEAR := 78.0                        # shotgun gần hơn mức này thì nổ tung xác

# --- Áp lực (từng người) và Tự tin (cả đội) ---
const STRESS_HURT := 8.0                       # mất 10% máu
const STRESS_NEAR := 92.0
const STRESS_CROWD := 8                        # từ bấy nhiêu zombie vây sát
const STRESS_CALM := 5.0
const STRESS_PAL := 130.0
const STRESS_ROAR := 210.0
const STRESS_VENT := 4.0                       # đầy 100 bấy nhiêu giây thì tự tụt về 60
const STRESS_AT := [60.0, 85.0]                # Lo lắng, Hoảng loạn
const STRESS_SPREAD := [1.4, 1.9]
const STRESS_RELOAD := 1.15
const SHOW_MAX := 3                            # mỗi tầng khán giả đòi nhiều nhất bấy nhiêu lần
const SHOW_N := [9, 11]                        # đàn được thả (4 người)
const SHOW_SPICE := 6
const SHOW_TF := [8, 12, 18]
const SHOW_BOSS := 20.0                        # Boss đánh dồn hơn bao lâu
const SHOW_BOSS_K := 0.85

# --- Chảy máu ---
const GASH_TIME := 10.0
const GASH_DMG := 1                            # mỗi nửa giây
const BIND_TIME := 1.5                         # tự băng; đồng đội băng giúp thì nhanh gấp đôi

# --- Túi đồ. Mã vật phẩm: xem Items ---
const ITEMS := ["Sắt vụn", "Linh kiện điện", "Hóa chất", "Đạn súng trường", "Đạn shotgun", "Đạn tiểu liên", "Đạn súng ngắm", "Medkit", "Lựu đạn", "Bẫy gai", "Mìn", "Súng trường", "Shotgun", "Tiểu liên", "Súng ngắm", "Dầu đặc", "Chất nhầy", "Nhiên liệu", "Súng phun lửa"]
const STACK := [10, 10, 10, 75, 20, 100, 16, 1, 1, 1, 1, 1, 1, 1, 1, 10, 10, 80, 1]
const CELLS := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 3, 2, 3, 1, 1, 1, 3]
const WEIGHT := [0.3, 0.2, 0.25, 0.012, 0.05, 0.009, 0.075, 1.0, 0.8, 1.5, 1.2, 4.0, 4.5, 3.0, 6.0, 0.3, 0.2, 0.02, 5.5]
const VEST_KG := [3.0, 7.0]                    # giáp thường, giáp nặng
const PACK_CAP := [25, 30, 35, 40]
const STORE_CAP := [20, 30, 45, 60]
const CARRY_KG := [60.0, 46.0, 48.0, 40.0]     # Fort, Kenza, Bucker, Renna
const LOAD_AT := [0.5, 0.8, 1.0]
const LOAD_SPEED := [1.0, 0.95, 0.9, 0.72]
const LOAD_DODGE := [1.0, 1.0, 1.3, 1.3]
const TRAP_MAX := 3
const GIVE_RANGE := 80.0                       # trong trận phải đứng gần mới đưa đồ được
const START_MATS := [6, 4, 2]
const START_MATS2 := [6, 4, 3, 3]               # Khu vực 2: sắt vụn, linh kiện điện, dầu đặc, chất nhầy

# --- Nguyên liệu trong trận ---
const LOOT_CHANCE := [0.26, 0.17, 0.17, 0.17]   # theo số người: một mình thì nhặt được nhiều hơn
const LOOT_PILE := 3
const LOOT_MIX := [0.45, 0.3, 0.25]
const LOOT_MIX2 := [0.4, 0.22, 0.22, 0.16]
const LOOT_MAX := [9, 6, 6, 6]                 # số đống zombie rơi mỗi tầng, cho mỗi người
const LOOT_ELITE := 4
const CRATES := [3, 3, 3, 4]
const CRATE_PILES := 3

# --- Chế tạo: [PC, sắt vụn, linh kiện điện, hóa chất] ---
const RECIPES := [[40, 10, 0, 0], [100, 18, 5, 0], [90, 14, 10, 0], [120, 17, 13, 0],
	[14, 4, 0, 1], [14, 4, 0, 1], [14, 4, 0, 1], [16, 4, 0, 2],
	[15, 6, 0, 0], [20, 3, 2, 4], [70, 18, 4, 0]]
const PACK_COST := [[40, 10, 0, 4], [60, 14, 4, 6], [90, 18, 8, 8]]
# Khu vực 2: [PC, sắt vụn, linh kiện điện, dầu đặc, chất nhầy]. Công thức 12 tới 15 chỉ có ở đây
const RECIPES2 := [[40, 10, 0, 0, 0], [100, 16, 4, 0, 3], [90, 12, 8, 0, 4], [120, 15, 11, 0, 5],
	[14, 4, 0, 0, 1], [14, 4, 0, 0, 1], [14, 4, 0, 0, 1], [16, 4, 0, 0, 2],
	[15, 6, 0, 0, 0], [20, 3, 2, 3, 0], [70, 16, 3, 0, 4], [],
	[100, 12, 5, 7, 0], [14, 1, 0, 3, 0], [20, 3, 0, 3, 0], [60, 6, 2, 0, 7]]
const PACK_COST2 := [[40, 10, 0, 0, 4], [60, 14, 4, 0, 6], [90, 18, 8, 0, 8]]
const RECIPE_TEXT2 := ["Đốt sạch khí độc, chất nhầy và ổ. Tầm rất ngắn", "+60 nhiên liệu", "Nổ rồi để lại một vùng lửa", "Độc ngấm chậm hơn 40%"]
const AMMO_CRAFT := [75, 14, 100, 8, 80]
const AMMO_PACKS := 2                          # mỗi người chế được mấy gói đạn ở một phòng nghỉ
const SALVAGE := 0.4
const SALVAGE_KENZA := 0.6
const SELL := 0.4

# --- Bẫy gai và mìn ---
const TRAP_ACTIVE := 3                         # mỗi người đặt cùng lúc
const SPIKE_RADIUS := 22.0
const SPIKE_DMG := 20
const SPIKE_GAP := 0.5
const SPIKE_HITS := 16                         # đâm bấy nhiêu lượt thì hỏng
const SPIKE_SLOW := 0.4
const TRAP_LIFE := 90.0
const MINE_TRIGGER := 17.0
const MINE_ARM := 1.0

# --- Downed / Medkit ---
const BLEED := [30.0, 22.0, 15.0]  # thời gian chờ cứu ở lần gục 1, 2, 3 trở đi
const REVIVE_TIME := 4.0       # cứu đồng đội bằng tay không, không tốn Medkit
const REVIVE_RANGE := 26.0
const REVIVE_HP := 50
const SELF_TIME := 3.0         # chơi một mình: gục thì dùng Medkit tự đứng dậy
const HEAL_TIME := 2.0         # tự dùng Medkit để hồi máu: đi chậm được, bị đánh thì khựng lại chứ không mất
const HEAL_HP := 60
const HEAL_MOVE := 0.45
const RETURN_HP := 30          # HP khi Eliminated trở lại ở Round sau
const MEDKIT_START := 1
const MEDKIT_MAX := 3

# --- Zombie: [thường, nhanh, nổ, phun axit, vồ, tha đồ, nhả tơ, mặc giáp vụn, Kẻ Xé Thịt, Kẻ Tru, Kẻ Bọc Nhựa] ---
const Z_HP := [64, 38, 90, 58, 72, 100, 60, 100, 74, 44, 90]
const PLATE := [8, 4, 8, 8, 0]        # Kẻ mặc giáp vụn: mỗi viên đạn bị trừ bấy nhiêu sát thương, theo loại súng. Shotgun bắn 8 viên một phát nên trừ ít hơn
const PLATE_CAP := [2, 4, 5, 6]    # số con cùng lúc, theo số người
# Bản 3D: nhìn từ mắt người chơi thì không thấy sau lưng, nên quái chậm hơn bản 2D khoảng 20% và ít hơn khoảng một phần ba
const Z_SPEED_MIN := [38.0, 78.0, 38.0, 42.0, 70.0, 78.0, 42.0, 42.0, 62.0, 50.0, 34.0]
const Z_SPEED_MAX := [60.0, 92.0, 46.0, 50.0, 80.0, 78.0, 50.0, 50.0, 72.0, 56.0, 41.0]
const Z_DMG := [14, 10, 0, 11, 7, 0, 4, 16, 9, 7, 18]
const Z_WINDUP := [0.34, 0.26, 0.8, 0.65, 0.5, 0.3, 0.6, 0.38, 0.4, 1.1, 0.55]  # báo trước khi đánh, nổ, phun hoặc chồm, là lúc để né
const Z_RECOVER := [0.5, 0.36, 0.1, 0.5, 0.9, 0.3, 0.5, 0.5, 0.55, 0.6, 0.7]
const Z_REACH := 21.0
# tỷ lệ [nhanh, nổ, phun axit, vồ, nhả tơ, mặc giáp vụn] theo tầng, phần còn lại là zombie thường
const Z_MIX := [[0.16, 0.0, 0.1, 0.08, 0.0, 0.04], [0.2, 0.05, 0.1, 0.08, 0.025, 0.08], [0.22, 0.09, 0.1, 0.07, 0.03, 0.05], [0.2, 0.09, 0.1, 0.12, 0.11, 0.07], [0.2, 0.08, 0.05, 0.06, 0.05, 0.08], [0.18, 0.12, 0.05, 0.0, 0.0, 0.06], [0.2, 0.07, 0.08, 0.0, 0.0, 0.12], [0.2, 0.08, 0.07, 0.0, 0.0, 0.12], [0.22, 0.07, 0.05, 0.0, 0.0, 0.1], [0.2, 0.05, 0.05, 0.0, 0.0, 0.1]]
# hai loại sau tính riêng, vì chỉ có ở một khu vực: tỷ lệ theo tầng, và số con cùng lúc theo số người
const RIP_MIX := [0.0, 0.07, 0.07, 0.09, 0.06, 0.0, 0.0, 0.0, 0.0, 0.0]
const RIP_CAP := [1, 2, 3, 4]
const HOWL_MIX := [0.0, 0.0, 0.0, 0.0, 0.0, 0.06, 0.05, 0.06, 0.06, 0.0]
const HOWL_CAP := [1, 1, 2, 2]
const HOWLER_NEAR := 120.0          # áp sát thì nó lùi
const HOWLER_FAR := 215.0
const HOWLER_CD := 14.0
const HOWLER_R := 150.0
const HOWLER_NEED := 3              # có từng này con quanh nó mới tru
const MAD_TIME := 8.0
const MAD_K := 1.25                 # nhanh và đánh đau hơn
const WEB_CAP := [1, 2, 3, 4]
const WEB_CD := 4.2
const WEB_RADIUS := 24.0
const WEB_TIME := 3.0
const WEB_SLOW := 0.5
const SPECIAL_K := [0.65, 0.9, 1.0, 1.0]  # tỷ lệ zombie phun axit, vồ, nhả tơ: chơi một mình không có ai cứu
const WEB_FREE := [6.0, 5.0, 4.0, 4.0]  # thoát tơ rồi thì miễn nhiễm một lúc
const SPIT_CAP := [2, 4, 5, 6]     # số Kẻ phun axit cùng lúc, theo số người
const LEAP_CAP := [1, 3, 4, 5]
const SPIT_RANGE := 190.0
const SPIT_KEEP := 100.0           # gần hơn mức này thì nó lùi lại
const SPIT_CD := 2.6
const SPIT_SPEED := 270.0
const ACID_RADIUS := 27.0
const ACID_TIME := 4.0
const ACID_DMG := 7                # mỗi nửa giây đứng trong vũng
const SPIT_GEN := 20.0             # sát thương lên máy phát điện
const LEAP_MIN := 42.0
const LEAP_MAX := 105.0
const LEAP_SPEED := 260.0
const LEAP_TIME := 0.45
const LEAP_CD := 4.0
const PIN_GAP := 0.7               # bị đè: mất máu mỗi bấy nhiêu giây
const PIN_MAX := 5.0
const PIN_TAPS := [7, 14, 18, 18]  # bấm phím dùng bao nhiêu lần để tự thoát, theo số người

# --- Kẻ Bọc Giáp (tinh anh) ---
const ELITE_HP := [2200.0, 4200.0, 7000.0, 10500.0]
const ELITE_BOSS_K := [0.6, 1.0, 1.0, 1.0]          # con ra cùng Boss có bấy nhiêu phần máu
const ELITE_SPEED := 40.0
const ELITE_TURN := [1.9, 2.2, 2.4, 2.5]   # tốc độ xoay người (radian/giây)
const ELITE_LOCK := 0.3            # vệt báo bám theo người chơi, còn bấy nhiêu giây thì khóa lại
const ELITE_AIM_TURN := 2.6        # vệt báo xoay nhanh nhất bấy nhiêu radian mỗi giây
const ELITE_LEAD := [0.55, 0.25]   # tỷ lệ đón đầu hết cỡ và đón đầu một nửa, còn lại nhắm thẳng
const ELITE_STEP := 80.0           # vừa giơ tay đập vừa dấn tới
const ELITE_FEINT := 0.25          # giả đòn: giơ tay rồi mới đập ở nhịp sau
const ELITE_FEINT_WARN := 0.5
const ELITE_COMBO := 0.35          # đập xong quét luôn một vòng
const KICK_AFTER := 1.0            # đứng sát lưng bấy nhiêu giây thì bị đá hậu
const KICK_NEAR := 44.0
const KICK_WARN := 0.38
const KICK_RADIUS := 34.0
const KICK_DMG := 18
const KICK_CD := 3.5
const ELITE_FRONT := 0.06          # phần sát thương lọt qua giáp trước
const ELITE_ARC := 1.25            # lệch bao nhiêu radian so với lưng thì vẫn tính là bắn từ sau
const ELITE_SLAM_AT := 44.0
const ELITE_SLAM_RADIUS := 54.0
const ELITE_SLAM_WARN := 0.85
const ELITE_SLAM_DMG := 30
const ELITE_SLAM_CD := 2.2
const ELITE_RUSH_WARN := 0.8
const ELITE_RUSH_SPEED := 270.0
const ELITE_RUSH_TIME := 0.85
const ELITE_RUSH_DMG := 26
const ELITE_RUSH_CD := 6.0
const ELITE_DAZE := 1.8            # choáng sau mỗi cú lao, lúc để vòng ra sau
const ELITE_GEN := 55.0            # mỗi cú đập vào máy phát điện
const ELITE_PC := 30
const ELITE_PACE := [1.15, 1.05, 1.0, 1.0]  # kỹ năng thưa hơn khi ít người
const HOOK_MIN := 105.0
const HOOK_MAX := 235.0
const HOOK_WARN := 0.75
const HOOK_SPEED := 430.0
const HOOK_PULL := 135.0           # kéo người bị móc bao nhiêu pixel mỗi giây
const HOOK_HOLD := 3.0
const HOOK_CD := 9.0
const HOOK_TAPS := [8, 14, 16, 16] # bấm phím dùng bao nhiêu lần thì tự thoát
const HOOK_HP := [40.0, 70.0, 95.0, 120.0]  # đồng đội bắn vào xích bao nhiêu thì đứt
const HOOK_SLAM := 0.6             # kéo tới nơi thì đập nhanh hơn thường
const HOWL_TIME := 2.5
const HOWL_CD := 16.0
const HOWL_NEAR := 4               # có từng này zombie ở gần thì mới gầm
const HOWL_RADIUS := 210.0
const HOWL_BREAK := [120.0, 260.0, 360.0, 440.0]  # bắn lưng bấy nhiêu lúc nó gầm thì bị ngắt
const HOWL_DAZE := 2.6
const HASTE_TIME := 6.0
const HASTE := 1.45
const SPIN_NEED := [330.0, 520.0, 700.0, 860.0]  # ăn bấy nhiêu đạn vào lưng thì quét ngược
const SPIN_WARN := 0.6
const SPIN_RADIUS := 64.0
const SPIN_DMG := 24
const SPIN_CD := 5.0
const RAGE_AT := 0.4               # còn bấy nhiêu phần máu thì nổi điên
const ELITE_RAGE_SPEED := 1.35
const BOOM_RADIUS := 50.0
const BOOM_DMG_PLAYER := 38
const KEG_DMG := 20            # khu vực 2: thùng dầu nổ làm người chơi mất bấy nhiêu, vì còn vùng lửa ở lại
const BOOM_DMG_ZOMBIE := 110
const BOOM_CHAIN := 0.14       # nổ dây chuyền sau bao lâu
const DROP_AMMO := 0.09
const DROP_MEDKIT := 0.006
const SUPPLY_CD := 10.0

# --- Tầng ---
const ROUNDS := 5
const LAST := 10                               # khu vực 2 là phòng 6 tới 10 trong mã, hiện ra là phòng 1 tới 5
const FLOORS := ["Phòng nghỉ", "Kho hàng", "Dây chuyền", "Phòng máy", "Tầng hầm", "Trạm biến áp", "Trạm kiểm soát", "Hồ nước độc", "Đầm lầy", "Trạm nghiên cứu", "Hồ Số Năm"]
const ROUND_ZOMBIES := [42, 22, 0, 40, 0, 36, 0, 22, 32, 0]      # số zombie rải đều khi đủ 4 người, chưa tính các đàn
const SPAWN_GAP := [0.43, 0.8, 0.0, 0.75, 0.0, 0.5, 0.0, 1.3, 0.7, 0.0] # giây giữa hai zombie khi đủ 4 người
const ROUND_ALIVE := [28, 30, 0, 29, 0, 17, 24, 12, 14, 0]        # số zombie cùng lúc khi đủ 4 người
const PLAYER_FACTOR := [0.25, 0.49, 0.70, 0.90]  # 1, 2, 3, 4 người
const PAY_FACTOR := [0.39, 0.8, 1.15, 1.5]     # số zombie được trả tiền: giữ như lúc quái còn đông hơn
const HORDE_CAP := 1.25                        # đàn kéo tới cũng phải chờ khi đã đông gấp bấy nhiêu lần mức thường
const HORDE_MIN := 7
const HORDE_BIG := 7                           # đàn từ bấy nhiêu con thì tính là đàn lớn (4 người)
const HORDE_DONE := 0.3                        # còn bấy nhiêu phần mức thường là đã dọn xong
const BREATHER := 7.0                          # dọn xong một đàn lớn thì được nghỉ bấy nhiêu giây

# --- Độ khó: [Thường, Khó, Ác mộng] ---
const DIFFS := ["Thường", "Khó", "Ác mộng"]
const DIFF_TEXT := ["Dành cho lần đầu qua Region", "Đông hơn, đánh nhanh hơn. Tiền x1,2 và thêm 1 món ở phòng nghỉ", "Nhiều zombie đặc biệt, thêm tinh anh. Tiền x1,35 và thêm 2 món"]
const DIFF_COUNT := [1.0, 1.18, 1.25]      # số zombie
const DIFF_SPEED := [1.0, 1.06, 1.12]
const DIFF_QUICK := [1.0, 0.88, 0.78]      # thời gian báo đòn và nghỉ giữa các đòn
const DIFF_DMG := [1.0, 1.1, 1.12]
const DIFF_GEN := [1.0, 0.72, 0.64]         # máy phát điện chịu đòn nhẹ hơn, vì quái đã đông hơn
const DIFF_SPECIAL := [1.0, 1.3, 1.45]      # tỷ lệ zombie phun axit và vồ
const DIFF_PC := [1.0, 1.2, 1.35]          # tổng tiền của cả tầng, không tăng theo số zombie
const DIFF_GIFT := [0, 1, 2]               # số món thêm ở phòng nghỉ
const DIFF_BOSS := [1.0, 1.1, 1.2]

# --- Phối hợp ---
const PULL := 0.55                         # phần zombie bỏ mục tiêu gần nhất để nhắm người làm nhiệm vụ
const PULL_RANGE := 460.0
const GUARD_RANGE := 150.0                 # hạ zombie gần người làm nhiệm vụ thì được cộng đóng góp
const WORK_GUARD := 1.0
const MAX_Z := 100                         # chặn trên số zombie cùng lúc, để máy yếu không giật

# --- Nhiệm vụ ---
const SIREN_LEAD := 10.0                   # còi hú xong bao lâu thì thang máy mới bắt đầu đếm
const FETCH_REST := 4.0                    # nghỉ trước khi món tiếp theo xuất hiện
const FETCH_N := [10, 16, 21]              # đàn kéo tới khi cầm món thứ 1, 2, 3 lên
const CAGE_TIME := 3.0                     # giữ 2 cần gạt bao lâu
const LATCH := [9.0, 7.0, 0.0, 0.0]        # 1 hoặc 2 người: cần đã giữ thì tự gài, để luôn có người rảnh tay bắn
const GEAR_SPEED := 75.0
const THIEF_HP := [240, 480, 660, 840]
const THIEF_SPEED := [84.0, 94.0, 98.0, 100.0]
const THIEF_TIRED := 40.0                  # chạy lâu quá thì đuối sức
const KNEEL_NEED := [310.0, 520.0, 680.0, 800.0]  # sát thương vào lưng để Kẻ Bọc Giáp đỏ khuỵu
const KNEEL_TIME := 2.4
const KNEEL_CD := 4.0
const RED_HITS := [2, 2, 2, 3]             # máy dập phải nghiền mấy lần
const VALVE_N := 7                         # đàn nhắm vào người vặn van
const PAID := [40, 62, 72, 66, 28, 62, 66, 66, 62, 48]         # số zombie được trả tiền ở mỗi tầng khi đủ 4 người
const LAZY_GAP := 2.9                      # hết zombie dự kiến mà nhiệm vụ chưa xong thì vẫn lai rai
const SIREN := 24                          # đàn kéo tới khi còi hú (4 người)
const AMBUSHES := 4
const AMBUSH_N := 5
const AMBUSH_AT := 58.0
const CALL_TIME := 30.0                    # tầng 1: chờ thang máy
const CALL_GAP := [0.42, 0.2]              # giây giữa hai zombie lúc đầu và lúc cuối (4 người)
const CARRY_SPEED := [0.8, 0.62, 0.6, 0.6] # theo số người
const CARRY_TAKEN := 0.7                   # người mang chịu ít sát thương hơn
const TOSS := 86.0                         # ném linh kiện xa bao nhiêu
const TOSS_CATCH := 28.0
const PARTS := 3
const DEPOT_K := [1.35, 1.05, 1.0, 1.0]    # tầng 1 đông hơn hệ số chung
const DEPOT_LEAP := [20.0, 10.0]           # chờ thang máy: Kẻ Vồ ra khi còn bấy nhiêu giây
const GRAB_TIME := [0.9, 1.2, 1.2, 1.2]    # giữ phím bao lâu thì gỡ được bánh răng
const THIEF_LIVES := 3                     # chui ống THIEF_LIVES - 1 lần rồi mới chết
const THIEF_DASH := 190.0                  # tốc độ khi lao vào ống
const THIEF_UNDER := 1.5                   # ở dưới ống bao lâu
const THIEF_CALL := 6                      # mỗi lần chui ống gọi bấy nhiêu zombie
const STAMP_GAP := 3.4                     # máy dập nhỏ trên băng chuyền
const STAMP_WARN := 0.85
const STAMP_RADIUS := 24.0
const STAMP_DMG := 30
const BELT_FLIP := 22.0                    # băng chuyền đổi chiều
const PRESS_ZONE := 38.0                   # máy dập lớn
const PRESS_TIME := 0.45
const PRESS_CD := 6.0
const WAVES := [[0.75, 1.3], [0.85, 1.15], [0.95, 1.08]]  # tầng 3: hệ số [số lượng, khoảng cách] của từng đợt
const LULL := 10.0                         # nghỉ giữa hai đợt
# mỗi đợt quá tải lúc nào, theo số người
const OVERLOAD_AT := [[[0.35], [0.35], [0.1, 0.6]], [[0.35], [0.18, 0.58], [0.1, 0.55]], [[0.35], [0.18, 0.58], [0.1, 0.55]], [[0.35], [0.18, 0.58], [0.1, 0.55]]]
const TWIN_FROM := 3                       # từ bấy nhiêu người thì lần quá tải cuối sáng 2 van
const OVERLOAD_TIME := 18.0
const VENT_NEED := [4.0, 5.0, 6.0, 6.0]    # đứng vặn van bao nhiêu giây
const OVERLOAD_HURT := 0.3
const FINALE := [34.0, 50.0, 50.0, 50.0]                       # còn bấy nhiêu giây thì tinh anh và đàn nhỏ tới
const FINALE_N := 9
const NOISE := [30, 42]                    # tầng 4: đàn bị tiếng trạm điện kéo tới trong lúc khởi động
const NOISE_K := [0.82, 1.15, 1.0, 1.07]   # 2 người thì một người phải đứng trong vòng, chỉ còn một tay súng tự do
const WARM_TIME := [15.0, 16.0, 20.0, 20.0] # trạm điện khởi động bao lâu
const WARM_RING := 72.0
const WARM_BURSTS := 3                     # đàn dồn tới mấy đợt, mỗi đợt một hướng
const BURST_PART := 0.7                    # phần đàn đi theo đợt, còn lại lai rai
const NOTE_HINT := 30.0                    # tìm giấy quá lâu thì có mũi tên chỉ phòng
const FIT_HITS := 3
const FIT_N := [6, 9, 12]                 # đàn kéo tới sau mỗi bước ghép
const WELD_TIME := [5.0, 4.0, 5.5, 6.0]    # hàn sau mỗi lần khớp
const FIT_SPEED := [0.55, 0.7, 0.85]       # vòng mỗi giây
const FIT_WIDTH := 0.055
const WIRES := [6, 4, 4, 4]                # nối dây: số dây theo số người
const NAG_AT := [0.1, 0.5]                 # đang làm nhiệm vụ: zombie quấy nhiễu tới ở hai mốc tiến độ này
const NAG_WARN := 1.0                      # báo trước bấy nhiêu giây
const NAG_GAP := 3.0                       # nối dây không có tiến độ, nhịp hai tới sau bấy nhiêu giây
const NAG := {"relic": [2, 3, 4, 5], "mount": [2, 3, 4, 5], "gunfix": [2, 3, 4, 5], "wind": [2, 3, 4, 5], "switch": [3, 4, 6, 8], "weld": [3, 4, 6, 8], "valve": [2, 3, 5, 6], "safe": [3, 4, 6, 8], "wires": [4, 6, 8, 10],
	"burst": [2, 4, 5, 7], "crank": [2, 3, 5, 6], "root": [2, 3, 5, 6], "wheel": [2, 3, 5, 6], "pylon": [3, 5, 7, 9]}  # tổng hai nhịp, theo số người
const MISTAKE_N := 3                       # làm sai mini game thì gây tiếng động
const REST_HEAL := 50
const START_PC := 60           # tiền có sẵn ở phòng nghỉ đầu tiên
const LIFT_TIME := 2.5         # mọi người đứng đủ bao lâu thì thang máy chạy
const USE_RANGE := 26.0        # tầm dùng cầu dao, hộp điện, cần cẩu, bàn chế tạo
const SWITCH_TIME := [4.5, 2.6, 2.6, 2.6]  # giữ phím bao lâu để bật một cầu dao ở tầng 1, theo số người
const BELT_SPEED := 30.0       # băng chuyền đẩy người và zombie

# --- Tầng phòng thủ máy phát điện ---
const DEFEND := [false, false, true, false, false, false, false, false, false, false]  # tầng nào là phòng thủ; tầng cuối luôn là Boss
const HOLD_TIME := [0, 0, 40, 0, 0, 0, 0, 0, 0, 0]                 # đợt đầu; các đợt sau ở WAVE_TIME
const WAVE_TIME := [40.0, 50.0, 80.0]
const HOLD_ALIVE := [0, 0, 42, 0, 0, 0, 0, 0, 0, 0]                # số zombie cùng lúc khi đủ 4 người
const HOLD_GAP := [0.0, 0.0, 0.33, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]        # giây giữa hai zombie khi đủ 4 người
const GEN_HP := 1000.0
const GEN_TAKEN := 0.5         # hệ số sát thương zombie thường và nhanh gây cho máy
const GEN_BOOM := 90.0         # mỗi vụ nổ cạnh máy
const GEN_SIEGE := [0.65, 0.15, 1.0, 0.7, 0.0, 0.0, 0.0, 0.35, 0.1, 0.0, 0.0]  # tỷ lệ từng loại zombie nhắm vào máy
const GEN_DISTRACT := 46.0     # người chơi đứng gần hơn mức này thì zombie bỏ máy để đánh người
# Theo số người chơi [1, 2, 3, 4]: ít người thì máy bị vây nhẹ hơn, dễ sửa hơn
const HOLD_K := [0.33, 0.41, 0.545, 0.635]       # số zombie và tốc độ xuất hiện
const HOLD_TIME_K := [0.85, 0.9, 1.0, 1.0]
const BOOM_K := [0.6, 0.8, 0.9, 1.0]           # tỷ lệ zombie nổ, áp dụng cho mọi tầng
const BOOM_SIEGE_K := [0.58, 0.85, 1.0, 1.0]   # tỷ lệ zombie nổ nhắm vào máy
const GEN_TAKEN_K := [0.36, 0.48, 0.35, 0.38]     # sát thương máy phải nhận
const FIX_K := [1.1, 1.0, 1.0, 1.0]
const FIX_RATE := 24.0         # HP máy hồi mỗi giây khi có người sửa
const FIX_KENZA := 1.4         # Kenza sửa nhanh hơn
const LOST_TIME := 4.0

# --- Mini game ---
const NEEDLE_HITS := [1, 3, 3, 3]              # canh kim ở hộp điện: số lần trúng, theo số người
const NEEDLE_SPEED := [0.75, 0.95, 1.2]        # vòng quét mỗi giây, nhanh dần sau mỗi lần trúng
const NEEDLE_WIDTH := [0.24, 0.2, 0.16]        # độ rộng vạch xanh
const NEEDLE_SHOCK := 6                        # bấm trượt thì bị giật nhẹ
const NEEDLE_WAIT := 0.55                      # nghỉ sau mỗi lần bấm
const PRESS_FROM := 2                          # giữ áp suất chỉ có khi từ 2 người; một mình thì giữ phím như cũ
const PRESS_WIDTH := 0.28
const PRESS_UP := 2.6                          # gia tốc khi giữ và khi nhả phím
const PRESS_DOWN := 2.2
const PRESS_FIX := 1.3                         # sửa nhanh hơn giữ phím thường, nhưng chỉ khi kim ở vùng xanh
const PRESS_GOAL := 4.0                        # giữ đủ bao nhiêu giây ở vùng xanh thì được thưởng
const PRESS_BONUS := 30.0

# --- Boss: The Furnace Warden (số liệu cho 4 người, nhân với BOSS_FACTOR) ---
const BOSS_FACTOR := [0.235, 0.43, 0.7, 1.0]
const BOSS_HP := 20000.0
const BOSS_OPEN := 12.0            # lộ lõi bao lâu
const BOSS_FLOOR := [0.82, 0.64, 0.42]  # mức máu tối thiểu sau lộ lõi lần 1, lần 2 (giai đoạn 1) và lần 3 (giai đoạn 2)
const BOSS_BREAK_DAZE := 4.0       # giai đoạn 1: choáng bao lâu trong lúc lộ lõi
const BOSS_SPEED := [54.0, 60.0, 74.0]
const BOSS_FURY_SPEED := 14.0      # cộng thêm ở giai đoạn 3 nếu còn nhiều máu
const BOSS_SUMMON := [7, 8, 12]   # số zombie gọi thêm khi gầm, theo giai đoạn
const BOSS_TRICKLE := [7.0, 6.0, 8.0]  # cứ bấy nhiêu giây lại có một nhóm nhỏ
const BOSS_TRICKLE_N := 4
const BOSS_CROWD := 26             # có từng này zombie thì ngừng gọi thêm
const BOSS_ADD_K := [0.48, 0.53, 0.63, 0.82]  # số zombie phụ theo số người
const BOSS_ROAR := 1.4
const BOSS_ROAR_LONG := [5.5, 2.6, 1.4, 1.4]  # gầm sau lần lộ lõi đầu: một mình thì đủ giờ chạy tới hộp điện
const BOSS_SLAM_AT := 48.0
const BOSS_SLAM_RADIUS := 62.0
const BOSS_SLAM_WARN := 1.0
const BOSS_SLAM_DMG := 26
const BOSS_SLAM_CD := 1.7
const BOSS_CHARGE_WARN := 0.95
const BOSS_CHARGE_SPEED := 300.0
const BOSS_CHARGE_TIME := 1.28
const BOSS_CHARGE_MIN := 95.0      # gần hơn mức này thì không lao
const BOSS_CHARGE_DMG := 28
const BOSS_CHARGE_CD := [4.2, 9.0, 4.6]  # giai đoạn 2 ít lao, để dụ đi bộ vào ô đánh dấu
const BOSS_CRASH_DAZE := 1.5       # lao vào tường, container
const BOSS_SHIELD_DAZE := 2.4      # lao vào khiên của Fort
const BOSS_ROCK_WARN := 1.15
const BOSS_ROCK_RADIUS := 30.0
const BOSS_ROCK_DMG := 15
const BOSS_ROCK_CD := 5.0
const BOSS_JOLT_CD := 9.0          # bẫy xung chỉ làm khựng Boss một lần mỗi 9 giây
const BOSS_PACE := [2.0, 1.5, 1.2, 1.1]   # đòn mới thưa hơn khi ít người
const BOSS_SLOW := [1.15, 1.1, 1.05, 1.0]  # và báo trước lâu hơn
const BOSS_LEAP_CD := [11.0, 12.0, 13.0]
const BOSS_LEAP_MIN := 150.0
const BOSS_CROUCH := 0.45
const BOSS_AIR := 1.05
const BOSS_LEAP_RADIUS := 56.0
const BOSS_LEAP_DMG := 28
const BOSS_WAVE_SPEED := 175.0
const BOSS_WAVE_MAX := 225.0
const BOSS_WAVE_DMG := 13
const BOSS_WAVE_EVERY := 3         # cứ bấy nhiêu cú đập thì một cú có sóng
const BOSS_LOCK := [0.46, 0.4, 0.36, 0.36]  # khóa hướng trước khi lao bấy nhiêu giây, theo số người. Boss to và nhanh hơn tinh anh nên khóa sớm hơn
const BOSS_AIM_TURN := 2.4         # vệt báo cú lao bám theo người chơi nhanh nhất bấy nhiêu radian mỗi giây
const BOSS_CHAIN_CD := 13.0
const BOSS_CHAIN_WARN := [0.85, 0.6, 0.95]
const BOSS_CHAIN_RADIUS := [62.0, 62.0, 92.0]
const BOSS_TIRED := 2.0
const COAL_CD := [10.0, 8.5, 7.5]   # Phun than: chùm than hồng vào người đứng xa, cả khi đang dí người khác
const COAL_FAR := 125.0
const COAL_N := [2, 3, 3, 4]
const COAL_WARN := 1.0
const COAL_RADIUS := 25.0
const COAL_DMG := 9
const RAIN_CD := [24.0, 21.0, 18.0]  # Mưa than hồng: từ 2 người, mỗi người một vùng đỏ dưới chân, phải tản ra
const RAIN_WARN := 2.0
const RAIN_LOCK := 0.6
const RAIN_RADIUS := 44.0
const RAIN_DMG := 16
const PREY_MAX := 12.0             # từ 2 người: không dí ai quá bấy nhiêu giây
const FIRE_TIME := 5.0
const FIRE_RADIUS := 17.0
const FIRE_DMG := 5                # mỗi nửa giây
const FIRE_STEP := 26.0
const FIRE_MAX := 30
const POLE_RADIUS := 26.0          # lao cách cột bao nhiêu thì tính là trúng
const POLE_DAZE := 3.0
const ZONE_RADIUS := 52.0          # ô đánh dấu dưới cần cẩu
const CRANE_FALL := 0.5
const CRANE_CD := 9.0              # cẩu container mới lên
const CRANE_DAZE := 3.0
const CRANE_DMG := 30              # người chơi đứng dưới container

# --- Tiền và xưởng ---
const PC_KILL := [5, 7, 9, 10, 10, 12, 10, 11, 10, 11, 14]                     # zombie thường, nhanh, nổ
const PAID_K := [1.6, 1.0, 1.0, 1.0]             # một mình thì nhiều zombie được trả tiền hơn
const PC_SHARE := [1.0, 0.65, 0.43, 0.31]        # theo số người, để thu nhập mỗi người như nhau
const TF_ROUND := [50, 60, 80, 70, 0, 60, 70, 80, 80, 0]
const BONUS_MAX := 40
const WORK_KILL := 0.4                         # điểm đóng góp, 1 điểm = 1 PC
const WORK_SAVE := 10.0
const WORK_BLOCK := 0.06                       # mỗi sát thương khiên hoặc mồi chịu thay
const WORK_TRAP := 4.0
const WORK_SWITCH := 8.0                       # bật cầu dao, hồi cột điện, thả container
const WORK_FIX := 0.07                         # mỗi HP máy phát điện sửa được
const SHOP := ["Medkit", "Áo giáp", "Lựu đạn"]
const SHOP_COST := [40, 55, 30]
const SHOP_TEXT := ["Tự hồi 60 HP, mang tối đa 3", "Đỡ thay 50 sát thương. Đang mặc giáp nặng thì vá thêm 50", "Nổ diện rộng, mang tối đa 3"]
const KENZA_CRAFT := 0.8                      # Kenza chế tạo rẻ hơn
const VEST_MAX := 50
const VEST_HEAVY := 100
const NADE_MAX := 3
const NADE_RANGE := 200.0
const NADE_DMG_PLAYER := 16
const UPG := ["Súng cả đội", "Máy phát điện", "Túi cứu thương", "Kho chung"]
const UPG_COST := [[70, 110, 150], [50, 80], [60, 90], [30, 50, 80]]
const UPG_TEXT := ["Đạn mạnh hơn 15% mỗi cấp", "Máy thêm 25% máu mỗi cấp", "Cứu và dùng Medkit nhanh hơn 20%, hồi thêm 15 HP mỗi cấp", "Từ 20 ô lên 30, 45, 60 ô"]
const UPG_GUN := 0.15
const UPG_GEN := 0.25
const UPG_REVIVE := 0.2
const UPG_REVIVE_HP := 15

# --- Tiến trình lâu dài (design/1.0-tien-trinh.md) ---
const PRINT_NAME := ["Shotgun", "Tiểu liên", "Súng ngắm", "Mìn", "Giáp nặng", "Balo cấp 2", "Balo cấp 3", "Súng phun lửa", "Băng đạn Súng trường 45 viên", "Ống đạn Shotgun 8 viên", "Băng đạn Tiểu liên 50 viên", "Tay cầm", "Báng súng"]
const PRINT_COST := [60, 60, 70, 35, 55, 40, 70, 60, 45, 40, 40, 35, 50]
const SAFE_POOL := [[1, 3, 11], [0, 5, 8], [2, 4, 12], [6, 10, 9], [], [7, 0, 1], [2, 9, 3], [4, 8, 5], [6, 12, 10, 11]]  # két ở mỗi tầng giữ bản vẽ nào, theo thứ tự. Tầng Boss không có két
const SAFE_WHERE := ["tầng 2", "tầng 1", "tầng 3", "tầng 1", "tầng 3", "tầng 2", "tầng 4", "phòng 1, khu vực 2", "tầng 2", "tầng 4", "tầng 4", "tầng 1", "tầng 3"]
const SAFE_TIME := [4.0, 3.5, 3.5, 3.5]        # giữ phím bao lâu để mở két, theo số người
const LEGACY_DIFF := [1.0, 1.4, 1.8]           # RP và kinh nghiệm theo độ khó
const RP_FLOOR := [10, 12, 14, 16, 40, 12, 14, 16, 18, 60]
const RP_DOC := 8
const RP_SAMPLE := 6
const RP_SPARE := 12                           # két có bản vẽ đã biết
const SAMPLE_PRINT := 0.25                     # tỷ lệ tinh anh rơi bản vẽ thay cho mẫu vật
const TF_PER_RP := 5                           # sau Boss: bấy nhiêu TF đổi 1 RP
const TF_RP_MAX := 20
const LABS := ["Vũ khí", "Sinh tồn", "Kỹ thuật"]
const LAB_TEXT := ["Đạn mạnh hơn 3% mỗi cấp", "Bớt 3% sát thương phải nhận, được cứu dậy thêm 8 HP mỗi cấp", "Chế tạo rẻ hơn 5%, 15% cơ hội nhặt thêm 1 nguyên liệu mỗi cấp"]
const LAB_COST := [50, 90, 140]
const LAB_GUN := 0.03
const LAB_TAKEN := 0.03
const LAB_REVIVE_HP := 8
const LAB_CRAFT := 0.05
const LAB_LOOT := 0.15
const XP_FLOOR := [10, 10, 10, 10, 25, 12, 12, 12, 12, 0]
const XP_COST := [10, 10, 15, 15, 20, 20, 25, 25, 30, 30]  # tối đa 10 điểm, không đủ để nâng hết nên phải chọn
const SK_MAX := 3
const SK_K := [0.04, 0.06, 0.06, 0.07]
const SK := ["Máu", "Thể lực", "Sức mang", "Cứu nhanh"]
const SK_TEXT := ["Thêm 4% máu tối đa mỗi cấp", "Thêm 6% thể lực mỗi cấp", "Mang nặng thêm 6% mỗi cấp", "Cứu đồng đội nhanh hơn 7% mỗi cấp"]
const SK_OWN := [["Khiên dày", "Dựng khiên nhanh"], ["Nạp thiết bị nhanh", "Thiết bị bền"], ["Giận lâu", "Dễ nổi giận"], ["Chạy lâu", "Hồi sức nhanh"]]
const SK_OWN_TEXT := [["Khiên thêm 10% máu mỗi cấp", "Khiên hồi nhanh hơn 6% mỗi cấp"], ["Thiết bị nạp nhanh hơn 6% mỗi cấp", "Kẹp, mồi và choáng lâu hơn 10% mỗi cấp"], ["Cuồng nộ dài hơn 7% mỗi cấp", "Thanh cuồng nộ đầy nhanh hơn 8% mỗi cấp"], ["Adrenaline dài hơn 7% mỗi cấp", "Adrenaline hồi nhanh hơn 6% mỗi cấp"]]
const SK_OWN_K := [[0.1, -0.06], [-0.06, 0.1], [0.07, 0.08], [0.07, -0.06]]
const REWARD_RP := [30, 18, 13, 10]            # phần thưởng cho đội, mỗi người chọn được bấy nhiêu, theo số người
const REWARD_XP := 20
const KITS := ["Vốn khởi đầu", "Đồ phòng thân", "Thùng nguyên liệu"]
const KIT_TEXT := ["Lần chơi sau bắt đầu với thêm 70 PC", "Lần chơi sau có sẵn áo giáp và 2 lựu đạn", "Lần chơi sau có thêm 10 sắt vụn, 6 linh kiện, 4 hóa chất"]
const KIT_PC := 70
const KIT_MATS := [10, 6, 4]

# --- Phoenix Core ---
const CORE_AFTER := 3          # xuất hiện ở phòng nghỉ sau tầng này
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

# --- Khu vực 2: Đầm Lầy Độc (design/1.2-dam-lay-doc.md) ---
const DOOR_TIME := 0.9             # đủ người trước cửa lớn bao lâu thì cửa mở
const TOX_FILL := 6.0             # đứng trong khí độc bao lâu thì thanh độc đầy
const TOX_FADE := 10.0              # ra chỗ thoáng bao lâu thì hết
const TOX_DMG := 3                 # đầy rồi thì mất bấy nhiêu máu mỗi nửa giây
const TOX_SUIT := 0.6              # mặc áo chống độc thì ngấm chậm lại
const TOX_USED := 0.7              # từ phòng 4 cả bốn người đã quen với độc. Game không báo
const TOX_DOWN := 1.4              # đầy độc thì máu chảy nhanh hơn lúc gục
const MUD_SPEED := [0.82, 0.82, 0.82, 0.94]   # đi trong bùn, theo nhân vật: Renna quen chạy nên ít bị chậm
const MUD_ROLL := 0.72
const DEEP_SPEED := 0.6
const CLOUD_MAX := 2               # số đám khí lớn cùng lúc
const LEAK_FIRST := 24.0           # rò khí ngẫu nhiên: lần đầu, rồi cách nhau
const LEAK_GAP := [26.0, 40.0]
const LEAK_WARN := 2.0
const LEAK_TIME := 11.0
const LEAK_RADIUS := 72.0
const LEAK_TOX := 0.9
const SPORE_RADIUS := 40.0         # Kẻ Mang Bào Tử nổ
const SPORE_TIME := 6.0
const SPORE_TOX := 1.2
const PUFF_RADIUS := 27.0          # đạn của Kẻ Phun Độc
const PUFF_TIME := 4.0
const PUFF_TOX := 1.5
const PUFF_MAX := 3
const PUFF_DMG := 6
const GOO_TAKEN := 0.6             # Kẻ Nhầy: súng nào cũng chỉ còn bấy nhiêu sát thương, trừ lửa
const BURN_TIME := 2.0             # bắt lửa xong còn cháy bao lâu
const BURN_DMG := 6                # mỗi nửa giây
const FLAME_TIME := 6.0            # vùng lửa của thùng dầu và lựu đạn lửa
const FLAME_RADIUS := 44.0
const FLAME_DMG := 18              # lên zombie, mỗi nửa giây
const FLAME_HURT := 9              # lên người chơi: bằng nửa
const BARREL_HP := 34
const BARREL_BACK := 28.0          # thùng dầu nổ rồi bao lâu thì có thùng khác
# Kẻ Vùi Bùn
const LURK_SEE := 170.0
const LURK_SPEED := 46.0
const LURK_WARN := 0.6
const LURK_REACH := 19.0
const LURK_DMG := 6
const LURK_TAPS := [6, 12, 15, 15]
const LURK_REST := 3.2
const LURKERS := [3, 6, 8, 10]
const LURK_BACK := 14.0
# Kẻ Tái Sinh
const REV_PACE := [1.35, 1.12, 1.0, 1.0]
const REV_HP := [800.0, 1400.0, 2100.0, 2900.0]
const REV_WEAK := 0.5              # con được thả thêm giữa phòng
const REV_HUNT := 0.75             # con ở phòng 4
const STALK_CROWD := 0.5           # có nó rình thì zombie thường bớt đi
const STALK_FLOOR := 0.6           # đang rình thì không mất quá bấy nhiêu phần máu
const STALK_CD := [17.0, 14.0, 12.0, 11.0]  # lúc rình thì lâu lâu mới đánh một đòn
const REV_ROOT_CD := 9.0           # Rễ đâm: ba nhát liền dưới chân người đứng xa nhất
const REV_ROOT_WARN := 0.8
const REV_ROOT_RADIUS := 25.0
const REV_ROOT_DMG := 12
const REV_LEAP_CD := 16.0          # Bật nhảy: tới chỗ đông người
const REV_LEAP_FAR := 330.0
const REV_LEAP_RADIUS := 60.0
const REV_GOO := 0.55              # còn lớp nhầy thì súng chỉ gây bấy nhiêu
const REV_SOFT := 8.0              # bị đốt thì mất lớp nhầy bao lâu
const REV_LIE := 7.0               # hết máu thì nằm bao lâu rồi đứng dậy
const REV_BACK := [0.35, 0.25, 0.2]  # đứng dậy với bấy nhiêu phần máu
const REV_LIVES := [1, 1, 1, 2]    # đứng dậy được mấy lần, theo số người
const REV_SPEED := 46.0
const REV_SLAM_WARN := 1.1
const REV_SLAM_RADIUS := 52.0
const REV_SLAM_DMG := 18
const REV_SLAM_CD := 5.0
const REV_SLAM_FAR := 190.0
const REV_SWEEP_WARN := 0.85
const REV_SWEEP_RADIUS := 70.0
const REV_SWEEP_DMG := 15
const REV_SWEEP_CD := 5.5
const REV_SPRAY_WARN := 1.05
const REV_SPRAY_FAR := 165.0
const REV_SPRAY_ARC := 0.5         # nửa góc quạt
const REV_SPRAY_DMG := 10
const REV_SPRAY_TOX := 0.3
const REV_WEB := [1.0, 1.6, 2.2, 2.2]  # dính nhớt bao lâu
const REV_WAIT := [10.0, 7.0, 5.0, 4.0]  # hết ổ rồi thì được nghỉ bao lâu trước khi nó trồi lên
const REV_SPRAY_CD := 8.0
const REV_CRY := 21.0              # gọi thêm quái
const REV_CRY_N := 5
# Phòng 1: Trạm kiểm soát
const BOTTLES := 3
const EVENT_N := 10                # đàn kéo tới trong mỗi sự kiện (4 người)
const BURST_TIME := 20.0           # vỡ ống: phải giữ vòng khí sạch bao lâu
const BURST_RADIUS := 66.0
const BURST_SMOKE := 185.0
const BURST_END := 40.0            # vòng sạch thu lại còn bấy nhiêu
const BURST_TOX := 2.6
const SHUT_TIME := [12.0, 26.0, 26.0, 26.0]   # sập cửa: tự mở sau bao lâu
const CRANK_NEED := [5, 6, 7, 8]   # phải bấm đúng nhịp mấy lần
const CRANK_SPEED := 0.95          # vòng mỗi giây
const CRANK_WIDTH := 0.17
const LEAKY := [0.12, 0.19, 0.19, 0.19]  # bình rò: người cầm ngấm bấy nhiêu mỗi giây
const TRAIL_GAP := 0.5             # và để lại vệt khói sau lưng
const ROOT_NEED := [4.0, 5.0, 6.0, 7.0]
const PODS := [2, 3, 4, 4]
const POD_HP := 70
const PURGE_TIME := 40.0
const PURGE_GAP := [0.62, 0.34]    # giây giữa hai zombie lúc đầu và lúc cuối (4 người)
const PURGE_FOG := 170.0           # đám khí chặn cửa rộng bao nhiêu lúc đầu
const CLOG_AT := [31.0, 21.0, 11.0]
const CLOG_PRESS := 3.2            # ba lần nghẹt là ba mini game khác nhau: xoay ống, canh kim, giữ áp suất
const PIPE_TIME := 14.0
const SEQ_BEAT := 0.62
const RELAPSE := 5.0               # làm sai thì khói tràn vào lại, phải giữ thêm bấy nhiêu giây
# Phòng 2: Hồ nước độc. Cả đội sống trên thuyền
const GATES := 3
const WIRE_SLOW := 0.5              # kẽm gai trên con đường chìm
const WATER_TOX := 2.0             # rơi xuống nước thì ngấm rất nhanh
const SAIL_TIME := 15.0            # một chặng
const BOARD_WAIT := 14.0           # chờ người lên thuyền lâu nhất bấy nhiêu giây
const WHEEL_NEED := [5.0, 7.0, 7.0, 8.0]
const WHEEL_BOTH := 3              # từ bấy nhiêu người thì phải giữ hai kim cùng lúc
const CLIMB := 0.9                 # zombie bám mạn thuyền bao lâu mới trèo lên được
const PLUG_NEED := 2.0             # nối máy bơm
const PUMP_TIME := 30.0
const BOAT_HP := 900.0
const BOAT_TAKEN := [0.42, 0.45, 0.52, 0.6]
const BOAT_FIX := 26.0
const BOAT_GAP := [1.0, 0.62, 0.5] # giây giữa hai zombie khi thuyền chạy, khi đỗ ở cổng, khi bơm nước (4 người)
const BOAT_EASE := [1.4, 1.35, 1.15, 1.0]   # ít người thì vừa mở cổng vừa giữ thuyền: zombie ra thưa hơn
const BOAT_WAVES := 10.0            # đỗ ở cổng: zombie trèo dồn dập chừng này giây rồi thưa đi, để có lúc rời thuyền
const BOAT_LULL := [8.0, 5.0, 4.0, 3.0]
const BOAT_SIEGE := 0.35
const BOAT_WAVE := 9               # đàn kéo tới khi thuyền vừa đỗ, và khi mở cổng
# Phòng 3: Đầm lầy
const NESTS := 3
const NEST_NEED := [3.6, 5.0, 5.5, 6.5]   # phải đốt bao nhiêu giây
const NEST_COOL := 10.0            # tắt lửa bấy nhiêu giây thì vỏ liền lại
const NEST_HEAL := [0.1, 0.18, 0.25, 0.25]
const NEST_CALL := 5              # đàn ùa ra khi ổ bị đốt, và khi còn một nửa
const NEST_REST := 7.0
const NEST_NEAR := 200.0           # phải có người ở gần thì ổ mới cháy
const NEST_EYES := [2, 3, 3, 4]    # cháy được một phần ba thì khép vỏ, bắn vỡ mắt nhầy mới mở ra
const EYE_HP := 62
const NEST_FLARE := 4.5            # mở vỏ ra thì lửa bùng lại bấy nhiêu giây
const LASH_CD := [5.2, 4.8, 3.9, 3.3]  # rễ quật quanh ổ
const LASH_NEAR := 120.0
const LASH_WARN := 0.85
const LASH_RADIUS := 27.0
const LASH_DMG := 14
const NEST_SPIT_CD := 7.0          # phun nhầy vào người đang đốt
const NEST_GAP := 8.0              # ổ còn sống thì cứ bấy nhiêu giây lại đẻ thêm (4 người)
const KEG_BACK := 9.0
const KEGS := 2
# Phòng 4: Trạm nghiên cứu
const PYLONS := 3
const LAMP_RADIUS := [96.0, 100.0, 94.0, 90.0]
const PYLON_RADIUS := 128.0        # trụ chạy thì quanh nó sạch khói
const HAND_NEED := [5.0, 6.0, 7.0, 7.0]
const HAND_BOTH := 3
const STAND_TIME := [14.0, 15.0, 17.0, 17.0]
const PYLON_N := 9
const PYLON_HINT := 75.0
const FOG_TOX := 0.6               # khói phòng 4, ngoài vòng đèn
const FLICKER := 0.72              # trụ đầu: đèn lọc chập chờn, vòng sạch co lại
const ROOTED := 0.3                # trụ thứ hai: còn rễ quấn thì sửa rất chậm
# Sự kiện chung: mỗi phòng nhiều nhất một
const EVENT_ODDS := 0.75
const SWALLOW_AT := [35.0, 70.0]   # Khói nuốt phòng: tới trong khoảng này
const SWALLOW_WARN := 5.0
const SWALLOW_TIME := 20.0
const SWALLOW_R := [92.0, 88.0, 84.0, 84.0]
const SWALLOW_TOX := 1.8
const SWALLOW_N := 18              # đàn từ bốn phía (4 người)
const DEBT := [4, 6, 8, 10]        # Nợ nhầy: hạ bấy nhiêu Kẻ Nhầy thì con mẹ tới
const TARS := [1, 3, 4, 4]         # Kẻ Bọc Nhựa: mỗi phòng bấy nhiêu con, ra từng con một
const TAR_FIRST := 30.0
const TAR_GAP := 24.0
const TAR_BURN := 15               # nhựa bắt lửa thì cháy tới chết
const FOG_SEE := 78.0              # nhìn xa bao nhiêu khi không có đèn lọc

# --- The Mireborn (design/1.4-the-mireborn.md). Mảng bốn số là theo số người chơi. ---
const MB_SHARE := [0.05, 0.45, 0.10, 0.40]        # mỗi giai đoạn chiếm bao nhiêu phần thanh máu
const MB_POOL := [2600.0, 3400.0, 5200.0, 31000.0]  # máu thật của từng giai đoạn khi đủ 4 người
const MB_TEAM := [0.2, 0.6, 0.82, 1.0]
const MB_GOO := 0.25                              # tay còn lớp nhầy thì đạn chỉ ăn bấy nhiêu
const MB_THICK := 0.1                             # thân còn nguyên lớp nhầy thì gần như bắn không thủng
const MB_SLAM_R := 45.0
const MB_SLAM_DMG := 26
const MB_LIGHT := 0.55                            # Kẻ Tái Sinh còn sống thì đòn của Boss nhẹ đi
const MB_BUBBLE := 1.2                            # bọt sủi bao lâu rồi tay mới đập
const MB_HAND_CD := [3.6, 2.5, 2.1, 1.9]
const MB_STUCK := 3.0
const MB_PULL := 4.0                              # bắn nhiều thì kéo được Boss chú ý bấy nhiêu giây
const MB_PULL_CD := 8.0
const MB_PULL_NEED := [160.0, 160.0, 150.0, 140.0]
const MB_REV := [0.36, 0.55, 0.6, 0.6]             # Kẻ Tái Sinh trong trận này so với con ở phòng 3
const MB_MOB := [[8.5, 5.0, 4.0, 3.2], [10.5, 5.4, 4.2, 3.4], [11.0, 6.0, 4.8, 3.8], [17.0, 10.0, 8.0, 6.5]] # giây giữa hai con quái nhỏ, theo giai đoạn
const MB_MOB_CAP := [5, 7, 10, 13]
const MB_CALM := 14.0                             # sang giai đoạn mới thì được thở bao lâu trước khi có quái
const MB_SAVE := 8.0                              # kéo người đã bị loại dậy: 1 Medkit và bấy nhiêu giây
# Thanh Nổi điên
const RAGE_LEFT := 8.0
const RAGE_ROLL := 12.0
const RAGE_CAP := 15.0                            # mỗi đòn cộng tối đa bấy nhiêu cho cả đội
const RAGE_HURT := -10.0
const RAGE_MAX := 2                               # mỗi giai đoạn
# Giai đoạn 1
const MB_DIVE := [25.0, 20.0, 18.0, 18.0]
const MB_COIL := 20.0
const MB_STEPS := 3
const MB_BACK := 0.3                              # còn đứng trên bệ lúc Boss trở lại: mất bấy nhiêu phần máu
# Giai đoạn 2
const MB_WELD := [6.0, 7.0, 8.0, 9.0]
const MB_GAUGE := [5.0, 7.0, 7.0, 8.0]
const MB_SHOTS := 3                               # một bình nhiên liệu bắn được mấy phát
const MB_TURN := 1.9
const MB_RELOAD := 1.1
const MB_SEEN := 2.0
const MB_UP := [8.0, 5.8, 5.0, 5.0]
const MB_HITS := 3
const MB_BANG := 0.05                             # một phát pháo trúng: bấy nhiêu phần máu của giai đoạn
const MB_ASHORE := 10.0
const MB_TURTLES := [2, 3, 4, 5]
const MB_TURTLE_HP := [170.0, 190.0, 200.0, 210.0]
const MB_SHELL_R := 21.0
const MB_FLOAT := 12.0                            # một người đứng thì mai nổi bao lâu
const MB_SINK := 3.0                              # hai người thì bao lâu
const MB_HUNT := 24.0                             # chờ hạ rùa tối đa bao lâu rồi quét
const MB_RAISE := 4.0
const MB_WASH := 0.7                              # trúng cú quét cả sân: mất bấy nhiêu phần máu và đầy độc
const MB_WASH_TIME := 2.6
const MB_FUEL := 9.0
# Giai đoạn 3
const MB_QUIET := 12.0                            # chưa quét tay trong bấy nhiêu giây đầu
const MB_WALL := [2, 2, 2, 3]
const MB_SWIPE_WARN := 1.25
const MB_SWIPE_SPEED := 300.0
const MB_SWIPE_DMG := 22
const MB_WIND := [8, 11, 14, 16]
const MB_DRAIN := [25.0, 35.0, 40.0, 40.0]
const MB_HAUL := [0.55, 0.62, 0.62, 0.62]
const MB_LADEN := 1.7                             # cả đội đều đang khiêng thì đòn thưa đi bấy nhiêu lần
const MB_DRAG := 0.5                              # đội đông mà chỉ một người khiêng
# Giai đoạn 4
const MB_SPEED := 30.0
const MB_REACH := 112.0
const MB_ATK := [3.0, 2.1, 1.8, 1.6]
const MB_QUAKE_GAP := 1.2
const MB_QUAKES := 6
const MB_TIRED := 5.0
const MB_STORM_AT := 0.25
const MB_STORM := 15.0
const MB_SAFE_R := [58.0, 62.0, 70.0, 78.0]
const MB_VENOM := 20                              # độc tím: chạm vào là mất ngay, rồi mất thêm bấy nhiêu mỗi giây
const MB_KNOCK := 3.0                             # gục xuống, gõ bốn tiếng
const MB_LAST := 11.0                              # không ai bắn phát cuối thì tự kết thúc

static func reg(n: int) -> int:
	return 1 if n > ROUNDS else 0

## Số thứ tự hiện cho người chơi, 1 tới 5 ở mỗi khu vực.
static func local(n: int) -> int:
	return (n - 1) % ROUNDS + 1

static func spot(n: int) -> String:
	return "%s %d" % ["Phòng" if n > ROUNDS else "Tầng", local(n)]
