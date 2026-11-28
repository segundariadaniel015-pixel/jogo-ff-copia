extends Node
## Toca sons (tiros, passos, hits) com pool de AudioStreamPlayer.

const SONS := {
        "rifle": "res://assets/sons/tiro_rifle.wav",
        "smg": "res://assets/sons/tiro_smg.wav",
        "escopeta": "res://assets/sons/tiro_escopeta.wav",
        "sniper": "res://assets/sons/tiro_sniper.wav",
        "pistola": "res://assets/sons/tiro_pistola.wav",
        "revolver": "res://assets/sons/tiro_pistola.wav",
        "tiro_bot": "res://assets/sons/tiro_bot.wav",
        "hit": "res://assets/sons/hit_metal.wav",
        "passo1": "res://assets/sons/passo1.ogg",
        "passo2": "res://assets/sons/passo2.ogg",
        "passo3": "res://assets/sons/passo3.ogg",
        "passo4": "res://assets/sons/passo4.ogg",
}

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _tempo_passo := 0.0
var _n_passo := 0

func _ready() -> void:
        for i in range(8):
                var p := AudioStreamPlayer.new()
                p.bus = "Master"
                add_child(p)
                _pool.append(p)

func tocar(chave: String, volume_db: float = 0.0) -> void:
        var st := _stream(chave)
        if st == null:
                return
        var p := _livre()
        p.stream = st
        p.volume_db = volume_db
        p.play()

func _livre() -> AudioStreamPlayer:
        for p in _pool:
                if not p.playing:
                        return p
        return _pool[randi() % _pool.size()]

func _stream(chave: String) -> AudioStream:
        if _streams.has(chave):
                return _streams[chave]
        if not SONS.has(chave):
                return null
        var st := load(SONS[chave]) as AudioStream
        if st != null:
                _streams[chave] = st
        return st

## Passos alternados a cada 0.35s
func passo(delta: float) -> void:
        _tempo_passo -= delta
        if _tempo_passo <= 0.0:
                _tempo_passo = 0.35
                _n_passo += 1
                tocar("passo%d" % (1 + (_n_passo % 4)), -8.0)
