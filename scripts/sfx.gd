extends Node
# Autoload Sfx — reproduz sons globais (não posicionais) sem repetição travada

const NOMES := ["tiro", "hit", "dano", "loot", "alarme_zona", "aviao", "salto", "vitoria", "derrota", "passo"]

var streams := {}
var players: Array = []

func _ready() -> void:
    for n in NOMES:
        var s := load("res://assets/sons/%s.wav" % n)
        if s != null:
            streams[n] = s
    for i in range(8):
        var p := AudioStreamPlayer.new()
        add_child(p)
        players.append(p)

func play(nome: String, vol := 0.0, pitch := 1.0) -> void:
    if not streams.has(nome):
        return
    for p in players:
        if not p.playing:
            p.stream = streams[nome]
            p.volume_db = vol
            p.pitch_scale = pitch
            p.play()
            return

func stream(nome: String) -> AudioStream:
    return streams.get(nome)
