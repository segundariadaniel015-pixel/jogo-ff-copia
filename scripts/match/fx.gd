class_name FX extends Node3D
# Efeitos simples em pool: tracers de bala, faíscas de impacto e flash de cano.

var _tracers := []
var _sparks := []

func _ready() -> void:
	for i in range(20):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, 1.0)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.85, 0.45, 0.9)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		mi.visible = false
		add_child(mi)
		_tracers.append({"node": mi, "vida": 0.0, "mat": m})
	for i in range(16):
		var mi2 := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		mi2.mesh = sm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Color(1.0, 0.75, 0.25, 0.95)
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi2.material_override = m2
		mi2.visible = false
		add_child(mi2)
		_sparks.append({"node": mi2, "vida": 0.0, "mat": m2, "vel": Vector3.ZERO})

func _livre(lista: Array) -> Dictionary:
	for e in lista:
		if e["vida"] <= 0.0:
			return e
	return lista[randi() % lista.size()]

func tracer(de: Vector3, ate: Vector3, cor := Color(1.0, 0.85, 0.45, 0.9)) -> void:
	var e: Dictionary = _livre(_tracers)
	var n: MeshInstance3D = e["node"]
	var d := de.distance_to(ate)
	if d < 0.5:
		return
	n.visible = true
	n.global_position = (de + ate) * 0.5
	n.look_at(ate)
	n.scale = Vector3(1, 1, d)
	e["vida"] = 0.09
	var m: StandardMaterial3D = e["mat"]
	m.albedo_color = cor

func spark(pos: Vector3, cor := Color(1.0, 0.72, 0.25, 0.95), vel := Vector3.ZERO) -> void:
	var e: Dictionary = _livre(_sparks)
	var n: MeshInstance3D = e["node"]
	n.visible = true
	n.global_position = pos
	n.scale = Vector3.ONE
	e["vida"] = 0.12
	e["vel"] = vel
	var m: StandardMaterial3D = e["mat"]
	m.albedo_color = cor

func _process(delta: float) -> void:
	for e in _tracers:
		if e["vida"] > 0.0:
			e["vida"] -= delta
			var m: StandardMaterial3D = e["mat"]
			var c: Color = m.albedo_color
			c.a = clampf(e["vida"] / 0.09, 0.0, 1.0) * 0.9
			m.albedo_color = c
			if e["vida"] <= 0.0:
				e["node"].visible = false
	for e in _sparks:
		if e["vida"] > 0.0:
			e["vida"] -= delta
			var n: MeshInstance3D = e["node"]
			n.scale = Vector3.ONE * (0.5 + (0.12 - e["vida"]) * 6.0)
			if e["vel"].length() > 0.01:
				n.global_position += e["vel"] * delta
				e["vel"] *= 0.85
			if e["vida"] <= 0.0:
				n.visible = false
