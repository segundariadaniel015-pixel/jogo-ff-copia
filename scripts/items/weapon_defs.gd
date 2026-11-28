class_name WeaponDefs
# Definições estáticas das armas e construtor dos modelos 3D (procedurais).

const WEAPONS := {
	"pistola": {"nome": "Pistola", "curto": "Pistola", "dano": 15, "rpm": 320, "mag": 12, "tipo": "leve", "spread": 1.8, "alcance": 60.0, "auto": false, "recarga": 1.4, "zoom": 0.0, "pellets": 1, "raridade": 0, "recuo": 0.010},
	"smg": {"nome": "Submetralhadora", "curto": "SMG", "dano": 11, "rpm": 780, "mag": 30, "tipo": "leve", "spread": 2.8, "alcance": 48.0, "auto": true, "recarga": 1.9, "zoom": 0.0, "pellets": 1, "raridade": 1, "recuo": 0.007},
	"shotgun": {"nome": "Escopeta", "curto": "Escopeta", "dano": 11, "rpm": 85, "mag": 5, "tipo": "cart", "spread": 6.5, "alcance": 22.0, "auto": false, "recarga": 2.6, "zoom": 0.0, "pellets": 7, "raridade": 1, "recuo": 0.030},
	"rifle": {"nome": "Rifle de Assalto", "curto": "Rifle", "dano": 24, "rpm": 560, "mag": 30, "tipo": "pesada", "spread": 2.0, "alcance": 130.0, "auto": true, "recarga": 2.3, "zoom": 0.0, "pellets": 1, "raridade": 2, "recuo": 0.014},
	"sniper": {"nome": "Sniper", "curto": "Sniper", "dano": 85, "rpm": 38, "mag": 5, "tipo": "pesada", "spread": 0.5, "alcance": 260.0, "auto": false, "recarga": 3.0, "zoom": 1.0, "pellets": 1, "raridade": 3, "recuo": 0.045},
}

const AMMO_LABEL := {"leve": "Leve", "pesada": "Pesada", "cart": "Cartucho"}

const RARITY_COLORS := [Color(0.82, 0.84, 0.87), Color(0.36, 0.80, 0.42), Color(0.30, 0.58, 0.95), Color(0.72, 0.42, 0.95), Color(0.98, 0.78, 0.20)]

static func get_def(id: String) -> Dictionary:
	return WEAPONS[id]

static func intervalo(id: String) -> float:
	return 60.0 / float(WEAPONS[id]["rpm"])

static var _mesh_cache := {}
static var _mats := {}

static func _mat(c: Color, emissao := false) -> StandardMaterial3D:
	var k := c.to_html() + ("e" if emissao else "")
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.8
		if emissao:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 1.6
		_mats[k] = m
	return _mats[k]

static func _box(pai: Node3D, sz: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = sz
	mi.mesh = m
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

static func _cil(pai: Node3D, raio: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO, lados := 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = raio
	m.bottom_radius = raio
	m.height = h
	m.radial_segments = lados
	mi.mesh = m
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

static func mesh_for(id: String) -> Node3D:
	if _mesh_cache.has(id):
		return (_mesh_cache[id] as Node3D).duplicate()
	var root := Node3D.new()
	var metal := Color(0.17, 0.18, 0.20)
	var metal2 := Color(0.25, 0.26, 0.29)
	var madeira := Color(0.42, 0.28, 0.16)
	match id:
		"pistola":
			_box(root, Vector3(0.045, 0.13, 0.05), metal2, Vector3(0, -0.045, 0.03))
			_box(root, Vector3(0.05, 0.055, 0.23), metal, Vector3(0, 0.01, -0.05))
			_box(root, Vector3(0.03, 0.02, 0.05), metal2, Vector3(0, 0.045, -0.14))
		"smg":
			_box(root, Vector3(0.065, 0.10, 0.36), metal, Vector3(0, 0, -0.02))
			_box(root, Vector3(0.045, 0.13, 0.05), metal2, Vector3(0, -0.10, 0.05))
			_box(root, Vector3(0.04, 0.16, 0.05), metal2, Vector3(0, -0.11, -0.06))
			_box(root, Vector3(0.035, 0.05, 0.14), metal2, Vector3(0, 0.01, 0.20))
			_cil(root, 0.012, 0.14, metal, Vector3(0, 0.01, -0.26), Vector3(PI / 2, 0, 0))
		"shotgun":
			_cil(root, 0.022, 0.46, metal, Vector3(0, 0.02, -0.16), Vector3(PI / 2, 0, 0))
			_cil(root, 0.016, 0.36, metal2, Vector3(0, -0.03, -0.13), Vector3(PI / 2, 0, 0))
			_box(root, Vector3(0.05, 0.08, 0.24), metal, Vector3(0, 0, 0.12))
			_box(root, Vector3(0.045, 0.05, 0.12), madeira, Vector3(0, 0.0, -0.28))
			_box(root, Vector3(0.05, 0.10, 0.10), madeira, Vector3(0, -0.05, 0.24))
		"rifle":
			_box(root, Vector3(0.06, 0.10, 0.44), metal, Vector3(0, 0, -0.02))
			_cil(root, 0.014, 0.22, metal, Vector3(0, 0.02, -0.32), Vector3(PI / 2, 0, 0))
			_box(root, Vector3(0.04, 0.20, 0.06), metal2, Vector3(0, -0.13, 0.02), Vector3(0.25, 0, 0))
			_box(root, Vector3(0.04, 0.11, 0.05), metal2, Vector3(0, -0.09, 0.14))
			_box(root, Vector3(0.045, 0.07, 0.20), madeira, Vector3(0, -0.01, 0.30))
			_box(root, Vector3(0.03, 0.025, 0.10), metal2, Vector3(0, 0.065, 0.05))
		"sniper":
			_cil(root, 0.015, 0.72, metal, Vector3(0, 0.02, -0.36), Vector3(PI / 2, 0, 0))
			_box(root, Vector3(0.055, 0.10, 0.34), metal2, Vector3(0, 0, 0.06))
			_cil(root, 0.035, 0.16, metal, Vector3(0, 0.10, -0.04), Vector3(PI / 2, 0, 0))
			_box(root, Vector3(0.05, 0.13, 0.06), metal2, Vector3(0, -0.10, 0.10))
			_box(root, Vector3(0.045, 0.08, 0.22), metal2, Vector3(0, -0.01, 0.30))
	root.name = "Arma_" + id
	# Marcador do cano (para tracer/flash)
	var muz := Node3D.new()
	muz.name = "Muzzle"
	muz.position = Vector3(0, 0.02, -0.40)
	root.add_child(muz)
	_mesh_cache[id] = root
	return root.duplicate()
