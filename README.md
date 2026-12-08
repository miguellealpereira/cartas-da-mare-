# Cartas da Maré

![Ilustração de Cartas da Maré com um barco de entregas entre ilhas ao pôr do sol](docs/capa-cartas-da-mare.webp)

**Uma aventura 3D de navegação, entregas e lendas do mar.**

Você é um carteiro que cruza o Arquipélago do Vidro em um pequeno barco. Uma carta esquecida no casaco de Dona Iara leva a uma encomenda para o estaleiro. Aos poucos, as entregas ligam histórias de moradores, rotas esquecidas e estranhos avistamentos no mar.

[**Baixar para Android**](../../releases/latest) · [**Participar do teste aberto**](../../issues/1)

![Captura do jogo com o barco e o Farol do Vidro ao entardecer](docs/screenshots/entardecer.webp)

*O Farol do Vidro ao entardecer, em uma captura do jogo.*

## A bordo

- **Navegue no seu ritmo.** Pilote com o joystick na tela e alterne entre a câmera próxima e a panorâmica. O mar muda com o vento, a hora e a chegada das tempestades.
- **Atracar faz parte da viagem.** Converse com os moradores, entregue cartas, descubra tarefas secundárias e melhore o barco no estaleiro.
- **Marque o que encontrar.** Conforme a história avança, a carta náutica revela novas rotas e o diário reúne missões, lendas e avistamentos como o da baleia brilhante.

## Pelo arquipélago

![Barco de entregas navegando perto de um cais no Arquipélago do Vidro](docs/screenshots/navegacao.webp)

| Farol do Vidro | Conversa no cais |
| --- | --- |
| ![Farol em uma ilha rochosa com um cais de madeira](docs/screenshots/farol.webp) | ![Rui, o barqueiro, puxando uma corda em seu retrato low-poly durante a conversa](docs/screenshots/conversa.webp) |

![Carta náutica envelhecida com ilhas, rotas e uma rosa dos ventos](docs/screenshots/carta-nautica.webp)

## Jogar no Android

O jogo roda offline e requer **Android 7 ou superior** em um aparelho **ARM64**. A página da versão mais recente tem o link do APK. Depois de baixar, abra o arquivo em **Arquivos → Downloads**. Se já tiver o jogo instalado, instale por cima para manter seu progresso.

Para relatar um bug ou contar como foi a viagem, diga qual versão jogou e em qual aparelho. [Enviar feedback](../../issues/1)

## Abrir o projeto no Godot

Abra [project.godot](Cartas-da-Mare-Godot/project.godot) no **Godot 4.7.2** e pressione **F5**. As cenas e os recursos ficam na pasta [Cartas-da-Mare-Godot](Cartas-da-Mare-Godot). [Créditos e geração dos modelos 3D](Cartas-da-Mare-Godot/art/models/CREDITOS.md)

<details>
<summary>Teste de recuperação do save no Linux</summary>

A partir da raiz do repositório, execute com um diretório de dados isolado.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path Cartas-da-Mare-Godot \
  --script "$(pwd)/tests/save_recovery.gd"
```

</details>
