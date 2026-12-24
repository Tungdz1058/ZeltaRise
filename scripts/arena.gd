class_name Arena
extends Node2D
## Bản đồ Industrial Ruins: dữ liệu ô, va chạm, tìm đường và phần nhìn.
const W := 64
const H := 44
const T := 16
enum { FLOOR, WALL, CRATE, RED, BLUE, MACHINE, BOX }

var grid := PackedByteArray()
var solid := PackedByteArray()
var deco := PackedByteArray()
var boxes: Array = []           # container: [ô x, ô y, màu]
const GEN := Vector2(512, 356)   # chân máy phát điện giữa sân
const GEN_SIZE := Vector2(25, 14)
const SUPPLY := Vector2(512, 398) # chỗ đồ tiếp tế ở khu nghỉ

var gates: Array[Vector2] = []  # chỗ zombie chui lên
var starts: Array[Vector2] = []
var lamps: Array[Vector2] = []
var _nb: Array[PackedInt32Array] = []
var _nb_big: Array[PackedInt32Array] = []  # cho Boss: thùng và máy nhỏ không cản được
var big := PackedByteArray()

func _init() -> void:
	grid.resize(W * H)
	deco.resize(W * H)
	solid.resize(W * H)
	_build()
	big.resize(W * H)
	for i in W * H:
		solid[i] = 1 if grid[i] != FLOOR else 0
		big[i] = 1 if grid[i] == WALL or grid[i] == BOX else 0
	_nb = _links(solid)
	_nb_big = _links(big)

func _links(solid: PackedByteArray) -> Array[PackedInt32Array]:
	var all: Array[PackedInt32Array] = []
	for i in W * H:
		var n := PackedInt32Array()
		if solid[i] == 0:
			for o: int in [1, -1, W, -W]:
				if solid[i + o] == 0:
					n.append(i + o)
			for o: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if solid[i + o.x + o.y * W] == 0 and solid[i + o.x] == 0 and solid[i + o.y * W] == 0:
					n.append(i + o.x + o.y * W)
		all.append(n)
	return all

