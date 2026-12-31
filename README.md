# Laboratório de Fendas (Portal Test Lab Mobile)

Jogo 3D em primeira pessoa para Android, feito em **Godot 4.5.1**, sobre puzzles de "fendas" (portais).
É uma obra **original**: não usa nome, modelos, sons, mapas ou outros materiais de Portal 2.

## Estado atual: Etapa 1 de 7

Pronto: primeira pessoa, pulo, joystick virtual, câmera por arraste, multitoque, menu, pausa, reinício,
opções salvas (sensibilidade, eixo invertido, tamanho dos controles, qualidade, FPS) e uma sala de treinamento.

**Ainda não existe:** fendas/portais, cubos, botões, lasers, pontes, túneis, géis, obstáculos robóticos,
mapa principal, desafios extras, seleção de salas e console de desenvolvedor.
Veja [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## Baixar o APK (pelo celular)

1. Abra a aba **Actions** do repositório e entre na última execução com ✅ verde.
2. Em **Artifacts**, baixe `laboratorio-de-fendas-apk` (é preciso estar logado no GitHub).
3. Extraia o `.zip` e toque no `.apk`.
4. Permita "instalar apps desconhecidos" para o app que abriu o arquivo.

É um APK de depuração, para testes. Requer Android 7 ou superior com OpenGL ES 3.0.

## Como jogar

| Ação | Toque | Teclado (computador) |
|---|---|---|
| Andar | joystick à esquerda | WASD / setas |
| Olhar | arrastar no lado direito | mouse (clique para capturar) |
| Pular | botão PULAR | Espaço |
| Pausar | botão no canto superior direito ou Voltar do Android | Esc |

Objetivo: mire nos 3 painéis vermelhos, suba a rampa, salte o vão e pise na área verde.

## Abrir e executar

1. Instale o Godot **4.5.1** (versão padrão, não .NET).
2. No gerenciador de projetos, escolha **Importar** e selecione `project.godot`.
3. Pressione **F5**.

## Testar

```bash
tests/run_tests.sh /caminho/do/godot
```

## Compilar o APK

**Automático:** cada envio para `main` roda `.github/workflows/android.yml` (testes, exportação, verificação).
Também dá para iniciar em **Actions > Testes e APK Android > Run workflow**.

**No computador:**

1. Instale o JDK 17 e o Android SDK (via Android Studio ou `sdkmanager`):
   `sdkmanager "platform-tools" "build-tools;35.0.0" "platforms;android-35"`
2. No Godot: **Editor > Gerenciar modelos de exportação** e instale os da 4.5.1.
3. Em **Configurações do Editor > Export > Android**, informe o caminho do SDK e do JDK.
4. Gere:

```bash
mkdir -p build
godot --headless --path . --export-debug "Android" build/laboratorio-de-fendas-debug.apk
```

5. Instale com depuração USB ativada: `adb install -r build/laboratorio-de-fendas-debug.apk`

A configuração de exportação está em `export_presets.cfg` (arm64 e armv7, sem permissões extras).

## Console de desenvolvedor

Previsto para a Etapa 6. Ainda não há comandos.

## Problemas comuns

- **"App não instalado" ao atualizar:** a chave de depuração mudou (o cache do GitHub expira).
  Desinstale a versão antiga e instale a nova.
- **Lento ou esquentando:** em Opções, use qualidade Baixa e ative "Mostrar FPS".
- **Workflow falhou:** abra a execução e veja o primeiro passo marcado em vermelho.
- **Erro ao exportar no computador:** confira os caminhos do SDK/JDK e os modelos da mesma versão do Godot.
