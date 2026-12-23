# Gravidade Suspeita

Jogo multiplayer 3D de 4 a 10 pessoas feito em Godot 4.7. A usina trancou, há um sabotador entre os funcionários, e cada um tem uma arma de gravidade.

## Como abrir
1. Baixe o projeto (Code > Download ZIP) e extraia.
2. No Godot 4.7, clique em Importar e escolha o `project.godot`.
3. Aperte play: o jogo começa na tela de criar sala.

## Como jogar com amigos
Quem cria a sala é o servidor. Copie o código da sala de espera e mande para os amigos, que entram em "Entrar na sala".

**Em casas diferentes:** cada um abre o arquivo `JOGAR PELA VPN.bat` no seu PC. Ele ajuda a instalar o Radmin VPN (grátis), a entrar na mesma rede e abre o jogo. Quem cria a sala escolhe a opção 1; os amigos, a opção 2.

Todos precisam estar na mesma versão do jogo.

## Pastas
- `scripts/`: regras e telas do jogo
- `scenes/`, `moveis/`, `meshes/`, `materials/`, `sons/`: cenas, modelos e sons
- `dados/`: mapa e posições das tasks
- `tools/`: programas que geram o mapa, os móveis e os personagens
- `servidor/`: servidor de salas opcional (Cloudflare), desligado
