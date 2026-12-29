# Gravidade Suspeita

Jogo multiplayer 3D de 4 a 10 pessoas feito em Godot 4.7. A usina trancou, há um sabotador entre os funcionários, e cada um tem uma arma de gravidade.

## Baixar e jogar (Windows)
**[Baixar o instalador](https://github.com/weslleyjonas3785/gravidade-suspeita/raw/main/Instalar-Gravidade-Suspeita.exe)**

Depois de instalado, o jogo se atualiza sozinho ao abrir.

## Abrir o projeto no Godot
1. Baixe o projeto (Code > Download ZIP) e extraia.
2. No Godot 4.7, clique em Importar e escolha o `project.godot`.
3. Aperte play: o jogo começa na tela de criar sala.

## Como jogar com amigos
Quem cria a sala é o servidor. Em **ENTRAR NA SALA / LAN**, as salas da mesma rede aparecem sozinhas: é só clicar. Se não aparecer, cole o código da sala ou o IP do Radmin do dono.

**Em casas diferentes:** todos clicam em **LIGAR VPN** dentro do jogo e entram na mesma rede do Radmin VPN (grátis). O botão também libera o jogo no Firewall do Windows (UDP 24870 a 24872, só para a VPN e a rede de casa).

Todos precisam estar na mesma versão do jogo.

## Pastas
- `scripts/`: regras e telas do jogo
- `scenes/`, `moveis/`, `meshes/`, `materials/`, `sons/`: cenas, modelos e sons
- `dados/`: mapa e posições das tasks
- `tools/`: programas que geram o mapa, os móveis e os personagens
- `Instalar-Gravidade-Suspeita.exe`: instalador do jogo
- `atualizacao/`: pacote da atualização automática
- `servidor/`: servidor de salas opcional (Cloudflare), desligado

## Créditos
- Som de pum: gravação de uso livre (CC0) do BigSoundBank, pelo pacote FartPack.
