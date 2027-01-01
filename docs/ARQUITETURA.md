# Arquitetura, otimização, testes e limitações

## Estrutura

| Caminho | Responsabilidade |
|---|---|
| `scripts/game_config.gd`, `save_manager.gd` | parâmetros centrais; opções e progresso em `user://` |
| `scripts/player_controller.gd` | movimentação, travessia, superfícies, vida, interação |
| `scripts/portal*.gd` | posicionamento válido, travessia, feixes e visão através das fendas |
| `scripts/physics_object.gd` | cubo e prisma |
| `scripts/puzzle_manager.gd` | circuitos lógicos (E/OU, invertido) |
| `scripts/elements/` | botões, portas, plataformas, lasers, pontes, géis, sentinelas etc. |
| `scripts/chamber_manager.gd`, `zone.gd`, `room.gd` | salas: montagem, objetivos, retorno, reinício |
| `rooms/` | layout do mapa principal e dos desafios |
| `debug/` | console, comandos e painel de depuração |
| `ui/`, `scenes/` | controles, menus e cenas |
| `tests/` | testes de ponta a ponta (fora do APK) |

## Otimização

- Geometria fixa agrupada em uma malha por material e um corpo de colisão por zona.
  Nas capturas de teste, a tela ficou entre 36 e 73 chamadas de desenho.
- Iluminação por vértice, sem luzes extras; sombras só na qualidade Alta.
- Só são desenhadas a zona atual, as vizinhas e as que têm fenda aberta.
- A visão pela fenda só é renderizada quando a fenda está à vista, em resolução reduzida (desligada na Baixa).
- Escala de resolução 3D por qualidade, limite de FPS e APK de lançamento (release).

## Testes (102 verificações)

Um jogador automático conclui o mapa principal e os quatro desafios. Também são cobertos: posicionamento
válido e inválido, travessia nos dois sentidos e de cubos, momento, saída bloqueada, queda, pausa,
comandos do console, multitoque e botões em 16:9, 20:9 e 4:3.

## Limitações conhecidas

- **Não testado em aparelho físico.** FPS, toque, aquecimento e ciclo de vida precisam de teste real.
- A travessia acontece quando o corpo toca a fenda; não dá para ficar metade de cada lado.
- Não há fenda dentro de fenda (sem recursão) na imagem.
- A fenda não se ajusta sozinha ao centro de um feixe: mire onde a ponte ou o laser bate.
- Fendas não abrem em superfícies móveis.
- Duas fendas no chão permitem queda contínua; use o joystick para sair.
- Reiniciar remonta a zona atual; o progresso dentro do mapa não é salvo ao sair.
- Sem áudio. Visual geométrico simples, sem modelos 3D externos.
- Não há elevadores entre zonas: a ligação é por portas.
