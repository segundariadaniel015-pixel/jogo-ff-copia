# FF LITE v2 — Battle Royale (Godot 4.4)

Projeto completo de battle royale mobile feito em Godot 4.4, com assets livres (CC0).
**Nenhum arquivo do jogo original Sigma/Free Fire foi usado.**

## Como abrir

1. Instale o Godot 4.4 ou superior (https://godotengine.org/download).
2. Abra o Godot → **Import** → selecione o arquivo `project.godot` desta pasta.
3. Aperte F5 (ou o botão de play) para rodar no PC e testar.

## Como gerar o APK (Android)

1. No Godot, vá em **Editor → Editor Settings → Export → Android** e configure o
   Android SDK + keystore (uma vez só).
2. **Project → Export…** → selecione o preset **Android** (já criado) →
   **Export Project** → salve como `fflite.apk`.
3. Instale o APK no celular (ative "Instalar apps desconhecidos").

> O preset já vem configurado: orientação paisagem, GL Compatibility
> (leve para celular), arm64-v8a + armeabi-v7a.

## O que tem no jogo

- **Menu inicial com 6 skins** para escolher (cores de roupa/pele/cabelo)
- **Avião que cruza o mapa** → salto com SALTAR → **queda livre e paraquedas** (abre em 35 m)
- **Mapa de 320 × 320 m gerado por código** com seed fixa (sempre o mesmo):
  - 4 POIs: Vila Aurora, Centro (prédios grandes + postes), Porto Seco, Fazenda Velha
  - Malha de ruas, ~90 árvores, arbustos, rochas e carros espalhados
  - Relevo suave (áreas dos POIs achatadas)
- **Zona que fecha em 4 fases** (150 → 95 → 55 → 26 → 12 m) com aviso no HUD,
  círculo azul visual e dano crescente fora dela
- **6 armas de verdade** (modelos 3D, som, munição, recarga, troca):
  - PT-9 Orion (pistola) — inicial
  - BP-9 Storm (SMG), SG-12 Triton (escopeta, 6 balas), RV-44 Vulcan (revólver),
    AR-7 Volcano (rifle), SR-90 Hydra (sniper)
- **Loot**: medkit (vida +50), escudo (+50), munição e armas — caixas coloridas
  (vermelha = vida, azul = escudo, amarela = munição, arma flutuando)
- **6 bots** com IA: patrulham os POIs, perseguem e atiram quando te veem (28 m),
  circulam em combate, dropam loot ao morrer
- **HUD estilo FF**: joystick virtual, ATIRAR/PULAR/PEGAR/RECARGAR/ARMA/SALTAR,
  radar com bots e zona, bússola, killfeed, barras de vida/escudo, hit marker,
  telas de VITÓRIA e DERROTA com "jogar de novo"
- **Animações** no personagem: idle, andar, correr, pular e morte
- **Sons**: tiros por arma, passos e hit

## Estrutura

```
scripts/
  controle.gd   — estado global da partida (autoload)
  armas.gd      — definições das 6 armas (autoload)
  modelos.gd    — carregador de modelos + skins (autoload)
  som.gd        — pool de sons (autoload)
  main.gd       — monta o mundo: ambiente, mapa, zona, avião, player, bots, HUD
  cenario.gd    — gerador do mapa (terreno, ruas, POIs, vegetação, loot)
  player.gd     — jogador: avião/queda/chão, tiro, recarga, troca de arma
  bot.gd        — IA dos bots
  zona.gd       — zona em 4 fases
  loot.gd       — itens de loot
  aviao.gd      — avião da introdução
  hud.gd        — HUD e menu completo
scenes/main.tscn — cena principal (tudo é montado por código)
```

## Ajustes rápidos (tudo no topo dos scripts)

- Quantidade de bots: `QTD_BOTS` em `scripts/main.gd`
- Armas (dano, cadência, munição): dicionário `LISTA` em `scripts/armas.gd`
- Fases da zona: constante `FASES` em `scripts/zona.gd`
- Tamanho do mapa e POIs: `TAM_MAPA` e `POS_POIS` em `scripts/cenario.gd`
- Skins (cores): lista `SKINS` em `scripts/modelos.gd`

## Créditos (todos CC0 — uso livre)

- **Modelos 3D e animações**: Quaternius — https://quaternius.com
  (Animated Man, Ultimate Guns, Ultimate Nature, Textured Buildings, Streets,
  Cars, Buildings, Animation Library)
- **Sons de tiro**: "Gunshot Sounds" e "Gunshots!" — https://opengameart.org (CC0)
- **Passos**: "Fantozzi's Footsteps" — https://opengameart.org (CC0)

Licença dos assets: Creative Commons Zero (CC0 1.0).
