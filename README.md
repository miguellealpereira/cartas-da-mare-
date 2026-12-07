# Cartas da Maré

Jogo 3D de navegação e entregas feito no Godot.

[Baixar APK para Android](../../releases/latest)

Requer Android 7 ou superior e um aparelho ARM64. Abra o APK em **Arquivos → Downloads** para instalar. O jogo roda offline.

## Projeto Godot

O código, as cenas e os recursos estão em [Cartas-da-Mare-Godot](./Cartas-da-Mare-Godot). Abra `project.godot` no Godot 4.7.2 e pressione **F5** para jogar pelo editor.

Consulte [Releases](../../releases) para ver as atualizações e os links de download.

Os modelos externos e suas licenças constam nos [créditos dos modelos 3D](./Cartas-da-Mare-Godot/art/models/CREDITOS.md).

## Teste de recuperação do save

No Linux, a partir da raiz do repositório, execute com um diretório de dados isolado.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path Cartas-da-Mare-Godot \
  --script "$(pwd)/tests/save_recovery.gd"
```
