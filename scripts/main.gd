extends Node
# Ponto de entrada: alterna menu <-> partida.

var menu: MenuUI
var match_node: Match

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--smoke"):
		_smoke()
		return
	_mostrar_menu()

func _mostrar_menu() -> void:
	if is_instance_valid(match_node):
		match_node.queue_free()
		match_node = null
	if is_instance_valid(menu):
		menu.queue_free()
	menu = MenuUI.new()
	add_child(menu)
	menu.jogar.connect(_iniciar)

func _iniciar() -> void:
	if is_instance_valid(menu):
		menu.queue_free()
		menu = null
	match_node = Match.new()
	add_child(match_node)
	match_node.reiniciar_solicitado.connect(_reiniciar)
	match_node.menu_solicitado.connect(_mostrar_menu)

func _reiniciar() -> void:
	if is_instance_valid(match_node):
		match_node.queue_free()
		match_node = null
	_iniciar()

func _smoke() -> void:
	print("[SMOKE] iniciando teste automatizado...")
	Game.settings["bots"] = 4
	Game.settings["qualidade"] = 0
	_iniciar()
	Engine.time_scale = 4.0
	var t := Timer.new()
	t.wait_time = 40.0
	t.one_shot = true
	add_child(t)
	t.timeout.connect(func():
		var ok := true
		if match_node != null:
			print("[SMOKE] fase=", match_node.fase)
			print("[SMOKE] bots_vivos=", match_node._vivos_bots(), "/", Game.settings["bots"])
			if match_node.player != null:
				print("[SMOKE] player_state=", match_node.player.state, " hp=", match_node.player.hp)
				print("[SMOKE] loot_pickups=", match_node.loot.pickups.size())
				print("[SMOKE] loot_points_mapa=", match_node.map.loot_points.size())
				print("[SMOKE] vivos_total=", match_node.vivos_total())
				if match_node.map.loot_points.size() < 60:
					print("[SMOKE] AVISO: pouco loot")
				if match_node.player.state == "morto":
					ok = ok  # pode morrer, não é falha
		else:
			ok = false
			print("[SMOKE] ERRO: match_node é null")
		print("[SMOKE] FIM ok=", ok)
		get_tree().quit(0 if ok else 1)
	)
	t.start()
