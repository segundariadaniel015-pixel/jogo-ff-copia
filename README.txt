================================================================
FF LITE v2.0 — Battle Royale pessoal (Godot 4.4)
================================================================

O QUE MUDOU NESTA VERSÃO (correções do vídeo):
  1. Personagem VISÍVEL sempre (modelo 3D embutido no projeto,
     animado: correr, mira, queda livre, paraquedas, morte).
  2. Você NÃO cai mais armado. Começa de mãos vazias — precisa
     procurar loot: 5 armas, munição, kit médico, bandagem,
     colete e mochila (níveis 1/2/3 aumentam o que você carrega).
  3. AVIÃO + PARAQUEDAS para VOCÊ e para TODOS os bots
     (cada bot salta em um ponto do mapa, igual FF).
  4. CONTROLES estilo Free Fire:
     - Alavanca (esquerda): move o personagem. Empurre até a
       borda para correr.
     - Deslize o dedo na tela (lado direito): gira a câmera.
     - Botões: FOGO, MIRA, SALTO, AGACHAR, REC (recarregar),
       KIT/BAND (curar), 1/2 (trocar arma), PEGAR (coletar).
  5. Mapa NOVO: ilha com mar, praia, estradas, 7 locais
     (Centro, Vila Norte, FAROL listrado vermelho/branco,
     Porto Seco, Granja, Depósito, Acampamento), casas com
     porta para entrar e loot dentro, árvores e pedras.
  6. HUD estilo FF: BUSCANDO PARTIDA, RANQUEADA - SOLO 1/N,
     VIVOS, ABATE, PING, bússola, minimapa, kill feed,
     vida 200, mira, luneta da sniper, BOOYAH! no final.
  7. Zona branca que encolhe em 5 fases + dano fora da zona.
  8. Bots com IA: caem de paraquedas, saqueiam loot, brigam
     entre si e com você, se curam, correm para a zona.
  9. Sons de tiro/recarga/loot/BOOYAH gerados (sem copyright).
 10. Qualidade adaptativa: se o celular não aguenta, o jogo
     desliga grama e sombras sozinho.

COMO ABRIR:
  1. Instale o Godot 4.4 (https://godotengine.org).
  2. Abra o Godot -> Importar -> escolha a pasta deste projeto
     (o arquivo project.godot).
  3. Aperte F5 para jogar no PC (WASD move, mouse gira câmera,
     clique esquerdo atira, E pega loot, R recarrega, 1/2 troca
     arma, Q usa kit, F usa bandagem, C agacha, Espaço salta).

COMO GERAR O APK (Android):
  1. Editor -> Gerenciador de Sistemas de Exportação -> baixe os
     "Export Templates" do Godot 4.4.
  2. Precisa do Android Studio / SDK + JDK 17 configurado
     (Editor -> Configurações do Editor -> Exportação -> Android).
  3. Projeto -> Exportar -> preset "Android" (já configurado:
     pacote com.pessoal.fflite, paisagem, arm64).
  4. Exporte o .apk e instale no celular
     (permitir "instalar apps desconhecidos").

OBS. IMPORTANTE (uso pessoal):
  - Todos os modelos, mapas e sons foram criados do zero
    (procedurais) — nada foi retirado de Free Fire, Sigma ou
    qualquer jogo comercial. Pode jogar, modificar e compilar
    à vontade, mas NÃO publique/distribua usando nomes, logos
    ou assets de outras empresas.

ESTRUTURA DO PROJETO:
  autoload/game.gd .............. configurações, skins, sons
  scripts/main.gd ............... menu <-> partida
  scripts/ui/menu.gd ............ menu (jogar/skins/ajustes)
  scripts/ui/hud.gd ............. HUD completo
  scripts/ui/touch_ui.gd ........ alavanca + botões de toque
  scripts/match/match.gd ........ fases da partida, bots, zona
  scripts/match/map_generator.gd  geração da ilha
  scripts/match/plane.gd ........ avião
  scripts/match/zone.gd ......... zona branca
  scripts/match/loot_manager.gd . loot no mapa
  scripts/entities/player.gd .... jogador
  scripts/entities/bot.gd ....... IA dos bots
  scripts/entities/character_view.gd  personagem 3D animado
  scripts/items/*.gd ............ armas e itens de loot
  assets/sfx/*.wav .............. sons gerados
  tools/validate.gd ............. checagem de scripts
================================================================
