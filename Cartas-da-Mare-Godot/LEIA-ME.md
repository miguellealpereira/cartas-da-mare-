# Cartas da Maré

Jogo 3D feito em Godot 4.7.2, com renderização GL Compatibility.

Abra `project.godot` no editor e pressione **F6** com `main.tscn` aberta ou **F5** para rodar o projeto. O preset Android exporta para ARM64 em modo paisagem.

## Controles

- No celular, arraste o joystick para pilotar. Arraste o mar para olhar ao redor.
- No computador, use WASD ou as setas. Arraste o mar com o botão direito para mover a câmera.
- Use o ícone da câmera ou a tecla **C** para alternar a distância da câmera durante a viagem.
- Abra a carta náutica pelo ícone de mapa ou pela tecla **M**. Toque em um porto para marcar o rumo. Os avistamentos lendários ficam marcados onde ocorreram.
- Ao atracar, escolha com quem conversar. A câmera mostra o morador no cenário do cais. Nessa cena, você pode entregar cartas, pedir serviços ou aceitar missões.
- Siga a seta no topo e toque em **Entregar carta**, **Atracar** ou **Ouvir boia** quando estiver ao alcance.
- No **Diário**, escolha qual missão, porto ou área de avistamento deseja marcar.

A instalação Godot usa seu próprio save local. O progresso do aplicativo HTML anterior fica na instalação anterior.

O mar fica mais agitado conforme o barco se afasta das ilhas. As tempestades surgem durante a navegação, e é possível descansar em um cais até amanhecer. No Android, o jogo mira 30 quadros por segundo e ajusta a resolução 3D conforme a duração dos quadros.
