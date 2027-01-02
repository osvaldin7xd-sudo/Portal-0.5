# Arquitetura, otimização, testes e limitações

## Estrutura

| Caminho | Responsabilidade |
|---|---|
| `scripts/game_config.gd`, `save_manager.gd` | parâmetros centrais; opções e progresso em `user://` |
| `scripts/player_controller.gd` | movimentação, travessia, superfícies, vida, interação |
| `scripts/portal*.gd` | posicionamento válido, travessia, feixes e visão através das fendas |
| `scripts/physics_prop.gd`, `physics_object.gd` | objetos soltos; cubo e prisma |
| `scripts/asset_library.gd` | materiais compartilhados e modelos com LOD |
| `tools/`, `assets/` | geradores e arquivos de texturas e modelos |
| `scripts/puzzle_manager.gd` | circuitos lógicos (E/OU, invertido) |
| `scripts/elements/` | botões, portas, plataformas, lasers, pontes, géis, sentinelas etc. |
| `scripts/chamber_manager.gd`, `zone.gd`, `room.gd` | salas: montagem, objetivos, retorno, reinício |
| `rooms/` | layout do mapa principal e dos desafios |
| `debug/` | console, comandos e painel de depuração |
| `ui/`, `scenes/` | controles, menus e cenas |
| `tests/` | testes de ponta a ponta (fora do APK) |

## Desempenho e desenho

- Geometria fixa agrupada em uma malha por material e um corpo de colisão por zona.
  Nas capturas de teste (qualidade Média), 40 a 79 chamadas de desenho e 4 a 14 mil triângulos.
- **Culling**, só do desenho: o motor descarta o que está fora da câmera; paredes, pisos e portas são
  oclusores; uma zona vizinha só é desenhada com a porta entre elas aberta. Física e colisão continuam.
- **LOD:** cada modelo troca para uma versão simples a partir de 14 m (22 m em portas e luminárias);
  objetos soltos somem além de 34 m. O importador do Godot também gera LODs de malha.
- Luminárias sem sombras. Na Baixa, luz por vértice, sem mapa de relevo e sem luzes pontuais.
- A visão pela fenda só é renderizada quando a fenda está à vista, em resolução reduzida (desligada na Baixa).

## Física

Motor **Jolt**. Jogador com atrito, aceleração no chão e aceleração limitada no ar (como no Source),
sem atrito no instante do pulo. A visão gira junto com as fendas e a inclinação é desfeita aos poucos.
Objetos têm massa, dormem parados, atravessam as fendas e reagem a correntes, géis, placas e barreiras.
É uma aproximação do comportamento do Source, sem código dele.

## Testes (122 verificações)

Um jogador automático conclui o mapa principal e os quatro desafios. Também são cobertos: posicionamento
válido e inválido, travessia nos dois sentidos e de cubos, momento, saída bloqueada, queda, pausa,
comandos do console, objetos (pegar, empurrar,
arremessar, atravessar), movimento, teto, luzes, ocultação de zonas, multitoque e botões em 16:9, 20:9 e 4:3.

## Limitações conhecidas

- **Não testado em aparelho físico.** FPS, toque, aquecimento e ciclo de vida precisam de teste real.
- A travessia acontece quando o corpo toca a fenda; não dá para ficar metade de cada lado.
- Não há fenda dentro de fenda (sem recursão) na imagem.
- A fenda não se ajusta sozinha ao centro de um feixe: mire onde a ponte ou o laser bate.
- Fendas não abrem em superfícies móveis.
- Duas fendas no chão permitem queda contínua; use o joystick para sair.
- Reiniciar remonta a zona atual; o progresso dentro do mapa não é salvo ao sair.
- Sem áudio. Modelos e texturas são procedurais: mais detalhados que antes, mas não fotorrealistas.
- Sem sombras projetadas: os objetos não escurecem o chão.
- Mesas não passam pelas fendas (são mais largas que elas).
- O descarte por oclusão não foi conferido em aparelho Android.
- Não há elevadores entre zonas: a ligação é por portas.
