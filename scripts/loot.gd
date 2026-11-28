extends Area3D
# Loot — caixas de vida/escudo (FF Lite v2)

var tipo := 0
var t := 0.0
var y_base := 0.0

@onready var malha: MeshInstance3D = $Malha

func _ready() -> void:
    tipo = randi() % 2
    Modelos.aplicar(malha, "extras_glb", 0, 1.0)
    y_base = position.y
    body_entered.connect(_pegou)

func _process(delta: float) -> void:
    t += delta
    malha.rotation.y = t * 1.5
    position.y = y_base + sin(t * 2.2) * 0.08   # boia no ar, mais "BR"

func _pegou(corpo: Node3D) -> void:
    if Controle.estado != 0 or Controle.fase < 2:
        return
    if corpo.is_in_group("jogador"):
        if tipo == 0:
            Controle.escudo = mini(100, Controle.escudo + 50)
            Controle.aviso = "ESCUDO +50"   # v1 tinha "ESCOUDO" (typo)
        else:
            Controle.vida = mini(200, Controle.vida + 50)
            Controle.aviso = "VIDA +50"
        Controle.aviso_timer = 1.5
        Sfx.play("loot", -2.0)
        queue_free()
