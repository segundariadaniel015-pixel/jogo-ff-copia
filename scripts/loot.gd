extends Area3D

var tipo := 0

func _ready() -> void:
    tipo = randi() % 2
    body_entered.connect(_pegou)

func _process(delta: float) -> void:
    rotate_y(delta * 1.5)

func _pegou(corpo: Node3D) -> void:
    if Controle.estado != 0 or Controle.fase < 2:
        return
    if corpo.is_in_group("jogador"):
        if tipo == 0:
            Controle.escudo = mini(100, Controle.escudo + 50)
            Controle.aviso = "ESCOUDO +50"
        else:
            Controle.vida = mini(200, Controle.vida + 50)
            Controle.aviso = "VIDA +50"
        Controle.aviso_timer = 1.5
        queue_free()
