class_name Gear
## Túi đồ, súng đang mang, chế tạo và kho chung. Chỉ chạy trên host. Phép tính nằm ở Items.

static func cap(p: Sim.P) -> int:
	return Tuning.PACK_CAP[p.pack]

static func store_cap(s: Sim) -> int:
	return Tuning.STORE_CAP[s.bank.upg[Bank.CHEST]]

## Cho người chơi n món loại i, trả về số món nhận được (túi đầy hoặc chạm mức tối đa thì ít hơn).
static func give(p: Sim.P, i: int, n: int) -> int:
	var k := Items.room(p.bag, i, clampi(Items.limit(i, p.fit) - p.bag[i], 0, maxi(0, n)), cap(p))
	p.bag[i] += k
	p.stir = p.stir or k > 0
	return k

static func _no(p: Sim.P, why: String) -> void:
	Net.send_event(["nope", p.slot, why])

## Những gì máy khách cần biết về túi của một người.
static func describe(p: Sim.P) -> Dictionary:
	return {"guns": p.guns.duplicate(), "mags": p.mags.duplicate(), "gv": p.gv, "loads": p.loads, "bag": p.bag.duplicate(), "pack": p.pack, "heavy": p.heavy, "packs": p.packs, "suit": p.suit, "fit": p.fit.duplicate()}

static func step(s: Sim) -> void:
	for p in s.ps:
		if p.stir:
			p.stir = false
			for g in 5:   # mất súng thì mất luôn phụ kiện đã lắp
				if p.fit[g] and not g in p.guns and p.bag[Items.gun(g)] < 1:
					p.fit[g] = 0
			Net.send_event(["bag", p.slot, describe(p)])

# ---------- Súng ----------
## Máy khách nạp đạn xong: trừ đạn dự trữ. Số lần nạp dùng để máy khách biết host đã tính tới đâu.
static func loaded(p: Sim.P, g: int, n: int) -> void:
	p.loads += 1
	p.stir = true
	if g in p.guns:
		p.bag[Items.ammo(g)] = maxi(0, p.bag[Items.ammo(g)] - clampi(n, 0, Items.mag(g, p.fit)))

## Bù đạn khi qua tầng.
static func refill(p: Sim.P) -> void:
	for g: int in p.guns:
		if g >= 0:
			give(p, Items.ammo(g), ceili(Items.reserve(g, p.fit) * Tuning.REFILL) - p.bag[Items.ammo(g)])

## Nhặt hộp đạn: khẩu đang cầm được nhiều hơn khẩu còn lại.
static func ammo_box(p: Sim.P) -> int:
	var got := 0
	for k in 2:
		var g: int = p.guns[k]
		if g >= 0:
			var n := give(p, Items.ammo(g), ceili(Tuning.G_BOX[g] * (1.0 if k == p.gi else Tuning.G_BOX_SIDE)))
			got = n if k == p.gi or got == 0 else got
	return got

static func low(p: Sim.P) -> bool:
	for k in 2:
		var g: int = p.guns[k]
		if g >= 0 and p.mags[k] + p.bag[Items.ammo(g)] > Tuning.G_MAG[g] * 0.8:
			return false
	return true

static func _unload(p: Sim.P, k: int) -> void:
	if p.guns[k] >= 0:
		give(p, Items.ammo(p.guns[k]), p.mags[k])
	p.mags[k] = 0

## Ở phòng nghỉ thì khẩu mới cầm lên được nạp luôn.
static func _load(s: Sim, p: Sim.P, k: int) -> void:
	var g: int = p.guns[k]
	if g >= 0 and s.phase != Sim.PLAY:
		var n := mini(Items.mag(g, p.fit) - p.mags[k], p.bag[Items.ammo(g)])
		p.bag[Items.ammo(g)] -= n
		p.mags[k] += n

static func hold(s: Sim, p: Sim.P, k: int, i: int) -> void:
	var g := Items.gun_of(i)
	if g < 0 or p.bag[i] < 1:
		return
	if g == p.guns[1 - k]:
		return _no(p, "Bạn đang mang khẩu này rồi")
	var old: int = p.guns[k]
	if g == old:
		return
	p.bag[i] -= 1
	if old >= 0 and Items.room(p.bag, Items.gun(old), 1, cap(p)) < 1:
		p.bag[i] += 1
		return _no(p, "Túi không còn chỗ cho khẩu vừa thay ra")
	_unload(p, k)
	if old >= 0:
		p.bag[Items.gun(old)] += 1
	p.guns[k] = g
	_load(s, p, k)
	p.gv += 1
	p.stir = true

