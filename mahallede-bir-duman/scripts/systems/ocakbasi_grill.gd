extends Control
class_name OcakbasiGrill
## Interactive charcoal ocakbasi grill for Adana & Kusbasi skewers with ember heat, flare-ups, and drop risk.

signal skewer_ready(skewer_type: String)
signal adana_dropped()
signal feedback(message: String)

var ember_heat: float = 0.65 # 0.0 (cold) .. 1.0 (blazing)
var flare_level: float = 0.0 # >0.55 risks burning skewers
var skewers: Array[Dictionary] = [
	{"type": "adana", "label": "Adana", "active": false, "side_a": 0.0, "side_b": 0.0, "flipped": false},
	{"type": "kusbasi", "label": "Kuşbaşı", "active": false, "side_a": 0.0, "side_b": 0.0, "flipped": false},
]

var _flare_timer: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(230, 260)
	mouse_filter = Control.MOUSE_FILTER_STOP


func fan_embers() -> void:
	ember_heat = minf(1.0, ember_heat + 0.25)
	flare_level = maxf(0.0, flare_level - 0.12)
	feedback.emit("Yelpazeledin — köz canlandı!")
	queue_redraw()


func calm_flare() -> void:
	flare_level = maxf(0.0, flare_level - 0.45)
	feedback.emit("Alev bastırıldı!")
	queue_redraw()


