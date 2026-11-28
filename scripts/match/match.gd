class_name Match extends Node3D
# Controla a partida: lobby -> avião -> jogo -> fim.

signal reiniciar_solicitado
signal menu_solicitado

var rng := RandomNumberGenerator.new()
var map: MapGenerator
var loot: LootManager
var zone: Zone
var plane: DropPlane
var fx: FX
var player: Player
var bots := []
var hud
var fase := "lobby"  # lobby, aviao, jogo, fim
var fase_t := 3.5
var tempo_partida := 0.0
var total := 1

var _attr_t := 22.0
var _zona_dano_t := 1.0
var _fps_acc := 0.0
var _fps_n := 0
var _fps_t := 5.0
var _degraus := 0
var _sol: DirectionalLight3D

func _ready() -> void:
        rng.seed = int(Time.get_unix_time_from_system()) % 1000000
        total = int(Game.settings["bots"]) + 1
        _ambiente()
        var q := int(Game.settings["qualidade"])
        map = MapGenerator.new()
        add_child(map)
        map.build(rng, q)
        loot = LootManager.new()
        add_child(loot)
        loot.gerar(map.loot_points, rng)
        fx = FX.new()
        add_child(fx)
        zone = Zone.new()
        add_child(zone)
        # Avião
        plane = DropPlane.new()
        var ang := rng.randf_range(0, TAU)
        var dir := Vector3(cos(ang), 0, sin(ang))
        plane.p0 = -dir * 240.0 + Vector3(0, 165, 0)
        plane.p1 = dir * 240.0 + Vector3(0, 165, 0)
        plane.dur = 14.0
        add_child(plane)
        plane.ejetar_todos.connect(_ejetar_todos)
        # Jogador
        player = Player.new()
        add_child(player)
        player.global_position = plane.global_position + Vector3(0, -3.0, 0)
        # HUD
        hud = HUD.new()
        add_child(hud)
        hud.setup(player, self)
        player.setup(self, hud, fx)
        loot.player = player
        zone.aviso.connect(hud.aviso_zona)
        # Bots
        var n := int(Game.settings["bots"])
        for i in range(n):
                var b := Bot.new()
                b.nome = "%s_%d" % [Game.NOMES_BOTS[i % Game.NOMES_BOTS.size()], (i / Game.NOMES_BOTS.size()) + 1]
                add_child(b)
                b.global_position = plane.global_position + Vector3(0, -3.0, 0)
                var poi: Dictionary = map.pois[rng.randi_range(0, map.pois.size() - 1)]
                var alvo: Vector2 = poi["pos"] + Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14))
                b.set_eject(rng.randf_range(0.15, 0.78), Vector3(alvo.x, 0, alvo.y))
                b.setup(self, fx)
                bots.append(b)

func _ambiente() -> void:
        var we := WorldEnvironment.new()
        var env := Environment.new()
        var sky := Sky.new()
        var mat := ProceduralSkyMaterial.new()
        mat.sky_top_color = Color(0.30, 0.56, 0.86)
        mat.sky_horizon_color = Color(0.72, 0.82, 0.90)
        mat.ground_bottom_color = Color(0.30, 0.40, 0.34)
        mat.ground_horizon_color = Color(0.72, 0.82, 0.90)
        sky.sky_material = mat
        env.background_mode = Environment.BG_SKY
        env.sky = sky
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
        env.ambient_light_energy = 1.0
        we.environment = env
        add_child(we)
        _sol = DirectionalLight3D.new()
        _sol.rotation = Vector3(deg_to_rad(-52), deg_to_rad(35), 0)
        _sol.light_energy = 1.15
        _sol.shadow_enabled = int(Game.settings["qualidade"]) >= 1
        add_child(_sol)

func _ejetar_todos() -> void:
        for b in bots:
                if is_instance_valid(b) and b.state == "plano":
                        b.ejetar()
        if is_instance_valid(player) and player.state == "plano":
                player.sair_aviao()