func _rect(x: int, y: int, w: int, h: int, v: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			grid[j * W + i] = v

func _room(x: int, y: int, w: int, h: int, doors: Array) -> void:
	_rect(x, y, w, 1, WALL)
	_rect(x, y + h - 1, w, 1, WALL)
	_rect(x, y, 1, h, WALL)
	_rect(x + w - 1, y, 1, h, WALL)
	for d: Array in doors:
		_rect(d[0], d[1], d[2], d[3], FLOOR)

func _box(x: int, y: int, c: int) -> void:
	_rect(x, y, 4, 2, BOX)
	boxes.append([x, y, c])

func _build() -> void:
	_rect(0, 0, W, 2, WALL)
	_rect(0, H - 2, W, 2, WALL)
	_rect(0, 0, 2, H, WALL)
	_rect(W - 2, 0, 2, H, WALL)
	# Xưởng (trái trên), kho (phải trên), trạm điện (trái dưới), văn phòng đổ nát (phải dưới)
	_room(7, 6, 15, 10, [[13, 15, 3, 1], [21, 9, 1, 3], [7, 10, 1, 2]])
	_room(42, 6, 15, 10, [[48, 15, 3, 1], [42, 9, 1, 3], [56, 10, 1, 2]])
	_room(7, 28, 15, 10, [[13, 28, 3, 1], [21, 32, 1, 3], [12, 37, 3, 1]])
	_room(42, 28, 15, 10, [[48, 28, 4, 1], [42, 32, 1, 3], [49, 37, 3, 1], [56, 33, 1, 3]])
	for b: Array in [[27, 8, 0], [33, 11, 1], [26, 33, 1], [34, 35, 0], [24, 20, 1], [36, 23, 0], [4, 21, 0], [56, 21, 1]]:
		_box(b[0], b[1], b[2])
	for p: Array in [[10, 8, MACHINE], [11, 8, MACHINE], [16, 8, MACHINE], [17, 8, MACHINE], [10, 12, CRATE], [18, 13, CRATE],
			[45, 8, CRATE], [46, 8, CRATE], [45, 9, CRATE], [52, 8, CRATE], [53, 8, CRATE], [53, 12, BLUE], [46, 13, BLUE],
			[10, 31, MACHINE], [10, 34, MACHINE], [17, 31, MACHINE], [17, 34, RED], [18, 35, RED],
			[45, 31, CRATE], [52, 31, CRATE], [52, 34, BLUE], [46, 35, CRATE],
			[30, 5, RED], [35, 5, CRATE], [24, 12, CRATE], [39, 14, RED], [40, 14, RED], [24, 26, BLUE], [38, 30, CRATE],
			[30, 39, CRATE], [31, 39, CRATE], [40, 38, RED], [15, 20, CRATE], [16, 20, CRATE], [15, 24, RED], [48, 19, CRATE],
			[47, 24, CRATE], [48, 24, BLUE], [30, 17, CRATE], [33, 27, CRATE], [4, 12, BLUE], [59, 31, RED], [4, 33, CRATE], [59, 14, CRATE]]:
		grid[p[1] * W + p[0]] = p[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for i in W * H:
		var r := rng.randf()
		deco[i] = 1 if r < 0.05 else 2 if r < 0.07 else 5 if r < 0.12 else 0
	for g: Vector2i in [Vector2i(3, 3), Vector2i(31, 2), Vector2i(60, 3), Vector2i(2, 18), Vector2i(60, 18),
			Vector2i(2, 27), Vector2i(60, 27), Vector2i(3, 40), Vector2i(32, 40), Vector2i(60, 40)]:
		gates.append(Vector2(g) * T + Vector2(T, T * 0.5 + 4))
		deco[g.y * W + g.x] = 3
		deco[g.y * W + g.x + 1] = 3
	for x in range(28, 36):
		deco[19 * W + x] = 4
		deco[25 * W + x] = 4
	for s: Vector2i in [Vector2i(30, 21), Vector2i(33, 21), Vector2i(30, 23), Vector2i(33, 23)]:
		starts.append(cell_pos(s.y * W + s.x))
	for l: Vector2i in [Vector2i(14, 11), Vector2i(49, 11), Vector2i(14, 33), Vector2i(49, 33), Vector2i(32, 22)]:
		lamps.append(Vector2(l) * T)

# ---------- Truy vấn ----------
func cell(p: Vector2) -> int:
	return clampi(int(p.y / T), 0, H - 1) * W + clampi(int(p.x / T), 0, W - 1)

func cell_pos(c: int) -> Vector2:
	return Vector2((c % W) * T + 8, (c / W) * T + 10)

func is_solid(x: float, y: float) -> bool:
	var i := int(y / T) * W + int(x / T)
	return i < 0 or i >= W * H or solid[i] == 1

func blocked(x: float, y: float, r: float) -> bool:
	return is_solid(x - r, y - r * 0.6) or is_solid(x + r, y - r * 0.6) or is_solid(x - r, y + 1.0) or is_solid(x + r, y + 1.0)

func slide(p: Vector2, d: Vector2, r: float) -> Vector2:
	if not blocked(p.x + d.x, p.y, r):
		p.x += d.x
	if not blocked(p.x, p.y + d.y, r):
		p.y += d.y
	return _around_gen(p, d)

## Khoảng cách tới máy phát điện, tính theo hình bầu dục: dưới 1 là ở trong máy.
func gen_dist(p: Vector2) -> float:
	return ((p - GEN) / GEN_SIZE).length()

func _around_gen(p: Vector2, d: Vector2) -> Vector2:
	var k := gen_dist(p)
	if k >= 1.0:
		return p
	var out := (p - GEN) / GEN_SIZE
	out = out.normalized() if k > 0.01 else Vector2.DOWN
	var side := out.orthogonal()  # đi thẳng vào máy thì trượt vòng qua
	out = (out + side * signf(side.dot(d) + 0.001) * d.length() * 0.05).normalized()
	return GEN + out * GEN_SIZE * 1.001

## Boss di chuyển: giẫm qua thùng nhỏ, chỉ tường, container và máy phát điện cản được.
func slide_big(p: Vector2, d: Vector2) -> Vector2:
	var q := Vector2(p.x + d.x, p.y)
	if not _big_hit(q):
		p = q
	q = Vector2(p.x, p.y + d.y)
	if not _big_hit(q):
		p = q
	var out := (p - GEN) / (GEN_SIZE * 1.5)
	if out.length() < 1.0:
		out = (out + out.orthogonal() * 0.05).normalized()
		p = GEN + out * GEN_SIZE * 1.501
	return p

func _big_at(x: float, y: float) -> bool:
	var i := int(y / T) * W + int(x / T)
	return i < 0 or i >= W * H or big[i] == 1

func _big_hit(p: Vector2) -> bool:
	return _big_at(p.x - 7, p.y - 5) or _big_at(p.x + 7, p.y - 5) or _big_at(p.x - 7, p.y + 1) or _big_at(p.x + 7, p.y + 1)

func sees_big(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 7.0) + 1
	for i in n:
		if _big_hit(a.lerp(b, float(i) / n)):
			return false
	return true

func sees(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 6.0) + 1
	var s := (b - a) / n
	for i in n:
		a += s
		if is_solid(a.x, a.y):
			return false
	return true

## Khoảng cách (số bước) từ mọi ô tới đích gần nhất.
func flow(targets: Array[Vector2], for_big := false) -> PackedInt32Array:
	var links := _nb_big if for_big else _nb
	var dist := PackedInt32Array()
	dist.resize(W * H)
	dist.fill(99999)
	var q := PackedInt32Array()
	q.resize(W * H)
	var tail := 0
	for t in targets:
		var c := cell(t)
		if dist[c] != 0:
			dist[c] = 0
			q[tail] = c
			tail += 1
	var head := 0
	while head < tail:
		var c := q[head]
		head += 1
		var d := dist[c] + 1
		for n in links[c]:
			if dist[n] > d:
				dist[n] = d
				q[tail] = n
				tail += 1
	return dist

func next_step(f: PackedInt32Array, p: Vector2, for_big := false) -> Vector2:
	var c := cell(p)
	var best := f[c]
	var to := c
	for n in (_nb_big if for_big else _nb)[c]:
		if f[n] < best:
			best = f[n]
			to = n
	return cell_pos(to)

# ---------- Phần nhìn ----------
func draw_into(world: Node2D) -> void:
	z_index = -10
	for cy in 4:
		for cx in 4:
			var ch := FloorChunk.new()
			ch.arena = self
			ch.at = Vector2i(cx * 16, cy * 11)
			add_child(ch)
	var props: Texture2D = load("res://assets/img/props.png")
	for i in W * H:
		var g := grid[i]
		if g == FLOOR or g == BOX:
			continue
		var x := i % W
		var y := i / W
		var k := 0
		if g == WALL:
			k = 1 if y < H - 1 and grid[i + W] != WALL else 0
		else:
			k = g
		var s := Sprite2D.new()
		s.texture = props
		s.region_enabled = true
		s.region_rect = Rect2(k * 16, 0, 16, 28)
		s.centered = false
		s.offset = Vector2(0, -28)
		s.position = Vector2(x * T, (y + 1) * T)
		world.add_child(s)
	var ct: Texture2D = load("res://assets/img/containers.png")
	for b: Array in boxes:
		var s := Sprite2D.new()
		s.texture = ct
		s.region_enabled = true
		s.region_rect = Rect2(b[2] * 64, 0, 64, 44)
		s.centered = false
		s.offset = Vector2(0, -44)
		s.position = Vector2(b[0] * T, (b[1] + 2) * T)
		world.add_child(s)

class FloorChunk extends Node2D:
	var arena: Arena
	var at: Vector2i
	var tex: Texture2D = load("res://assets/img/floor.png")
	func _draw() -> void:
		for y in range(at.y, at.y + 11):
			for x in range(at.x, at.x + 16):
				draw_texture_rect_region(tex, Rect2(x * T, y * T, T, T), Rect2(arena.deco[y * W + x] * T, 0, T, T))
