class_name CharacterView extends Node3D
# Personagem humanoide procedural (sempre visível, sem download externo).
# Estados: "chao", "queda", "paraquedas", "plano", "morto".

static var _mats := {}

var skin: Dictionary
var state := "chao"
var walk_t := 0.0
var gun_z := 0.0
var holding_gun := false
var aiming := false

var body_root: Node3D
var head_node: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var gun_mount: Node3D
var canopy: Node3D
var pack_mesh: MeshInstance3D
var vest_mesh: MeshInstance3D
var name_tag: Label3D
var prop_t := 0.0

func _init(s: Dictionary) -> void:
	skin = s

static func _mat(c: Color, emissao := false) -> StandardMaterial3D:
	var k := c.to_html() + ("e" if emissao else "")
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if emissao:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 1.4
		_mats[k] = m
	return _mats[k]

static func _mi(pai: Node3D, sz: Vector3, c: Color, pos: Vector3, nome := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = sz
	mi.mesh = m
	mi.material_override = _mat(c)
	mi.position = pos
	if nome != "":
		mi.name = nome
	pai.add_child(mi)
	return mi

func _ready() -> void:
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)

	# Tronco + pelve
	var pelvis := Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0, 0.98, 0)
	body_root.add_child(pelvis)
	var cor_camisa: Color = skin["camisa"]
	var cor_calca: Color = skin["calca"]
	var cor_pele: Color = skin["pele"]
	var cor_capuz: Color = skin["capuz"]

	_mi(pelvis, Vector3(0.34, 0.16, 0.21), cor_calca, Vector3(0, 0.02, 0))  # quadril
	_mi(pelvis, Vector3(0.36, 0.42, 0.22), cor_camisa, Vector3(0, 0.30, 0))  # torso

	# Colete
	vest_mesh = _mi(pelvis, Vector3(0.40, 0.30, 0.27), Color(0.24, 0.32, 0.46), Vector3(0, 0.30, 0))
	vest_mesh.visible = false

	# Mochila (nas costas = +Z, frente = -Z)
	pack_mesh = _mi(pelvis, Vector3(0.28, 0.34, 0.15), skin["mochila"], Vector3(0, 0.28, 0.20))
	pack_mesh.visible = false

	# Cabeça
	head_node = Node3D.new()
	head_node.name = "Head"
	head_node.position = Vector3(0, 0.62, 0)
	pelvis.add_child(head_node)
	_mi(head_node, Vector3(0.22, 0.24, 0.22), cor_pele, Vector3(0, 0.12, 0), "Cabeca")
	_mi(head_node, Vector3(0.24, 0.09, 0.24), cor_capuz, Vector3(0, 0.255, 0.0))  # cabelo/capuz
	_mi(head_node, Vector3(0.03, 0.035, 0.012), Color(0.08, 0.08, 0.10), Vector3(-0.05, 0.14, -0.112))
	_mi(head_node, Vector3(0.03, 0.035, 0.012), Color(0.08, 0.08, 0.10), Vector3(0.05, 0.14, -0.112))

	# Braços
	arm_l = _pivo(pelvis, Vector3(-0.245, 0.48, 0))
	arm_r = _pivo(pelvis, Vector3(0.245, 0.48, 0))
	_mi(arm_l, Vector3(0.095, 0.30, 0.095), cor_camisa, Vector3(0, -0.14, 0))
	_mi(arm_r, Vector3(0.095, 0.30, 0.095), cor_camisa, Vector3(0, -0.14, 0))
	elbow_l = _pivo(arm_l, Vector3(0, -0.30, 0))
	elbow_r = _pivo(arm_r, Vector3(0, -0.30, 0))
	_mi(elbow_l, Vector3(0.082, 0.26, 0.082), cor_pele, Vector3(0, -0.12, 0))
	_mi(elbow_r, Vector3(0.082, 0.26, 0.082), cor_pele, Vector3(0, -0.12, 0))
	gun_mount = Node3D.new()
	gun_mount.name = "GunMount"
	gun_mount.position = Vector3(0, -0.27, -0.02)
	elbow_r.add_child(gun_mount)

	# Pernas
	leg_l = _pivo(pelvis, Vector3(-0.105, -0.04, 0))
	leg_r = _pivo(pelvis, Vector3(0.105, -0.04, 0))
	_mi(leg_l, Vector3(0.13, 0.40, 0.13), cor_calca, Vector3(0, -0.20, 0))
	_mi(leg_r, Vector3(0.13, 0.40, 0.13), cor_calca, Vector3(0, -0.20, 0))
	knee_l = _pivo(leg_l, Vector3(0, -0.40, 0))
	knee_r = _pivo(leg_r, Vector3(0, -0.40, 0))
	_mi(knee_l, Vector3(0.115, 0.38, 0.115), cor_calca, Vector3(0, -0.19, 0))
	_mi(knee_r, Vector3(0.115, 0.38, 0.115), cor_calca, Vector3(0, -0.19, 0))
	_mi(knee_l, Vector3(0.12, 0.09, 0.25), Color(0.10, 0.10, 0.12), Vector3(0, -0.40, -0.045))
	_mi(knee_r, Vector3(0.12, 0.09, 0.25), Color(0.10, 0.10, 0.12), Vector3(0, -0.40, -0.045))

	# Paraquedas (canopi)
	canopy = Node3D.new()
	canopy.name = "Canopy"
	canopy.position = Vector3(0, 2.5, 0)
	body_root.add_child(canopy)
	var esfera := SphereMesh.new()
	esfera.radius = 1.55
	esfera.height = 0.75
	esfera.radial_segments = 16
	esfera.rings = 6
	var cm := MeshInstance3D.new()
	cm.mesh = esfera
	cm.material_override = _mat(skin["acento"])
	canopy.add_child(cm)
	for i in range(4):
		var ang := PI * 0.25 + PI * 0.5 * i
		var corda := CylinderMesh.new()
		corda.top_radius = 0.012
		corda.bottom_radius = 0.012
		corda.height = 1.45
		var ci := MeshInstance3D.new()
		ci.mesh = corda
		ci.material_override = _mat(Color(0.85, 0.85, 0.85))
		ci.position = Vector3(cos(ang) * 0.55, -0.7, sin(ang) * 0.55)
		ci.rotation = Vector3(sin(ang) * 0.38, 0, -cos(ang) * 0.38)
		canopy.add_child(ci)
	canopy.visible = false

	# Nome (bots)
	name_tag = Label3D.new()
	name_tag.position = Vector3(0, 2.15, 0)
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.font_size = 52
	name_tag.pixel_size = 0.0055
	name_tag.outline_size = 10
	name_tag.modulate = Color(1, 1, 1, 0.95)
	name_tag.outline_modulate = Color(0, 0, 0, 0.8)
	name_tag.visible = false
	add_child(name_tag)