func _physics_process(delta: float) -> void:
        match fase:
                "lobby":
                        fase_t -= delta
                        if fase_t <= 0.0:
                                fase = "aviao"
                "aviao":
                        if is_instance_valid(player) and player.state != "plano":
                                fase = "jogo"
                                zone.iniciar(rng)
                                # Bots que ainda estão no avião já têm ejeção automática
                        if is_instance_valid(player) and player.state == "plano" and plane.t >= 0.82:
                                player.sair_aviao()
                "jogo":
                        tempo_partida += delta
                        zone.update_zona(delta)
                        _zona_dano_t -= delta
                        if _zona_dano_t <= 0.0:
                                _zona_dano_t = 1.0
                                for ent in get_tree().get_nodes_in_group("entity"):
                                        if is_instance_valid(ent) and ent.state != "morto" and zone.fora_da_zona(ent.global_position):
                                                ent.receber_dano(zone.dps_atual(), null, Vector3.ZERO)
                        _attr_t -= delta
                        if _attr_t <= 0.0:
                                _attr_t = rng.randf_range(18.0, 30.0)
                                _desgaste()
                        if _vivos_bots() == 0 and is_instance_valid(player) and player.state != "morto":
                                _fim(true, 1)
                "fim":
                        pass

func _process(delta: float) -> void:
        # Qualidade adaptativa (celular fraco)
        _fps_acc += Engine.get_frames_per_second()
        _fps_n += 1
        _fps_t -= delta
        if _fps_t <= 0.0:
                var media := _fps_acc / maxf(_fps_n, 1)
                _fps_acc = 0.0
                _fps_n = 0
                _fps_t = 5.0
                if media < 24.0 and _degraus == 0:
                        _degraus = 1
                        map.set_grass_visible(false)
                        if _sol != null:
                                _sol.shadow_enabled = false
                elif media < 17.0 and _degraus == 1:
                        _degraus = 2

func _desgaste() -> void:
        # Bots longe do jogador se eliminam entre si (o número de vivos cai como no FF)
        var vivos := []
        for b in bots:
                if is_instance_valid(b) and b.state != "morto" and player != null:
                        if b.global_position.distance_to(player.global_position) > 130.0:
                                vivos.append(b)
        if vivos.size() >= 2 and _vivos_bots() > 6:
                var vitima: Bot = vivos[rng.randi() % vivos.size()]
                var assassino: Bot = vivos[rng.randi() % vivos.size()]
                if vitima == assassino:
                        assassino = vivos[(vivos.find(vitima) + 1) % vivos.size()]
                vitima.receber_dano(9999.0, assassino, Vector3.ZERO)

func _vivos_bots() -> int:
        var n := 0
        for b in bots:
                if is_instance_valid(b) and b.state != "morto":
                        n += 1
        return n

func vivos_total() -> int:
        var n := _vivos_bots()
        if is_instance_valid(player) and player.state != "morto":
                n += 1
        return n

func on_player_morreu() -> void:
        var place := _vivos_bots() + 1
        _fim(false, place)

func _fim(win: bool, place: int) -> void:
        if fase == "fim":
                return
        fase = "fim"
        Game.last_result = {"win": win, "place": place, "kills": player.kills, "tempo": tempo_partida, "total": total}
        for b in bots:
                if is_instance_valid(b):
                        b.set_physics_process(false)
        player.set_physics_process(false)
        Game.play_ui("booyah" if win else "derrota")
        hud.mostrar_fim(win, place, player.kills, tempo_partida, total)

func feed_msg(txt: String) -> void:
        if hud != null:
                hud.feed_msg(txt)

func feed_erro(nome_vitima: String, atacante) -> void:
        var nome_atac := "Zona"
        if atacante != null and is_instance_valid(atacante):
                if atacante.is_in_group("player"):
                        nome_atac = "Você"
                elif atacante.is_in_group("bot"):
                        nome_atac = atacante.nome
        if hud != null:
                hud.feed_msg("%s eliminou %s" % [nome_atac, nome_vitima])

func reiniciar() -> void:
        reiniciar_solicitado.emit()

func ir_menu() -> void:
        menu_solicitado.emit()
