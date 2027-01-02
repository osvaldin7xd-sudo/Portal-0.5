# Laboratório de Fendas (Portal Test Lab Mobile)

Jogo 3D de puzzles em primeira pessoa para Android, feito em **Godot 4.5.1**, com duas "fendas" conectadas.
É uma obra **original**: não usa nome, modelos, sons, mapas ou outros materiais de Portal 2.

## Conteúdo (versão 0.3.0)

- Laboratório principal com 6 zonas conectadas: Introdução, Física, Energia, Transporte, Superfícies e Desafio final.
- 4 desafios curtos: Travessia, Peso, Energia e Combinado.
- Fendas A/B com visão do outro lado, momento preservado, cubos e prisma, botões, portas, lasers, espelho,
  pontes de luz, correntes de transporte, placas de impulso, três géis, barreiras, plataformas móveis e sentinelas.
- Modelos 3D e texturas próprias (cor, relevo e rugosidade), com dois níveis de detalhe (LOD), teto e luminárias.
- Mesas, cadeiras, monitores, teclados, canecas, caixas, tambores e arquivos soltos, com física no estilo Source.
- Console de desenvolvedor, opções gráficas e progresso salvo.

Limitações e testes: [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## Baixar o APK (pelo celular)

1. Abra a aba **Actions** e entre na execução mais recente com ✅ verde.
2. Em **Artifacts**, baixe `laboratorio-de-fendas-apk` (precisa estar logado no GitHub).
3. Extraia o `.zip` e toque no `.apk`. Permita instalar apps dessa fonte.

Requer Android 7 ou superior com OpenGL ES 3.0. É um APK de testes, assinado com chave gerada no CI.

## Controles

| Ação | Toque | Teclado/mouse |
|---|---|---|
| Andar / olhar | joystick / arrastar à direita | WASD / mouse |
| Pular | PULAR | Espaço |
| Fenda A / B | botões A e B (dá para arrastar e mirar) | clique esquerdo / direito, ou Q / R |
| Pegar, soltar, usar | USAR | E |
| Arremessar o que está na mão | A ou B | clique, ou Q / R |
| Fechar fendas | X | F |
| Pausar | II ou Voltar do Android | Esc |
| Console | `>_` (modo desenvolvedor) | `'` ou F1 |

## Como jogar

- Fendas só abrem em **painéis claros**. O contorno no centro da tela mostra onde vão aparecer.
- A velocidade é mantida na travessia: quem cai numa fenda no chão sai rápido pela outra.
- Numa corrente azul, **solte o joystick** para ser levado; empurre para sair.
- O **prisma** desvia o laser para onde você está olhando quando o solta.
- Andar contra um objeto solto o empurra. Até 35 kg dá para carregar (mesas e arquivos não).
- O movimento tem atrito e aceleração; no ar o controle é limitado, então **pegue impulso antes de pular**.
- Caiu ou travou? Pausa > **Reiniciar sala** reinicia a zona atual.

## Desempenho

Em **Opções**: qualidade Baixa (sem a visão através da fenda, sem relevo nem luzes das luminárias), Média (padrão)
ou Alta (resolução cheia e antisserrilhado),
e limite de 30 ou 60 FPS. Se esquentar ou engasgar, use Baixa e 30.

## Console de desenvolvedor

Ligue em **Opções > Modo desenvolvedor**. Comandos: `help`, `noclip`, `clip`, `god`, `give_portal_device`,
`spawn_cube [prisma]`, `spawn_turret`, `reset_room`, `reset_player`, `tp x y z`, `set_gravity valor` (1–60),
`set_timescale valor` (0.1–3), `show_fps`, `portal_debug`, `status`, `clear`.

## Refazer modelos e texturas

Saem de scripts Python (precisam de `numpy` e `Pillow`), não do Blender:

```
python3 tools/generate_textures.py
python3 tools/generate_models.py
```

Os `.glb` em `assets/models` abrem no Blender, caso queira editá-los à mão (nós `LOD0` e `LOD1`).

## Abrir, testar e compilar

1. Instale o Godot **4.5.1** (padrão, não .NET), importe `project.godot` e pressione **F5**.
2. Testes: `tests/run_tests.sh /caminho/do/godot`
3. Compilação automática: cada envio para `main` roda `.github/workflows/android.yml`
   (testes, exportação, verificação). Também em **Actions > Run workflow**.

Compilar no computador:

1. JDK 17 e Android SDK: `sdkmanager "platform-tools" "build-tools;35.0.0" "platforms;android-35"`
2. No Godot: **Editor > Gerenciar modelos de exportação** (4.5.1) e, em **Configurações do Editor > Export > Android**, os caminhos do SDK e do JDK.
3. Defina uma chave de assinatura no preset (ou as variáveis `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD`).
4. `mkdir -p build && godot --headless --path . --export-release "Android" build/laboratorio-de-fendas.apk`
5. `adb install -r build/laboratorio-de-fendas.apk`

## Problemas comuns

- **"App não instalado" ao atualizar:** a chave mudou. Desinstale a versão antiga.
- **Lento:** qualidade Baixa, 30 FPS.
- **Workflow falhou:** abra a execução e veja o primeiro passo vermelho.
