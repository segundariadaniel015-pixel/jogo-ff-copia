class_name Pickup extends Area3D
# Item de loot no chão: arma, munição, kit, bandagem, colete ou mochila.

var kind := "arma"  # arma, municao, kit, bandagem, colete, mochila
var weapon_id := ""
var ammo_qtd := 0
var ammo_tipo := "leve"
var nivel := 1
var _visual: Node3D
var _t := randf() * TAU

func _init() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true

func label() -> String:
	match kind:
		"arma":
			return WeaponDefs.get_def(weapon_id)["nome"]
		"municao":
			return "%d Munição %s" % [ammo_qtd, WeaponDefs.AMMO_LABEL[ammo_tipo]]
		"kit":
			return "Kit Médico"
		"bandagem":
			return "Bandagem x%d" % ammo_qtd
		"colete":
			return "Colete Nv.2"
		"mochila":
			return "Mochila Nv.%d" % nivel
	return "Item"

func setup(d: Dictionary) -> void:
	kind = d.get("kind", "arma")
	weapon_id = d.get("weapon_id", "")
	ammo_qtd = int(d.get("ammo_qtd", 0))
	ammo_tipo = d.get("ammo_tipo", "leve")
	nivel = int(d.get("nivel", 1))
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.2
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	_build_visual()

func _on_enter(b: Node3D) -> void:
	if b.is_in_group("player") and b.has_method("notify_pickup"):
		b.notify_pickup(self, true)

func _on_exit(b: Node3D) -> void:
	if b.is_in_group("player") and b.has_method("notify_pickup"):
		b.notify_pickup(self, false)

func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var cor_anel := Color(0.8, 0.8, 0.8)
	match kind:
		"arma":
			cor_anel = WeaponDefs.RARITY_COLORS[int(WeaponDefs.get_def(weapon_id)["raridade"])]
			var arma := WeaponDefs.mesh_for(weapon_id)
			arma.scale = Vector3.ONE * 1.5
			arma.position = Vector3(0, 0.42, 0)
			arma.rotation = Vector3(0.15, 0, 0.35)
			_visual.add_child(arma)
		"municao":
			cor_anel = Color(0.65, 0.60, 0.30)
			_box(_visual, Vector3(0.26, 0.15, 0.18), Color(0.35, 0.33, 0.18), Vector3(0, 0.14, 0))
			_box(_visual, Vector3(0.18, 0.06, 0.12), Color(0.85, 0.75, 0.35), Vector3(0, 0.24, 0))
		"kit":
			cor_anel = Color(0.95, 0.30, 0.30)
			_box(_visual, Vector3(0.30, 0.18, 0.22), Color(0.92, 0.92, 0.94), Vector3(0, 0.14, 0))
			_box(_visual, Vector3(0.20, 0.05, 0.02), Color(0.90, 0.15, 0.15), Vector3(0, 0.24, -0.10))
			_box(_visual, Vector3(0.05, 0.12, 0.02), Color(0.90, 0.15, 0.15), Vector3(0, 0.24, -0.10))
		"bandagem":
			cor_anel = Color(0.85, 0.85, 0.85)
			_box(_visual, Vector3(0.18, 0.10, 0.14), Color(0.95, 0.93, 0.88), Vector3(0, 0.10, 0))
		"colete":
			cor_anel = Color(0.30, 0.58, 0.95)
			_box(_visual, Vector3(0.30, 0.26, 0.18), Color(0.24, 0.32, 0.46), Vector3(0, 0.16, 0))
			_box(_visual, Vector3(0.32, 0.06, 0.20), Color(0.15, 0.20, 0.30), Vector3(0, 0.26, 0))
		"mochila":
			match nivel:
				1: cor_anel = Color(0.7, 0.7, 0.7)
				2: cor_anel = Color(0.36, 0.80, 0.42)
				3: cor_anel = Color(0.30, 0.58, 0.95)
			_box(_visual, Vector3(0.24, 0.30, 0.14), Color(0.45, 0.32, 0.20), Vector3(0, 0.18, 0))
			_box(_visual, Vector3(0.18, 0.08, 0.16), Color(0.35, 0.25, 0.15), Vector3(0, 0.36, 0))
	# Anel brilhante no chão
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.44
	var anel := MeshInstance3D.new()
	anel.mesh = torus
	var m := StandardMaterial3D.new()
	m.albedo_color = cor_anel
	m.emission_enabled = true
	m.emission = cor_anel
	m.emission_energy_multiplier = 0.9
	anel.material_override = m
	anel.scale = Vector3(1, 0.25, 1)
	anel.position = Vector3(0, 0.04, 0)
	add_child(anel)

func _box(pai: Node3D, sz: Vector3, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	mi.material_override = m
	mi.position = pos
	pai.add_child(mi)
	return mi

func _process(delta: float) -> void:
	_t += delta
	if _visual != null:
		_visual.rotation.y += 1.4 * delta
		_visual.position.y = sin(_t * 2.2) * 0.05