func _pivo(pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	pai.add_child(n)
	return n

func set_nome(txt: String) -> void:
	name_tag.text = txt
	name_tag.visible = txt != ""

func set_gun(node: Node3D) -> void:
	for c in gun_mount.get_children():
		c.queue_free()
	if node != null:
		gun_mount.add_child(node)

func set_vest(on: bool) -> void:
	vest_mesh.visible = on

func set_pack_level(lvl: int) -> void:
	pack_mesh.visible = lvl > 0
	pack_mesh.scale = Vector3.ONE * (0.65 + 0.30 * lvl)

func recoil() -> void:
	gun_z = 0.06

func die_pose() -> void:
	state = "morto"
	body_root.rotation.x = -PI * 0.42
	body_root.position.y = -0.45
	canopy.visible = false
	if name_tag != null:
		name_tag.visible = false

func animate(delta: float, speed: float) -> void:
	if state == "morto":
		return
	prop_t += delta
	canopy.visible = state == "paraquedas"
	walk_t += delta * (2.0 + speed * 1.5)
	var amp: float = clamp(speed / 6.5, 0.0, 1.0)
	var s := sin(walk_t * 3.0)
	match state:
		"chao":
			body_root.rotation.x = 0.0
			body_root.position.y = abs(sin(walk_t * 3.0)) * 0.035 * amp
			if aiming or holding_gun:
				arm_r.rotation = Vector3(-PI / 2 + 0.10, 0, -0.15)
				elbow_r.rotation = Vector3(0, 0, 0)
				arm_l.rotation = Vector3(-PI / 2 + 0.30, 0, 0.55)
				elbow_l.rotation = Vector3(-0.85, 0, 0)
				leg_l.rotation = Vector3(s * 0.5 * amp, 0, 0)
				leg_r.rotation = Vector3(-s * 0.5 * amp, 0, 0)
				knee_l.rotation.x = maxf(0.0, -s) * 0.8 * amp
				knee_r.rotation.x = maxf(0.0, s) * 0.8 * amp
			else:
				arm_l.rotation = Vector3(-s * 0.55 * amp, 0, 0.08)
				arm_r.rotation = Vector3(s * 0.55 * amp, 0, -0.08)
				elbow_l.rotation = Vector3(-0.18 - 0.25 * amp, 0, 0)
				elbow_r.rotation = Vector3(-0.18 - 0.25 * amp, 0, 0)
				leg_l.rotation = Vector3(s * 0.75 * amp, 0, 0)
				leg_r.rotation = Vector3(-s * 0.75 * amp, 0, 0)
				knee_l.rotation.x = maxf(0.0, -s) * 0.9 * amp
				knee_r.rotation.x = maxf(0.0, s) * 0.9 * amp
			gun_mount.rotation = Vector3.ZERO
		"queda":
			body_root.rotation.x = -1.05
			body_root.position.y = 0.0
			var flap := sin(prop_t * 7.0) * 0.12
			arm_l.rotation = Vector3(0, 0, 1.25 + flap)
			arm_r.rotation = Vector3(0, 0, -1.25 - flap)
			elbow_l.rotation = Vector3.ZERO
			elbow_r.rotation = Vector3.ZERO
			leg_l.rotation = Vector3(0.45, 0, 0.40)
			leg_r.rotation = Vector3(0.45, 0, -0.40)
			knee_l.rotation = Vector3(0.5, 0, 0)
			knee_r.rotation = Vector3(0.5, 0, 0)
			gun_mount.rotation = Vector3.ZERO
		"paraquedas":
			body_root.rotation.x = 0.18
			body_root.position.y = 0.0
			arm_l.rotation = Vector3(0, 0, 2.15)
			arm_r.rotation = Vector3(0, 0, -2.15)
			elbow_l.rotation = Vector3(-0.3, 0, 0)
			elbow_r.rotation = Vector3(-0.3, 0, 0)
			leg_l.rotation = Vector3(0.35, 0, 0.10)
			leg_r.rotation = Vector3(0.18, 0, -0.10)
			knee_l.rotation = Vector3(0.45, 0, 0)
			knee_r.rotation = Vector3(0.30, 0, 0)
			gun_mount.rotation = Vector3.ZERO
		"plano":
			body_root.rotation.x = 0.0
			body_root.position.y = 0.0
			arm_l.rotation = Vector3(0, 0, 0.08)
			arm_r.rotation = Vector3(0, 0, -0.08)
			elbow_l.rotation = Vector3(-0.2, 0, 0)
			elbow_r.rotation = Vector3(-0.2, 0, 0)
			leg_l.rotation = Vector3.ZERO
			leg_r.rotation = Vector3.ZERO
			knee_l.rotation = Vector3.ZERO
			knee_r.rotation = Vector3.ZERO
			gun_mount.rotation = Vector3.ZERO
	# Recuo da arma volta suave
	gun_z = lerpf(gun_z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	if gun_mount != null:
		gun_mount.position.z = gun_z
