extends Area3D
## Caixa de loot: medkit, escudo, munição ou arma.

var tipo := "medkit"    # medkit | escudo | municao | arma
var chave_arma := ""
var rotaciona := true

@onready var malha: Node3D = $Malha

func _ready() -> void:
	add_to_group("loot")
	montar_visual()

func montar_visual() -> void:
	if malha == null:
		return
	for c in malha.get_children():
		c.queue_free()
	if tipo == "arma":
		var def: Dictionary = Armas.LISTA.get(chave_arma, Armas.LISTA["pistola"])
		Modelos.aplicar_por_nome(malha, "armas", def["modelo"], float(def["tamanho"]))
		malha.scale = Vector3.ONE * 2.2
	elif tipo == "escudo":
		var esc := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.45, 0.55, 0.18)
		esc.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.6, 0.95)
		mat.roughness = 0.4
		esc.material_override = mat
		malha.add_child(esc)
	elif tipo == "municao":
		var cx := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.5, 0.28, 0.35)
		cx.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.65, 0.2)
		cx.material_override = mat
		malha.add_child(cx)
	else:
		var mk := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.42, 0.42, 0.42)
		mk.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.2, 0.25)
		mk.material_override = mat
		malha.add_child(mk)

func _process(delta: float) -> void:
	if rotaciona:
		malha.rotation.y += delta * 1.6

func coletar(player: Node3D) -> void:
	match tipo:
		"medkit":
			Controle.curar(50)
		"escudo":
			Controle.adicionar_escudo(50)
		"municao":
			Controle.add_municao(30)
		"arma":
			Controle.add_arma(chave_arma)
			player.set("recarga_tiro", 0.0)
	queue_free()
