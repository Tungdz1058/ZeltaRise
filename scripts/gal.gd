extends Node
## Phòng xem hình: đặt vài con trước mặt để soi, chỉ dùng khi phát triển.
var main: Node3D
var _k := 0
func _ready() -> void:
	for z: Zed in main.zeds.duplicate():
		z.queue_free()
	main.zeds.clear()
	main.hud.note_t = 0.0
	var p: Player = main.player
	p.position = Vector3(20, 0, 3.2)
	p.yaw = -PI * 0.5
	var what: String = Dev.a.get("gal", "walk")
	match what:
		"kinds":
			for a: Array in [[0, 23.2, 2.2], [1, 23.4, 3.4], [2, 23.6, 4.4], [0, 26, 2.8], [1, 26.5, 4.0]]:
				var z: Zed = main.spawn(Vector3(a[1], 0, a[2]), a[0])
				z.yaw = -PI * 0.5
				z.st = Zed.CHASE
				z.set_meta("pin", z.position)
		"fat":
			var z: Zed = main.spawn(Vector3(23.0, 0, 3.4), 3)
			z.yaw = -PI * 0.5
			z.st = Zed.CHASE
			z.set_meta("pin", z.position)
			for a: Array in [[25.5, 2.2], [26.0, 4.3]]:
				z = main.spawn(Vector3(a[0], 0, a[1]), 0)
				z.yaw = -PI * 0.5
				z.st = Zed.CHASE
				z.set_meta("pin", z.position)
			p.pitch = -0.08
		"low":
			var z: Zed = main.spawn(Vector3(22.6, 0, 2.5), 0, true)
			z.yaw = -PI * 0.3
			z.set_meta("pin", z.position)
			z = main.spawn(Vector3(23, 0, 4.0), 0)
			z.crawler = true
			z.st = Zed.CHASE
			z.set_meta("pin", z.position)
			p.pitch = -0.35
		"dead":
			for k in 5:
				var z: Zed = main.spawn(Vector3(23.0 + (k % 2) * 1.5, 0, 1.9 + k * 0.7), [0, 1, 0, 2, 0][k])
				z.yaw = -PI * 0.5
				z.st = Zed.CHASE
			p.pitch = -0.2
		"hit":
			var z: Zed = main.spawn(Vector3(21.3, 0, 3.2), 0)
			z.yaw = -PI * 0.5
			z.st = Zed.CHASE
		"leap":
			var z: Zed = main.spawn(Vector3(23.4, 0, 2.6), 2)
			z.yaw = -PI * 0.45
			z.st = Zed.CHASE
			z.set_meta("pin", z.position)
			z = main.spawn(Vector3(24, 0, 4.0), 0, true)
			z.yaw = -PI * 0.2
			z.set_meta("pin", z.position)
			p.pitch = -0.2
		"scan":
			for c in ["attack", "attack2"]:
				var z: Zed = main.spawn(Vector3(28, 0, 3), 0)
				z.yaw = 0.0
				z.rotation.y = 0.0
				z.ap.play(c)
				var o: String = c + ": "
				for k in 27:
					z.ap.seek(k * 0.1, true)
					o += "%.1f:%.2f/%.2f " % [k * 0.1, maxf(z.bone("LeftHand").z, z.bone("RightHand").z) - 3.0, z.bone("Head").z - 3.0]
				print(o)
			get_tree().quit()
		"gun":
			p.position = Vector3(20, 0, 2.6)
			p.yaw = 0.35
			var c := Camera3D.new()
			c.fov = 34
			main.world.add_child(c)
			var v: String = Dev.a.get("view", "side")
			c.global_position = p.position + Basis(Vector3.UP, p.yaw) * Vector3({"side": 1.2, "left": -1.1, "top": 0.05}.get(v, 0.0), 1.45 if v != "top" else 2.5, -0.45)
			c.look_at(p.position + Basis(Vector3.UP, p.yaw) * Vector3(0.1, 1.45, -0.46), Vector3.UP if v != "top" else Basis(Vector3.UP, p.yaw) * Vector3.FORWARD)
			c.current = v != "eye"
		"see":     # đứng ở một chỗ bất kỳ: --x= --z= --yaw= (độ)
			p.position = Vector3(Dev.num("x", 4), 0, Dev.num("z", 2.5))
			p.yaw = deg_to_rad(Dev.num("yaw", 180))
			p.pitch = deg_to_rad(Dev.num("pitch", 0))
			for l: Dictionary in main.world.lamps:
				if l.at.distance_to(p.position) < Dev.num("lit", 0):
					l.on = true
					l.dead = false
					l.flick = 0.0
		"horde":
			main.rush = true
			for k in 16:
				main.spawn(Vector3(27 + (k % 6) * 1.2, 0, 1.6 + (k % 4) * 0.8), [0, 0, 1][k % 3]).st = Zed.CHASE
	if Dev.has("sg"):
		p.swap(1)
func _physics_process(_d: float) -> void:
	main._qt = 9.0
	main.clock = 1.0
	_k += 1
	for z: Zed in main.zeds:
		if z.has_meta("pin"):
			z.position = z.get_meta("pin")
			if z.eater:
				z.st = Zed.IDLE
				z._seen = 0.0
				continue
			z.speed = Zed.RUN[z.kind]
			if z.st == Zed.ATTACK or z.st == Zed.CROUCH:
				z.st = Zed.CHASE
				z._cd = 9.0
	var p: Player = main.player
	p.inp.aim = Dev.has("ads")
	p.inp.fire = Dev.has("fire") and _k % 60 > 30
	if Dev.has("reload") and _k % 200 == 50:
		p.mags[p.gun.gi] = 1
		p.reload()
	if Dev.a.get("gal", "") == "fat" and Dev.has("swell") and main.zeds.size() == 3:
		main.zeds[0].fat.swell = Dev.num("swell", 1)
		if Dev.num("swell", 1) > 1.0 and _k == 118:
			main.burst(main.zeds[0])
	if Dev.a.get("gal", "") == "dead":
		for i in main.zeds.size():
			if _k == 40 + i * 12:
				var z: Zed = main.zeds[0]
				var d := (z.position - p.position).normalized()
				if z.damage(200.0, i % 2, z.bone("Head" if i % 2 == 0 else "Spine2"), d, 1.0 + i * 0.2):
					main._killed(z, i % 2, d)
				break
