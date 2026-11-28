class_name DropPlane extends Node3D
# Avião que cruza o mapa; player e bots saltam dele.

signal ejetar_todos

var p0 := Vector3.ZERO
var p1 := Vector3.ZERO
var dur := 13.0
var t := 0.0
var ativo := true
var _prop: Node3D
var _som_t := 0.0
var _aviso_feito := false

func _ready() -> void:
	# Fuselagem
	var grupo := Node3D.new()
	add_child(grupo)
	var fus := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 1.15
	cm.height = 9.0
	cm.radial_segments = 12
	fus.mesh = cm
	fus.rotation = Vector3(0, 0, PI * 0.5)
	fus.material_override = _mat(Color(0.92, 0.93, 0.95))
	grupo.add_child(fus)
	var nariz := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.15
	sm.height = 2.3
	nariz.mesh = sm
	nariz.position = Vector3(4.5, 0, 0)
	nariz.material_override = _mat(Color(0.85, 0.87, 0.90))
	grupo.add_child(nariz)
	# Faixa vermelha
	var faixa := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 1.18
	cm2.bottom_radius = 1.18
	cm2.height = 1.4
	cm2.radial_segments = 12
	faixa.mesh = cm2
	faixa.rotation = Vector3(0, 0, PI * 0.5)
	faixa.position = Vector3(1.2, 0, 0)
	faixa.material_override = _mat(Color(0.82, 0.25, 0.22))
	grupo.add_child(faixa)
	# Asas
	var asa := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.22, 12.0)
	asa.mesh = bm
	asa.position = Vector3(0.5, 0.45, 0)
	asa.material_override = _mat(Color(0.88, 0.89, 0.92))
	grupo.add_child(asa)
	# Cauda
	var cauda := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(0.9, 1.8, 0.16)
	cauda.mesh = bm2
	cauda.position = Vector3(-4.2, 1.0, 0)
	cauda.material_override = _mat(Color(0.85, 0.86, 0.90))
	grupo.add_child(cauda)
	# Hélice girando
	_prop = Node3D.new()
	_prop.position = Vector3(5.6, 0, 0)
	grupo.add_child(_prop)
	for i in range(2):
		var pa := MeshInstance3D.new()
		var bm3 := BoxMesh.new()
		bm3.size = Vector3(0.12, 3.0, 0.28)
		pa.mesh = bm3
		pa.rotation = Vector3(0, 0, PI * 0.5 * i)
		pa.material_override = _mat(Color(0.20, 0.20, 0.24))
		_prop.add_child(pa)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m

func _process(delta: float) -> void:
	if not ativo:
		return
	t += delta / dur
	global_position = p0.lerp(p1, clampf(t, 0.0, 1.0))
	_prop.rotation.x += delta * 28.0
	_som_t -= delta
	if _som_t <= 0.0:
		Game.play_3d("plano", global_position, 2.0)
		_som_t = 2.4
	if t >= 0.97 and not _aviso_feito:
		_aviso_feito = true
		ejetar_todos.emit()
	if t >= 1.0:
		ativo = false
		visible = false