func place_skewer(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= skewers.size():
		return
	var sk: Dictionary = skewers[slot_idx]
	if bool(sk["active"]):
		flip_skewer(slot_idx)
		return
	sk["active"] = true
	sk["side_a"] = 0.0
	sk["side_b"] = 0.0
	sk["flipped"] = false
	feedback.emit("%s şiş ocağa kondu!" % str(sk["label"]))
	queue_redraw()


func flip_skewer(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= skewers.size():
		return
	var sk: Dictionary = skewers[slot_idx]
	if not bool(sk["active"]):
		return
	var cur_side_cook: float = float(sk["side_b"]) if bool(sk["flipped"]) else float(sk["side_a"])
	# Real Adana risk: flipping while still too raw drops minced meat into the coals!
	if str(sk["type"]) == "adana" and not bool(sk["flipped"]) and cur_side_cook < 0.28:
		sk["active"] = false
		sk["side_a"] = 0.0
		sk["side_b"] = 0.0
		sk["flipped"] = false
		adana_dropped.emit()
		feedback.emit("Eyvah! Adana çok çiğken çevirdin, kömüre düştü!")
		queue_redraw()
		return
	sk["flipped"] = not bool(sk["flipped"])
	feedback.emit("%s çevrildi." % str(sk["label"]))
	queue_redraw()


func take_skewer(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= skewers.size():
		return {}
	var sk: Dictionary = skewers[slot_idx]
	if not bool(sk["active"]):
		return {}
	var avg: float = (float(sk["side_a"]) + float(sk["side_b"])) * 0.5
	var result: Dictionary = {
		"type": str(sk["type"]),
		"cook": avg,
		"burned": float(sk["side_a"]) > 1.15 or float(sk["side_b"]) > 1.15,
		"raw": float(sk["side_a"]) < 0.45 or float(sk["side_b"]) < 0.45,
	}
	sk["active"] = false
	sk["side_a"] = 0.0
	sk["side_b"] = 0.0
	sk["flipped"] = false
	skewer_ready.emit(str(result["type"]))
	queue_redraw()
	return result


func _process(delta: float) -> void:
	# Embers gradually cool if neglected
	ember_heat = maxf(0.18, ember_heat - 0.014 * delta)
	var any_active: bool = false
	for sk in skewers:
		if not bool(sk["active"]):
			continue
		any_active = true
		var key: String = "side_b" if bool(sk["flipped"]) else "side_a"
		var rate: float = (0.065 * ember_heat) + (flare_level * 0.11)
		sk[key] = minf(1.35, float(sk[key]) + rate * delta)

	if any_active:
		_flare_timer += delta
		if _flare_timer >= 4.5:
			_flare_timer = 0.0
			if ember_heat > 0.48:
				flare_level = minf(1.0, flare_level + 0.28)
	else:
		flare_level = maxf(0.0, flare_level - 0.15 * delta)

	queue_redraw()


func _cook_color(v: float, is_adana: bool) -> Color:
	if v < 0.40:
		return Color(0.76, 0.34, 0.30) if is_adana else Color(0.72, 0.30, 0.28)
	elif v < 0.85:
		return Color(0.56, 0.26, 0.15) if is_adana else Color(0.50, 0.24, 0.14)
	elif v <= 1.15:
		return Color(0.36, 0.17, 0.10)
	return Color(0.15, 0.09, 0.06)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y

	# Iron grill box
	draw_rect(Rect2(12, 16, w - 24, h - 32), Color(0.16, 0.14, 0.13), true)
	draw_rect(Rect2(12, 16, w - 24, h - 32), Color(0.34, 0.28, 0.24), false, 3.0)

	# Glowing charcoal bed
	var coal_rect := Rect2(24, 34, w - 48, h - 68)
	var coal_col: Color = Color(0.24, 0.14, 0.10).lerp(Color(0.92, 0.34, 0.10), ember_heat)
	draw_rect(coal_rect, coal_col, true)

	# Flare-up flames if fat dripped
	if flare_level > 0.15:
		var flame_h: float = 18.0 + flare_level * 48.0
		for fx in [0.3, 0.5, 0.7]:
			var cx: float = w * fx
			var tri := PackedVector2Array([
				Vector2(cx - 18, coal_rect.end.y - 6),
				Vector2(cx, coal_rect.end.y - 6 - flame_h),
				Vector2(cx + 18, coal_rect.end.y - 6),
			])
			draw_colored_polygon(tri, Color(1.0, 0.56, 0.14, 0.65 * flare_level))

	# Metal grate bars
	for bi in range(6):
		var by: float = coal_rect.position.y + float(bi + 1) * (coal_rect.size.y / 7.0)
		draw_line(Vector2(coal_rect.position.x, by), Vector2(coal_rect.end.x, by), Color(0.12, 0.11, 0.10, 0.75), 2.5)

	# Draw the 2 skewers horizontally across the coals
	var fnt: Font = ThemeDB.fallback_font
	for i in range(skewers.size()):
		var sk: Dictionary = skewers[i]
		var sy: float = coal_rect.position.y + 42.0 + float(i) * 74.0
		draw_line(Vector2(18, sy), Vector2(w - 18, sy), Color(0.75, 0.75, 0.72), 3.0)
		if bool(sk["active"]):
			var is_adana: bool = str(sk["type"]) == "adana"
			var col_a: Color = _cook_color(float(sk["side_a"]), is_adana)
			var col_b: Color = _cook_color(float(sk["side_b"]), is_adana)
			var shown_col: Color = col_b if bool(sk["flipped"]) else col_a
			if is_adana:
				draw_rect(Rect2(46, sy - 11, w - 92, 22), shown_col, true)
				draw_rect(Rect2(46, sy - 11, w - 92, 22), Color(0.18, 0.10, 0.06), false, 1.5)
			else:
				for ki in range(4):
					var kx: float = 54.0 + float(ki) * ((w - 128.0) / 3.0)
					draw_rect(Rect2(kx, sy - 11, 24, 22), shown_col, true)
					draw_rect(Rect2(kx, sy - 11, 24, 22), Color(0.18, 0.10, 0.06), false, 1.5)
			var lbl: String = "%s A:%d%% B:%d%%" % [str(sk["label"]), int(float(sk["side_a"]) * 100.0), int(float(sk["side_b"]) * 100.0)]
			draw_string(fnt, Vector2(30, sy - 18), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.94, 0.86))
		else:
			draw_string(fnt, Vector2(34, sy - 14), "%s (boş)" % str(sk["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.80, 0.74, 0.75))

	draw_string(
		fnt,
		Vector2(24, h - 20),
		"Köz: %%%d   |   Alev: %%%d" % [int(ember_heat * 100.0), int(flare_level * 100.0)],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color(0.96, 0.90, 0.80)
	)
