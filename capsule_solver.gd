extends RefCounted
## Pure deterministic 3D bone-capsule collision solver using offline-baked assets/moves/capsules.json.
## Zero Godot PhysicsServer/Area3D dependency: safe for 60Hz combat & 36-frame Ghost previews.

const CAPSULES_PATH := "res://assets/moves/capsules.json"

const VITAL_BONUSES := {
	"head": 2,
	"torso_lower": 2,
	"torso_upper": 0,
	"leg_l": 1,
	"leg_r": 1,
	"arm_l": -1,
	"arm_r": -1,
}

static var _cache: Dictionary = {}
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CAPSULES_PATH):
		return
	var f := FileAccess.open(CAPSULES_PATH, FileAccess.READ)
	if not f:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.has("clips"):
		_cache = parsed["clips"]


static func reload_cache() -> void:
	_loaded = false
	_cache.clear()
	_ensure_loaded()


static func has_clip(clip_name: String) -> bool:
	_ensure_loaded()
	return _cache.has(clip_name)


static func clip_length(clip_name: String) -> float:
	_ensure_loaded()
	if _cache.has(clip_name):
		return float(_cache[clip_name].get("length", 1.0))
	return 1.0


static func _arr_v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _lerp_seg(s0: Array, s1: Array, w: float) -> Array:
	var p0 := _arr_v3(s0[0]).lerp(_arr_v3(s1[0]), w)
	var p1 := _arr_v3(s0[1]).lerp(_arr_v3(s1[1]), w)
	return [p0, p1, float(s0[2])]


static func _transform_seg(seg: Array, pos_2d: Vector2, facing_2d: Vector2, mod: Dictionary) -> Array:
	var yaw := atan2(-facing_2d.x, -facing_2d.y)
	var rot := Basis(Vector3.UP, yaw)
	var root := Vector3(pos_2d.x, 0.0, pos_2d.y)
	var p0: Vector3 = seg[0]
	var p1: Vector3 = seg[1]
	var rad: float = float(seg[2])

	# Apply deterministic anatomical posture/evasion offsets (identical to fighter.gd visual offsets)
	var body_shift: Vector3 = mod.get("body_shift", Vector3.ZERO)
	var drop_y: float = float(mod.get("drop_y", 0.0))
	var grounded: bool = bool(mod.get("grounded", false))
	if grounded:
		# Supine/prone body lies near floor (y ~ 0.14..0.34m)
		p0 = Vector3(p0.x, clampf(p0.y * 0.22 + 0.08, 0.06, 0.36), p0.z + (p0.y - 0.85) * 0.52)
		p1 = Vector3(p1.x, clampf(p1.y * 0.22 + 0.08, 0.06, 0.36), p1.z + (p1.y - 0.85) * 0.52)
	else:
		if drop_y > 0.001:
			p0.y = maxf(0.04, p0.y - drop_y * clampf(p0.y / 1.5, 0.0, 1.0))
			p1.y = maxf(0.04, p1.y - drop_y * clampf(p1.y / 1.5, 0.0, 1.0))
		p0 += body_shift * clampf(p0.y / 1.2, 0.0, 1.1)
		p1 += body_shift * clampf(p1.y / 1.2, 0.0, 1.1)

	return [root + rot * p0, root + rot * p1, rad]


