# Arquitetura, limitações e testes

## Resumo

- Godot 4.5.1, GDScript tipado, renderizador **Compatibility** (OpenGL ES 3).
- Geometria modular criada por código (caixas com colisão simples), sem recursos externos.
- Sistemas separados e ligados por sinais; a sala é quem conecta controles, jogador e interface.

## Estrutura

| Caminho | Responsabilidade |
|---|---|
| `scripts/game_config.gd` | parâmetros centrais (gravidade, velocidades etc.) |
| `scripts/save_manager.gd` | opções validadas e salvas em `user://` |
| `scripts/player_controller.gd` | movimentação e câmera (preserva momento no ar) |
| `scripts/chamber_manager.gd` | sala de treino, objetivos, reinício, queda e pausa |
| `scripts/lab_builder.gd` | peças modulares do cenário |
| `ui/` | controles de toque, HUD, menus e opções |
| `scenes/` | menu, jogador e sala (`MainTestLab`) |
| `tests/` | testes automáticos (fora do APK) |

## Próximas etapas

2. Fendas A/B e travessia · 3. Cubos, botões e portas · 4. Demais puzzles ·
5. Mapa principal e quatro desafios · 6. Console de desenvolvedor · 7. Otimização e testes finais.

## Cobertura dos testes na Etapa 1

Cobertos: chão, parede, rampa, salto, queda, mira, toque simultâneo, pausa/retomada (simulada),
reinício, opções e posição dos controles em 16:9, 20:9 e 4:3.

## Limitações conhecidas

- Não testado em aparelho físico: toque, desempenho (meta de 30 FPS) e ciclo de vida precisam de teste real.
- Os controles não consideram recortes (notch) da tela; há apenas uma margem fixa.
- A sala de treino é provisória, não é a Zona 1 definitiva.
- Sem áudio.
- APK apenas de depuração; publicação em loja exigiria chave própria e build de lançamento.
