extends Node
## Estado global da partida (equivalente ao controle.gd antigo, ampliado).

signal hud_mudou

## Estados: 0 = jogando, 1 = vitoria, 2 = derrota, 3 = menu
var estado := 3
## Fases: 0 = aviao, 1 = queda, 2 = chao
var fase := 0

var vida := 100
var escudo := 0
var abates := 0
var cam_yaw := 0.0
var altitude := 0.0
var paraquedas := false

## Entradas do HUD -> entidades
var movimento := Vector2.ZERO
var olhar := Vector2.ZERO
var pular := false
var atirar := false
var saltar := false
var recarregar := false
var trocar_arma := false
var pegar := false
var hit_marker := 0.0
var killfeed: Array[String] = []

## Armas do jogador
var armas_do_jogador: Array[String] = ["pistola"]
var arma_atual := "pistola"
var municoes := {"pistola": 12}
var municoes_reserva := 60
var recarregando := 0.0
var skin := 0

## Zona (preenchido por zona.gd)
var zona_raio := 0.0
var zona_centro := Vector3.ZERO
var zona_avisando := false
var zona_segundos := 0
var fora_da_zona := false

## Referencias
var posicao_player := Vector3.ZERO
var posicoes_bots: Array[Vector3] = []
var vidas_bots: Array[int] = []

func iniciar_partida() -> void:
        estado = 0
        fase = 0
        vida = 100
        escudo = 0
        abates = 0
        paraquedas = false
        movimento = Vector2.ZERO
        olhar = Vector2.ZERO
        pular = false
        atirar = false
        saltar = false
        recarregar = false
        trocar_arma = false
        pegar = false
        hit_marker = 0.0
        killfeed.clear()
        posicoes_bots.clear()
        vidas_bots.clear()
        armas_do_jogador = ["pistola"]
        arma_atual = "pistola"
        municoes = {"pistola": Armas.LISTA["pistola"]["municao"]}
        municoes_reserva = 60
        recarregando = 0.0
        fora_da_zona = false

func dano_player(qtd: int) -> void:
        if estado != 0:
                return
        if escudo > 0:
                var absorvido := mini(escudo, qtd)
                escudo -= absorvido
                qtd -= absorvido
        vida -= qtd
        hud_mudou.emit()
        if vida <= 0:
                vida = 0
                estado = 2

func curar(qtd: int) -> void:
        vida = mini(100, vida + qtd)
        hud_mudou.emit()

func adicionar_escudo(qtd: int) -> void:
        escudo = mini(50, escudo + qtd)
        hud_mudou.emit()

func trocar_arma_para(chave: String) -> bool:
        if chave == arma_atual or not armas_do_jogador.has(chave):
                return false
        arma_atual = chave
        recarregando = 0.0
        hud_mudou.emit()
        return true

func add_arma(chave: String) -> bool:
        if armas_do_jogador.size() >= 3:
                return false
        if not armas_do_jogador.has(chave):
                armas_do_jogador.append(chave)
                municoes[chave] = Armas.LISTA[chave]["municao"]
                return true
        municoes[chave] = mini(Armas.LISTA[chave]["municao"], municoes[chave] + 15)
        return false

func add_municao(qtd: int) -> void:
        municoes_reserva = mini(120, municoes_reserva + qtd)
        hud_mudou.emit()

func registrar_abate(nome_bot: String) -> void:
        abates += 1
        killfeed.append("Voce abateu %s" % nome_bot)
        if killfeed.size() > 4:
                killfeed.pop_front()
        hud_mudou.emit()
