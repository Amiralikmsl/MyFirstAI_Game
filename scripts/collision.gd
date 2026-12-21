class_name Collision
extends RefCounted
## Continuous (swept) oriented-box collision detection and impulse response
## for vehicles on the XZ ground plane.
##
## Vehicles are boxes with half extents (half width along their right axis,
## half length along their forward axis). Positions and velocities are
## Vector2(x, z); forward at yaw 0 is -Z.
##
## `swept_boxes` uses the separating axis theorem and solves the overlap time
## intervals exactly, so a fast car can never tunnel through another car.


static func forward_of(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


static func right_of(yaw: float) -> Vector2:
	return Vector2(cos(yaw), -sin(yaw))


static func _radius(axis: Vector2, yaw: float, half_w: float, half_l: float) -> float:
	return absf(axis.dot(right_of(yaw))) * half_w + absf(axis.dot(forward_of(yaw))) * half_l


## Sweeps box A against box B for `dt` seconds.
## Returns {hit, t, normal, point, depth}: `normal` points from A to B,
## `t` is the time of impact from the start (seconds), `point` is the
## approximate contact point in (x, z), `depth` is the overlap at impact time.
static func swept_boxes(a_pos: Vector2, a_vel: Vector2, a_yaw: float, a_hw: float, a_hl: float,
		b_pos: Vector2, b_vel: Vector2, b_yaw: float, b_hw: float, b_hl: float, dt: float) -> Dictionary:
	var rel_v := b_vel - a_vel
	var d0 := b_pos - a_pos
	var axes: Array[Vector2] = [right_of(a_yaw), forward_of(a_yaw), right_of(b_yaw), forward_of(b_yaw)]
	var t_enter := 0.0
	var t_exit := dt
	var radii: Array[float] = []
	for axis in axes:
		var r := _radius(axis, a_yaw, a_hw, a_hl) + _radius(axis, b_yaw, b_hw, b_hl)
		radii.append(r)
		var dist := d0.dot(axis)
		var dv := rel_v.dot(axis)
		if absf(dv) < 1e-6:
			if absf(dist) > r:
				return {"hit": false}
			continue
		var t1 := (-r - dist) / dv
		var t2 := (r - dist) / dv
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		if t1 > t_enter:
			t_enter = t1
		if t2 < t_exit:
			t_exit = t2
		if t_enter > t_exit:
			return {"hit": false}
	if t_enter < 0.0:
		t_enter = 0.0
	if t_enter > t_exit + 1e-6:
		return {"hit": false}
	var d := d0 + rel_v * t_enter
	var best_overlap := INF
	var best_axis := axes[0]
	var best_sign := 1.0
	for i in axes.size():
		var axis := axes[i]
		var dist := d.dot(axis)
		var overlap := radii[i] - absf(dist)
		if overlap < best_overlap:
			best_overlap = overlap
			best_axis = axis
			best_sign = 1.0 if dist >= 0.0 else -1.0
	var normal := best_axis * best_sign
	var ra := _radius(normal, a_yaw, a_hw, a_hl)
	var point := a_pos + a_vel * t_enter + normal * ra
	return {
		"hit": true,
		"t": t_enter,
		"normal": normal,
		"point": point,
		"depth": maxf(0.0, best_overlap),
	}


## Static overlap test for two boxes. Returns depth (0 when apart).
static func static_overlap(a_pos: Vector2, a_yaw: float, a_hw: float, a_hl: float,
		b_pos: Vector2, b_yaw: float, b_hw: float, b_hl: float) -> Dictionary:
	return swept_boxes(a_pos, Vector2.ZERO, a_yaw, a_hw, a_hl, b_pos, Vector2.ZERO, b_yaw, b_hw, b_hl, 0.0)


## Impulse resolution for a collision with `normal` pointing from A to B.
## Returns the new velocities {a, b, impulse}. Caller applies mass-aware
## velocity changes; `inv_mass_a` / `inv_mass_b` are 1/mass.
static func resolve_impulse(a_vel: Vector2, b_vel: Vector2, inv_mass_a: float, inv_mass_b: float,
		normal: Vector2, restitution: float, friction: float) -> Dictionary:
	var rel := b_vel - a_vel
	var vn := rel.dot(normal)
	if vn >= 0.0:
		return {"a": a_vel, "b": b_vel, "impulse": 0.0}
	var inv_sum := inv_mass_a + inv_mass_b
	if inv_sum <= 0.0:
		return {"a": a_vel, "b": b_vel, "impulse": 0.0}
	var j := -(1.0 + restitution) * vn / inv_sum
	var new_a := a_vel - normal * (j * inv_mass_a)
	var new_b := b_vel + normal * (j * inv_mass_b)
	# Coulomb friction along the contact tangent.
	var tangent := Vector2(-normal.y, normal.x)
	var vt := (new_b - new_a).dot(tangent)
	var jt := clampf(-vt / inv_sum, -friction * j, friction * j)
	new_a -= tangent * (jt * inv_mass_a)
	new_b += tangent * (jt * inv_mass_b)
	return {"a": new_a, "b": new_b, "impulse": j}