static func sample_world_capsules(clip_name: String, anim_u: float, pos_2d: Vector2,
		facing_2d: Vector2, posture_mod: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	var c_name := clip_name if _cache.has(clip_name) else "Idle"
	if not _cache.has(c_name):
		return {"hurt": {}, "hit": {}}
	var clip: Dictionary = _cache[c_name]
	var frames: Array = clip["frames"]
	var n := frames.size()
	var u := clampf(anim_u, 0.0, 1.0)
	var f_pos := u * float(maxi(1, n - 1))
	var idx0 := clampi(int(floor(f_pos)), 0, n - 1)
	var idx1 := clampi(idx0 + 1, 0, n - 1)
	var frac := f_pos - float(idx0)

	var fr0: Dictionary = frames[idx0]
	var fr1: Dictionary = frames[idx1]
	var head_extra: Vector3 = posture_mod.get("head_shift", Vector3.ZERO)
	var yaw := atan2(-facing_2d.x, -facing_2d.y)
	var rot := Basis(Vector3.UP, yaw)

	var hurt_out := {}
	for zone in fr0["hurt"].keys():
		var local_seg := _lerp_seg(fr0["hurt"][zone], fr1["hurt"][zone], frac)
		var world_seg := _transform_seg(local_seg, pos_2d, facing_2d, posture_mod)
		if str(zone) == "head" and head_extra.length_squared() > 0.00001:
			var w_shift := rot * head_extra
			world_seg[0] = (world_seg[0] as Vector3) + w_shift
			world_seg[1] = (world_seg[1] as Vector3) + w_shift
		hurt_out[str(zone)] = world_seg

	var hit_out := {}
	for limb in fr0["hit"].keys():
		var local_seg := _lerp_seg(fr0["hit"][limb], fr1["hit"][limb], frac)
		hit_out[str(limb)] = _transform_seg(local_seg, pos_2d, facing_2d, posture_mod)

	return {"hurt": hurt_out, "hit": hit_out}


static func seg_seg_closest(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> Dictionary:
	# Christer Ericson Real-Time Collision Detection segment-to-segment distance
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0

	if a <= 0.000001 and e <= 0.000001:
		return {"dist_sq": r.length_squared(), "c1": p1, "c2": p2}
	if a <= 0.000001:
		s = 0.0
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.000001:
			t = 0.0
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			if denom != 0.0:
				s = clampf((b * f - c * e) / denom, 0.0, 1.0)
			else:
				s = 0.0
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	var c1 := p1 + d1 * s
	var c2 := p2 + d2 * t
	return {"dist_sq": c1.distance_squared_to(c2), "c1": c1, "c2": c2}


static func _guard_shield_capsules(def_hurt: Dictionary, def_pos: Vector2, def_facing: Vector2, guard_zone: String) -> Array:
	if guard_zone == "" or guard_zone == "OPEN":
		return []
	var yaw := atan2(-def_facing.x, -def_facing.y)
	var rot := Basis(Vector3.UP, yaw)
	var root := Vector3(def_pos.x, 0.0, def_pos.y)
	var shields := []
	match guard_zone:
		"HIGH_SHELL":
			# Raised twin forearm guard shielding head & upper chest
			shields.append([root + rot * Vector3(-0.18, 1.25, -0.30), root + rot * Vector3(0.18, 1.56, -0.30), 0.16, "block"])
		"MID_BODY":
			# Tight elbows shielding upper & lower torso / ribs
			shields.append([root + rot * Vector3(-0.22, 0.86, -0.28), root + rot * Vector3(0.22, 1.24, -0.28), 0.17, "block"])
		"LOW_CHECK":
			# Raised lead shin checking low kicks
			shields.append([root + rot * Vector3(-0.14, 0.18, -0.32), root + rot * Vector3(0.14, 0.78, -0.32), 0.16, "block"])
		"PARRY_L":
			# Active left-side deflecting hand/forearm arc
			shields.append([root + rot * Vector3(-0.34, 1.05, -0.36), root + rot * Vector3(0.06, 1.58, -0.42), 0.18, "parry"])
		"PARRY_R":
			# Active right-side deflecting hand/forearm arc
			shields.append([root + rot * Vector3(-0.06, 1.05, -0.36), root + rot * Vector3(0.34, 1.58, -0.42), 0.18, "parry"])
	if shields.is_empty() and def_hurt.has("arm_l"):
		var a_l: Array = def_hurt["arm_l"]
		shields.append([a_l[0], a_l[1], float(a_l[2]) + 0.05, "block"])
	return shields


static func evaluate_strike(
		atk_clip: String, atk_u: float, atk_limb: String, atk_pos: Vector2, atk_facing: Vector2, atk_mod: Dictionary,
		def_clip: String, def_u: float, def_pos: Vector2, def_facing: Vector2, def_mod: Dictionary,
		def_guard_zone: String = "OPEN", def_support: String = "TWO_FEET") -> Dictionary:
	var atk_caps := sample_world_capsules(atk_clip, atk_u, atk_pos, atk_facing, atk_mod)
	var def_caps := sample_world_capsules(def_clip, def_u, def_pos, def_facing, def_mod)
	var atk_hit: Dictionary = atk_caps["hit"]
	var def_hurt: Dictionary = def_caps["hurt"]

	if not atk_hit.has(atk_limb) or def_hurt.is_empty():
		return {"hit": false, "blocked": false, "parried": false, "zone": "", "vital_bonus": 0, "contact_pt": Vector3.ZERO, "clearance_m": 9.9, "sweep_knockdown": false, "atk_seg": []}

	var a_seg: Array = atk_hit[atk_limb]
	var a0: Vector3 = a_seg[0]
	var a1: Vector3 = a_seg[1]
	var a_rad: float = float(a_seg[2])

	# 1. Check active anatomical Guard / Parry shields FIRST (real forearm/shin interception)
	var shields := _guard_shield_capsules(def_hurt, def_pos, def_facing, def_guard_zone)
	for sh in shields:
		var cl := seg_seg_closest(a0, a1, sh[0], sh[1])
		var dist := sqrt(float(cl.dist_sq))
		var gap := dist - (a_rad + float(sh[2]))
		if gap <= 0.0:
			var is_parry := str(sh[3]) == "parry"
			return {
				"hit": true,
				"blocked": not is_parry,
				"parried": is_parry,
				"zone": "guard",
				"vital_bonus": -3 if is_parry else -2,
				"contact_pt": (cl.c1 as Vector3).lerp(cl.c2 as Vector3, 0.5),
				"clearance_m": 0.0,
				"sweep_knockdown": false,
				"atk_seg": [a0, a1],
			}

	# 2. Check all 7 anatomical hurtbox capsules; prioritize deepest penetration & vital zones
	var best_hit := false
	var best_zone := ""
	var best_pen := -999.0
	var best_pt := Vector3.ZERO
	var min_clearance := 99.0
	var zone_order := ["head", "torso_lower", "torso_upper", "leg_l", "leg_r", "arm_l", "arm_r"]

	for zone in zone_order:
		if not def_hurt.has(zone):
			continue
		var d_seg: Array = def_hurt[zone]
		var cl := seg_seg_closest(a0, a1, d_seg[0], d_seg[1])
		var dist := sqrt(float(cl.dist_sq))
		var gap := dist - (a_rad + float(d_seg[2]))
		if gap < min_clearance:
			min_clearance = gap
		if gap <= 0.0:
			var pen := -gap + (0.04 if zone in ["head", "torso_lower"] else 0.0)
			if not best_hit or pen > best_pen:
				best_hit = true
				best_pen = pen
				best_zone = zone
				best_pt = (cl.c1 as Vector3).lerp(cl.c2 as Vector3, 0.5)

	if best_hit:
		var v_bonus := int(VITAL_BONUSES.get(best_zone, 0))
		var single_leg_hit: bool = (best_zone in ["leg_l", "leg_r"]) and (def_support in ["SINGLE_LEG_L", "SINGLE_LEG_R"])
		if single_leg_hit:
			v_bonus += 2
		return {
			"hit": true,
			"blocked": false,
			"parried": false,
			"zone": best_zone,
			"vital_bonus": v_bonus,
			"contact_pt": best_pt,
			"clearance_m": 0.0,
			"sweep_knockdown": single_leg_hit,
			"atk_seg": [a0, a1],
		}

	return {
		"hit": false,
		"blocked": false,
		"parried": false,
		"zone": "",
		"vital_bonus": 0,
		"contact_pt": Vector3.ZERO,
		"clearance_m": maxf(0.0, min_clearance),
		"sweep_knockdown": false,
		"atk_seg": [a0, a1],
	}
