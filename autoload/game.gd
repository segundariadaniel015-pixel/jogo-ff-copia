extends Node
# Autoload "Game": configurações, skins, sons e utilidades globais.

const SKINS := [
	{"nome": "Azul", "camisa": Color(0.22, 0.44, 0.83), "calca": Color(0.27, 0.31, 0.39), "pele": Color(0.89, 0.69, 0.55), "capuz": Color(0.15, 0.19, 0.27), "mochila": Color(0.55, 0.34, 0.16), "acento": Color(0.98, 0.78, 0.20)},
	{"nome": "Militar", "camisa": Color(0.27, 0.36, 0.24), "calca": Color(0.22, 0.26, 0.20), "pele": Color(0.72, 0.52, 0.38), "capuz": Color(0.13, 0.16, 0.12), "mochila": Color(0.32, 0.38, 0.26), "acento": Color(0.55, 0.75, 0.35)},
	{"nome": "Raposa", "camisa": Color(0.88, 0.45, 0.15), "calca": Color(0.20, 0.20, 0.24), "pele": Color(0.91, 0.72, 0.58), "capuz": Color(0.35, 0.18, 0.08), "mochila": Color(0.45, 0.26, 0.10), "acento": Color(1.0, 0.62, 0.20)},
	{"nome": "Neon", "camisa": Color(0.95, 0.30, 0.62), "calca": Color(0.16, 0.14, 0.22), "pele": Color(0.84, 0.66, 0.52), "capuz": Color(0.45, 0.12, 0.30), "mochila": Color(0.55, 0.20, 0.42), "acento": Color(1.0, 0.35, 0.70)},
	{"nome": "Vermelho", "camisa": Color(0.80, 0.16, 0.16), "calca": Color(0.14, 0.14, 0.16), "pele": Color(0.60, 0.42, 0.30), "capuz": Color(0.10, 0.10, 0.12), "mochila": Color(0.40, 0.12, 0.12), "acento": Color(1.0, 0.25, 0.25)},
	{"nome": "Ártico", "camisa": Color(0.88, 0.92, 0.96), "calca": Color(0.55, 0.62, 0.70), "pele": Color(0.93, 0.78, 0.64), "capuz": Color(0.70, 0.78, 0.86), "mochila": Color(0.75, 0.82, 0.90), "acento": Color(0.45, 0.85, 1.0)},
	{"nome": "Ouro", "camisa": Color(0.95, 0.80, 0.25), "calca": Color(0.15, 0.15, 0.18), "pele": Color(0.55, 0.40, 0.28), "capuz": Color(0.20, 0.16, 0.06), "mochila": Color(0.70, 0.55, 0.15), "acento": Color(1.0, 0.85, 0.30)},
	{"nome": "Sombra", "camisa": Color(0.12, 0.12, 0.16), "calca": Color(0.09, 0.09, 0.12), "pele": Color(0.45, 0.32, 0.24), "capuz": Color(0.30, 0.10, 0.45), "mochila": Color(0.20, 0.15, 0.28), "acento": Color(0.65, 0.35, 0.95)},
]

const NOMES_BOTS := ["Lua", "Kaiser", "Nova", "Zephyr", "Tigra", "Blaze", "Frost", "Rex", "Mika", "Dante", "Vega", "Onyx", "Puma", "Iris", "Falcao", "Sombra", "Ariel", "Tucano", "Bravo", "Cobre", "Duna", "Eco", "Faro", "Gelo", "Halo", "Jato", "Kraken", "Lince", "Magma", "Neblina", "Onda", "Pixel", "Quartzo", "Raio", "Serra", "Tempo"]

var settings := {"sens": 1.0, "bots": 25, "qualidade": 1, "skin": 0, "som": true}
var sfx := {}
var last_result := {"win": false, "place": 1, "kills": 0, "tempo": 0.0, "total": 1}

func _ready() -> void:
	randomize()
	_carregar_sons()
	carregar_config()

func _carregar_sons() -> void:
	var nomes := ["pistola", "smg", "rifle", "shotgun", "sniper", "reload", "hit", "kill", "pickup", "heal", "chute", "booyah", "derrota", "click", "zona", "plano"]
	for n in nomes:
		var p := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(p):
			sfx[n] = load(p)

func som_on() -> bool:
	return bool(settings["som"])

func play_ui(nome: String, volume_db := -6.0) -> void:
	if not sfx.has(nome) or not som_on():
		return
	var p := AudioStreamPlayer.new()
	p.stream = sfx[nome]
	p.volume_db = volume_db
	get_tree().root.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func play_3d(nome: String, pos: Vector3, volume_db := 0.0) -> void:
	if not sfx.has(nome) or not som_on():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = sfx[nome]
	p.volume_db = volume_db
	p.max_distance = 100.0
	p.unit_size = 8.0
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)

func salvar_config() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("cfg", k, settings[k])
	cf.save("user://fflite.cfg")

func carregar_config() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://fflite.cfg") != OK:
		return
	for k in settings.keys():
		settings[k] = cf.get_value("cfg", k, settings[k])