static func unhold(p: Sim.P, k: int) -> void:
	if p.guns[k] < 0 or p.guns[1 - k] < 0:
		return _no(p, "Phải giữ lại ít nhất một khẩu súng")
	var i: int = Items.gun(p.guns[k])
	if p.bag[i] >= 1 or Items.room(p.bag, i, 1, cap(p)) < 1:
		return _no(p, "Túi không còn chỗ")
	_unload(p, k)
	p.bag[i] += 1
	p.guns[k] = -1
	p.gi = 1 - k
	p.gv += 1
	p.stir = true

# ---------- Thao tác trong bảng ----------
static func act(s: Sim, p: Sim.P, op: int, i: int) -> void:
	if s.phase > Sim.REST or p.state != Sim.NORMAL or p.pin or i < 0 or i >= Items.COUNT:
		return
	if op == Items.UNHOLD:
		if i < 2:
			unhold(p, i)
		return
	var from: Array = s.bank.store if op == Items.TAKE else p.bag
	var n := mini(from[i], Tuning.STACK[i])
	if n < 1:
		return
	match op:
		Items.HOLD_A, Items.HOLD_B:
			hold(s, p, op - Items.HOLD_A, i)
		Items.TOSS:
			p.bag[i] -= n
			p.stir = true
		Items.STORE:
			if s.phase == Sim.REST:
				n = Items.room(s.bank.store, i, n, store_cap(s))
				if n < 1:
					return _no(p, "Kho chung đã đầy")
				p.bag[i] -= n
				s.bank.store[i] += n
				p.stir = true
				s.bank.dirty = true
		Items.TAKE:
			if s.phase == Sim.REST:
				n = give(p, i, n)
				if n < 1:
					return _no(p, "Túi đầy hoặc đã mang tối đa")
				s.bank.store[i] -= n
				s.bank.dirty = true
		Items.BREAK:
			var m := Items.scraps(i, p.chr)
			if s.phase == Sim.REST and m.max() > 0:
				p.bag[i] -= 1
				for k in m.size():
					give(p, Items.mats()[k], m[k])
				p.stir = true
		Items.SELL:
			var c := Items.price(i)
			if s.phase == Sim.REST and c > 0:
				p.bag[i] -= n
				p.pc += c * n
				p.stir = true
				s.bank.dirty = true
		_:
			var q := s.get_p(op - Items.GIVE)
			if q and q != p and q.on:
				if s.phase != Sim.REST and q.pos.distance_to(p.pos) > Tuning.GIVE_RANGE:
					return _no(p, "Đứng gần %s hơn để đưa đồ" % q.name)
				n = give(q, i, n)
				if n < 1:
					return _no(p, "Túi của %s đã đầy" % q.name)
				p.bag[i] -= n
				p.stir = true
				Net.send_event(["gift", p.slot, q.slot, i, n])

static func craft(s: Sim, p: Sim.P, r: int) -> void:
	if s.phase != Sim.REST or p.state != Sim.NORMAL or r < 0 or r >= Items.recipes() or (r == 11 and p.pack >= 3):
		return
	if not Net.legacy.knows(r, p.pack):
		return _no(p, "Chưa có bản vẽ này")
	var c := Items.cost(r, p.chr, p.pack)
	var mats := Items.mats()
	if p.pc < c[0] or range(mats.size()).any(func(k: int) -> bool: return p.bag[mats[k]] < c[k + 1]):
		return
	if r == 15 and p.suit:
		return
	if r == 10 and p.heavy and p.vest >= Tuning.VEST_HEAVY:
		return
	var old := p.bag.duplicate()
	for k in mats.size():
		p.bag[mats[k]] -= c[k + 1]
	var ok := true
	if r < 4 or r == 12:
		ok = _new_gun(s, p, r if r < 4 else Items.FLAME)
	elif r < 8 or r == 13:
		if p.packs >= Tuning.AMMO_PACKS:
			p.bag = old
			return _no(p, "Mỗi phòng nghỉ chỉ chế được %d gói đạn" % Tuning.AMMO_PACKS)
		ok = give(p, Items.made(r), Tuning.AMMO_CRAFT[r - 4 if r < 8 else 4]) > 0
		p.packs += 1 if ok else 0
	elif r < 10 or r == 14:
		ok = give(p, Items.made(r), 1) > 0
	elif r == 10:
		p.heavy = true
		p.vest = Tuning.VEST_HEAVY
	elif r == 15:
		p.suit = true
	else:
		p.pack += 1
	if not ok:
		p.bag = old
		return _no(p, "Túi đầy hoặc đã mang tối đa")
	p.pc -= c[0]
	p.stir = true
	s.bank.dirty = true
	Net.send_event(["made", p.slot, r])

