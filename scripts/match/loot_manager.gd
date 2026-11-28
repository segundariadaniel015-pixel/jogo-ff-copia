class_name LootManager extends Node3D
# Cria e organiza os itens de loot no mapa; faz culling por distância.

var pickups := []
var player: Node3D
var _cull_t := 0.0

func gerar(pontos: Array, rng: RandomNumberGenerator) -> void:
        for p in pontos:
                var pk := Pickup.new()
                pk.setup(_escolher(rng))
                add_child(pk)
                pk.global_position = p
                pickups.append(pk)

func _escolher(rng: RandomNumberGenerator) -> Dictionary:
        var sorte := rng.randf()
        if sorte < 0.40:
                var w := _sortear_arma(rng)
                return {"kind": "arma", "weapon_id": w}
        elif sorte < 0.62:
                var tipo: String = ["leve", "leve", "pesada", "cart"][rng.randi() % 4]
                var qtd: int = {"leve": 30, "pesada": 20, "cart": 8}[tipo]
                return {"kind": "municao", "ammo_tipo": tipo, "ammo_qtd": qtd}
        elif sorte < 0.72:
                return {"kind": "kit"}
        elif sorte < 0.82:
                return {"kind": "bandagem", "ammo_qtd": 2}
        elif sorte < 0.90:
                return {"kind": "colete"}
        else:
                return {"kind": "mochila", "nivel": rng.randi_range(1, 3)}

func _sortear_arma(rng: RandomNumberGenerator) -> String:
        var s := rng.randf()
        if s < 0.28:
                return "pistola"
        elif s < 0.52:
                return "smg"
        elif s < 0.68:
                return "shotgun"
        elif s < 0.90:
                return "rifle"
        return "sniper"

func soltar_arma(pos: Vector3, weapon_id: String) -> void:
        var pk := Pickup.new()
        pk.setup({"kind": "arma", "weapon_id": weapon_id})
        add_child(pk)
        pk.global_position = pos
        pickups.append(pk)

func _physics_process(delta: float) -> void:
        _cull_t -= delta
        if _cull_t > 0.0:
                return
        _cull_t = 0.35
        if player == null or not is_instance_valid(player):
                return
        var ppos: Vector3 = player.global_position
        for pk in pickups:
                if is_instance_valid(pk):
                        pk.visible = pk.global_position.distance_to(ppos) < 75.0
