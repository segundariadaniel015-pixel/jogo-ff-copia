extends Node
## Definições das armas. Nomes fictícios, estilo arcade.
## Campos: nome, modelo (fbx), dano, cadencia (s), municao, alcance, dispersao,
## recarga (s), som, automatico, balas (escopeta), velocidade_obra (recuo visual)

const LISTA := {
	"rifle": {
		"nome": "AR-7 Volcano",
		"modelo": "AssaultRifle2_1.fbx",
		"dano": 26,
		"cadencia": 0.13,
		"municao": 30,
		"alcance": 160.0,
		"dispersao": 0.025,
		"recarga": 2.2,
		"automatico": true,
		"balas": 1,
		"tamanho": 0.95,
	},
	"smg": {
		"nome": "BP-9 Storm",
		"modelo": "Bullpup_2.fbx",
		"dano": 15,
		"cadencia": 0.08,
		"municao": 40,
		"alcance": 90.0,
		"dispersao": 0.05,
		"recarga": 1.8,
		"automatico": true,
		"balas": 1,
		"tamanho": 0.8,
	},
	"escopeta": {
		"nome": "SG-12 Triton",
		"modelo": "Shotgun_1.fbx",
		"dano": 13,
		"cadencia": 0.9,
		"municao": 6,
		"alcance": 35.0,
		"dispersao": 0.08,
		"recarga": 2.6,
		"automatico": false,
		"balas": 6,
		"tamanho": 0.9,
	},
	"sniper": {
		"nome": "SR-90 Hydra",
		"modelo": "SniperRifle_4.fbx",
		"dano": 85,
		"cadencia": 1.6,
		"municao": 5,
		"alcance": 300.0,
		"dispersao": 0.004,
		"recarga": 3.0,
		"automatico": false,
		"balas": 1,
		"tamanho": 1.05,
	},
	"pistola": {
		"nome": "PT-9 Orion",
		"modelo": "Pistol_3.fbx",
		"dano": 18,
		"cadencia": 0.28,
		"municao": 12,
		"alcance": 70.0,
		"dispersao": 0.035,
		"recarga": 1.4,
		"automatico": false,
		"balas": 1,
		"tamanho": 0.55,
	},
	"revolver": {
		"nome": "RV-44 Vulcan",
		"modelo": "Revolver_2.fbx",
		"dano": 40,
		"cadencia": 0.7,
		"municao": 6,
		"alcance": 100.0,
		"dispersao": 0.02,
		"recarga": 2.8,
		"automatico": false,
		"balas": 1,
		"tamanho": 0.6,
	},
}

## Ordem de raridade para o loot
const ORDEM := ["pistola", "smg", "escopeta", "revolver", "rifle", "sniper"]

func aleatoria_excluindo(excluidas: Array) -> String:
	var opcoes: Array = []
	for k in ORDEM:
		if not excluidas.has(k):
			opcoes.append(k)
	if opcoes.is_empty():
		return "pistola"
	return opcoes[randi() % opcoes.size()]