## Lắp phụ kiện k vào súng g. Có bản vẽ rồi thì mỗi lần chơi tốn nguyên liệu một lần.
static func attach(s: Sim, p: Sim.P, g: int, k: int) -> void:
	if s.phase != Sim.REST or p.state != Sim.NORMAL or g < 0 or g > 4 or not k in Items.parts(g) or p.fit[g] & 1 << k:
		return
	if not g in p.guns and p.bag[Items.gun(g)] < 1:
		return
	if not Net.legacy.has(Items.part_print(g, k)):
		return _no(p, "Chưa có bản vẽ này")
	var c := Items.part_cost(k, p.chr)
	if p.pc < c[0] or p.bag[Items.SCRAP] < c[1] or p.bag[Items.ELEC] < c[2]:
		return
	p.pc -= c[0]
	p.bag[Items.SCRAP] -= c[1]
	p.bag[Items.ELEC] -= c[2]
	p.fit[g] |= 1 << k
	var i := p.guns.find(g)
	if k == 0 and i >= 0:
		_load(s, p, i)
		p.gv += 1
	p.stir = true
	s.bank.dirty = true
	Net.send_event(["fitted", p.slot, g, k])

## Súng mới vào tay nếu còn trống một chỗ, không thì vào túi. Kèm một hộp đạn.
static func _new_gun(s: Sim, p: Sim.P, g: int) -> bool:
	if g in p.guns:
		return false
	var k := p.guns.find(-1)
	if k < 0:
		if give(p, Items.gun(g), 1) < 1:
			return false
	else:
		p.guns[k] = g
		p.mags[k] = Tuning.G_MAG[g]
		p.gv += 1
	give(p, Items.ammo(g), Tuning.G_BOX[g])
	return true

# ---------- Trong trận ----------
static func place(s: Sim, p: Sim.P, i: int, at: Vector2) -> void:
	if s.phase != Sim.PLAY or p.state != Sim.NORMAL or p.pin or p.hook or not i in [Items.SPIKE, Items.MINE] or p.bag[i] < 1:
		return
	if not at.is_finite() or at.distance_to(p.pos) > 60.0 or s.arena.is_solid(at.x, at.y):
		return
	var n := 0
	for g in s.gs:
		if g.slot == p.slot and g.kind >= Skills.SPIKES:
			n += 1
	if n >= Tuning.TRAP_ACTIVE:
		return _no(p, "Chỉ đặt được %d bẫy cùng lúc" % Tuning.TRAP_ACTIVE)
	p.bag[i] -= 1
	p.stir = true
	Skills.trap(s, p, Skills.SPIKES if i == Items.SPIKE else Skills.MINE, at)

## Mở thùng đồ: nguyên liệu và đạn văng ra quanh nó. Luôn có một đống sắt vụn vì công thức nào cũng cần.
static func open(s: Sim, p: Sim.P) -> void:
	if s.phase > Sim.REST or p.state != Sim.NORMAL or p.pin or p.carry:
		return
	for id: int in s.drops:
		var d: Array = s.drops[id]
		if d[0] == Sim.D_CRATE and d[1].distance_to(p.pos) < Tuning.USE_RANGE + 8.0:
			s.drops.erase(id)
			Net.send_event(["opened", id, p.slot])
			var a := randf() * TAU
			for k in Tuning.CRATE_PILES + 1:
				var at: Vector2 = d[1] + Vector2.from_angle(a + TAU * k / (Tuning.CRATE_PILES + 1.0)) * 17.0
				s.drop([0, Sim.D_MAT][k] if k < 2 else pick(), d[1] if s.arena.is_solid(at.x, at.y) else at)
			return

## Loại nguyên liệu ngẫu nhiên, dưới dạng mã đồ rơi.
static func pick() -> int:
	var r := randf()
	var mats := Items.mats()
	var mix := Tuning.LOOT_MIX2 if Items.reg else Tuning.LOOT_MIX
	for k in mats.size() - 1:
		r -= mix[k]
		if r < 0.0:
			return Items.pile_of(mats[k])
	return Items.pile_of(mats[-1])
