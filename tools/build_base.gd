extends SceneTree
## Gera a base inteira (salas altas, sem portas): moveis/*.scn, scenes/arquitetura.scn, scenes/map.tscn, scenes/sala.tscn e dados/mapa.json.
## Depois rode tools/gerar_pontos.gd, que escolhe os lugares das tarefas.
## Só é necessário para refazer do zero (SOBRESCREVE essas cenas):
##   godot --headless --path . -s tools/build_base.gd

const PX := 11.0                  # pixels da planta por metro (menor = salas maiores)
const ORIGIN := Vector2(782, 490)
const WALL_T := 0.9
const LOW_H := 3.0                # parte da parede visível no mapa visto de cima
const ROOM_H := 7.2
const COR_W := 5.6
const COR_H := 5.4
const OPEN_H := 4.1               # altura das passagens

# nome: [título, x0, y0, x1, y1, chanfro, piso, parede, rodapé, faixa, luz do teto, energia, [luzes de cor: x, y, z, cor, energia, alcance]]
var ROOMS := {
	"SalaDeControle": ["SALA DE CONTROLE", 185, 75, 490, 262, 50, "4d4a6b", "6f6c92", "3a3856", "3aa0ff", "a8b4ff", 1.0,
		[[0, 3.2, -2.5, "2f8cff", 5.0, 13], [-10, 3, 1, "9a3cff", 4.0, 11], [10, 3, 1, "5a4cff", 3.0, 11]]],
	"Armazem": ["ARMAZÉM", 635, 45, 920, 262, 45, "6e6470", "857c88", "4a4350", "ffb02e", "ffd9a6", 1.9,
		[[-8, 3, 4, "ff9a4a", 2.2, 11], [9, 3, -5, "8a6cff", 2.0, 11]]],
	"SalaMedica": ["SALA MÉDICA", 1130, 75, 1380, 280, 45, "8088a2", "b4bace", "6b7590", "35c8ff", "e6eeff", 1.5,
		[[-8, 3.5, -5, "4fb8ff", 2.2, 10], [8, 3, 4, "7d7bff", 1.8, 10]]],
	"Deposito": ["DEPÓSITO", 75, 365, 435, 575, 40, "6b6070", "7d7382", "463f4c", "ff8a2a", "ffcf98", 1.9,
		[[-11, 3, 0, "ff9440", 2.4, 12], [11, 3, 3, "6f62ff", 2.2, 11]]],
	"SalaCentral": ["SALA CENTRAL", 630, 358, 935, 578, 50, "474c72", "6a6f98", "353a5a", "2fc4ff", "a9bcff", 1.0,
		[[0, 3.6, 0, "22a8ff", 7.0, 16], [-10, 3, -6, "7a4cff", 2.4, 10], [10, 3, 6, "3f7bff", 2.4, 10]]],
	"Laboratorio": ["LABORATÓRIO", 1128, 385, 1470, 578, 45, "6d7396", "9aa0bc", "565d7e", "46e0c0", "d4deff", 1.3,
		[[11, 3, -3, "3dff6a", 4.2, 11], [-9, 3, 3, "5a8cff", 2.4, 11], [2, 3, -5, "b05cff", 2.0, 9]]],
	"SalaDaCaldeira": ["SALA DA CALDEIRA", 72, 690, 370, 908, 50, "5f5560", "766a72", "40383f", "ff7a1c", "ffbe88", 1.5,
		[[-6, 3, 2, "ff6a1a", 4.0, 12], [8, 3, 5, "8a4cff", 2.4, 11]]],
	"Refeitorio": ["REFEITÓRIO", 510, 705, 780, 925, 35, "675f78", "8a8098", "4c4560", "ffa53a", "ffd8a8", 1.8,
		[[9, 2.5, 5, "4a6cff", 3.0, 9], [-8, 3, -5, "ff9a50", 2.2, 10]]],
	"Oficina": ["OFICINA", 890, 700, 1110, 912, 45, "6e5f62", "85797c", "4a4044", "ff5a2a", "ffc890", 1.8,
		[[0, 3, -6, "ff9c48", 2.8, 9], [6, 3, 6, "7a5cff", 1.8, 9]]],
	"SalaDeSeguranca": ["SALA DE SEGURANÇA", 1165, 670, 1480, 905, 50, "3f4668", "5f6688", "2f3450", "ff3b3b", "9fb2ff", 0.9,
		[[-6, 3.4, -6, "3a86ff", 5.0, 13], [11, 4, -2, "ff2a2a", 2.4, 8], [4, 3, 6, "4a5cff", 2.4, 12]]],
}
var CUSTOM := {"Deposito": [[115, 365], [262, 365], [290, 398], [395, 398], [435, 438], [435, 535], [395, 575], [115, 575], [75, 535], [75, 405]]}
var CORRIDORS := {
	"Controle_Armazem_Central": [[[490, 179], [635, 179]], [[560, 179], [560, 288], [655, 383]]],
	"Armazem_Medica_Central": [[[920, 179], [1130, 179]], [[1020, 179], [1020, 273], [910, 383]]],
	"Armazem_Central": [[[782, 262], [782, 358]]],
	"Controle_Deposito": [[[340, 262], [340, 398]]],
	"Medica_Laboratorio": [[[1256, 280], [1256, 385]]],
	"Deposito_Central_Caldeira": [[[435, 470], [630, 470]], [[535, 470], [535, 525], [345, 715]]],
	"Central_Laboratorio": [[[935, 470], [1128, 470]]],
	"Central_Refeitorio": [[[712, 578], [712, 705]]],
	"Central_Oficina": [[[852, 578], [852, 662], [912.5, 722.5]]],
	"Deposito_Caldeira": [[[210, 575], [210, 690]]],
	"Caldeira_Refeitorio": [[[370, 800], [510, 800]]],
	"Refeitorio_Oficina": [[[780, 800], [890, 800]]],
	"Oficina_Seguranca": [[[1110, 800], [1165, 800]]],
	"Laboratorio_Seguranca": [[[1320, 578], [1320, 670]]],
}
# Móveis em metros a partir do centro da sala: [móvel, x, z, rotação, altura]. Rotação 0 = frente para o sul.
var ITEMS := {
	"SalaDeControle": [
		["mesa_pequena", -7.4, 1.4, 20], ["caixa_papelao", 7.6, 1.8, 15], ["caixa_papelao_p", 7.6, 1.8, 30, 0.76], ["cadeira", 8.6, -2.6, 60], ["cone", -6.4, 5.4, 0],
		["globo_controle", 0, -2.2, 0], ["projetor", 0, -2.2, 0], ["mesa_controle", 0, 2.3, 180], ["mesa_controle", -3.4, 1.3, 150], ["mesa_controle", 3.4, 1.3, 210],
		["cadeira", 0, 3.9, 180], ["cadeira", -4.3, 2.7, 150], ["cadeira", 4.3, 2.7, 210],
		["telao_ui", -5.6, -7.95, 0, 2.3], ["telao_mapa", 0, -8.05, 0, 2.5], ["telao_ui", 5.6, -7.95, 0, 2.3],
		["bancada_consoles", -5.6, -7.0, 0], ["bancada_consoles", 0, -7.4, 0], ["bancada_consoles", 5.6, -7.0, 0],
		["servidor_roxo", -13.0, -2.2, 90], ["servidor_roxo", -13.0, -0.6, 90], ["servidor_roxo", -13.0, 1.0, 90], ["servidor_roxo", -13.0, 2.6, 90],
		["corrimao", -8.2, 4.6, 0], ["corrimao", 8.2, 4.6, 0], ["corrimao", -9.8, 6.0, 90], ["corrimao", 9.8, 6.0, 90],
		["bancada_consoles", 10.7, -5.9, -45], ["bancada_consoles", -10.7, -5.9, 45], ["planta", 5.2, 7.6, 0], ["planta", -5.2, 7.6, 0]],
	"Armazem": [
		["caixa_papelao", -2.4, 3.4, 10], ["caixa_papelao", 2.6, 4.6, -20], ["caixa_papelao_p", 2.6, 4.6, 12, 0.76], ["caixa_media", -5.6, 3.0, 5], ["cone", 3.0, -5.6, 0], ["cone", -1.8, -5.8, 0], ["cadeira", 6.2, 3.6, 130], ["mesa_pequena", 7.4, 2.2, 0],
		["porta_palete_caixas", -6.9, -8.7, 0], ["porta_palete_misto", -2.3, -8.7, 0], ["porta_palete_caixas", 2.3, -8.7, 0], ["porta_palete_misto", 6.9, -8.7, 0],
		["porta_palete_misto", -11.9, -3.4, 90], ["porta_palete_caixas", 11.9, -3.4, -90],
		["porta_palete_caixas", -4.6, -2.2, 0], ["porta_palete_misto", 4.8, -2.2, 0],
		["empilhadeira", 0.4, -4.4, 20], ["palete_caixas", -7.2, 7.4, 8], ["palete_caixas", 7.6, 7.6, -5], ["palete_barris", 9.9, 6.9, 0], ["palete_barris", -9.7, 6.8, 0],
		["caixa_grande", 5.2, 8.0, 0], ["barril_azul", -5.2, 8.6, 0], ["barril_vermelho", -4.0, 8.3, 0],
		["faixa_perigo", -4.6, -0.6, 0], ["faixa_perigo", 4.8, -0.6, 0], ["extintor", -6.6, 9.75, 180, 1.0]],
	"SalaMedica": [
		["mesa_pequena", -3.6, 1.6, 0], ["cadeira", -3.6, 2.9, 180], ["mesa_pequena", 4.2, 1.6, 0], ["cadeira", 4.2, 2.9, 180], ["caixa_papelao_p", 7.4, 3.8, 20], ["extintor_solto", -7.8, 3.2, 0],
		["cruz", -5.6, -9.2, 0, 2.3], ["monitor_medico", -2.4, -9.2, 0, 2.2], ["leito", -4.2, -6.4, 0], ["leito", 0.4, -6.4, 0], ["leito", 5.0, -6.4, 0], ["monitor_medico", 2.6, -9.2, 0, 2.2],
		["raio_x", 5.6, -9.2, 0, 2.0], ["soro", -2.5, -8.2, 0], ["soro", 2.1, -8.2, 0], ["soro", 6.8, -8.2, 0],
		["cortina", -1.9, -5.6, 90], ["cortina", 2.7, -5.6, 90], ["cortina", 7.3, -5.6, 90],
		["balcao_branco", 10.6, 2.8, -90], ["mesa_computador", 10.6, -2.6, -90], ["cadeira", 9.2, -2.6, -90],
		["balcao_branco", 5.2, 8.6, 180], ["balcao_branco", -4.9, 8.6, 180], ["armario_azul", -8.8, 6.7, 135], ["balcao_branco", -8.7, -6.7, 45], ["banco_azul", -7.4, -5.2, 0], ["banco_azul", 5.0, 7.0, 0], ["planta", 8.4, 7.2, 0]],
	"Deposito": [
		["caixa_papelao", 0.0, 1.4, 12], ["caixa_papelao", 1.2, 1.2, -8], ["caixa_papelao_p", 0.6, 1.3, 30, 0.76], ["caixa_media", -4.2, 2.4, 20], ["cone", 6.8, 1.4, 0], ["cadeira", 10.6, -3.4, -40], ["mesa_pequena", 9.0, -1.8, 30],
		["porta_palete_barris", -10.6, -8.4, 0], ["porta_palete_caixas", -6.1, -8.4, 0], ["porta_palete_misto", -1.6, -8.4, 0], ["porta_palete_barris", -15.2, -1.2, 90],
		["porta_palete_caixas", 1.6, 8.4, 180], ["porta_palete_misto", 6.4, 8.4, 180],
		["transpalete", 4.6, 3.6, 35], ["caixa_grande", 10.6, 6.2, 0], ["caixa_grande", 13.0, 4.9, 12], ["caixa_media", 10.4, 6.2, 8, 2.0],
		["palete_caixas", -9.0, 1.2, 0], ["palete_barris", -9.0, 4.2, 0], ["palete_caixas", 3.4, -3.6, 15], ["bancada_ferramentas", 13.4, -5.0, -45],
		["barril_vermelho", -5.6, -5.7, 0], ["barril_azul", -13.6, 5.6, 0], ["barril_azul", -14.4, 4.5, 0], ["barril_vermelho", -12.6, 6.6, 0], ["caixa_media", -7.8, 8.2, 10], ["extintor", -9.0, 9.4, 180, 1.0]],
	"SalaCentral": [
		["cadeira", -7.0, 7.2, 160], ["cadeira", 7.0, 7.2, 200], ["caixa_tecnica", -10.4, -2.0, 15], ["mesa_pequena", 10.6, 2.0, 90], ["caixa_papelao", -10.6, 2.4, 10], ["caixa_papelao_p", 4.2, 7.0, 25], ["cone", -4.0, 7.0, 0],
		["mesa_reuniao", 0, 0, 0], ["cadeira_eletrica", 0, 0, 0], ["globo_alto", 0, 0, 0], ["projetor_grande", 0, 0, 0], ["cadeira_reuniao", 0.000, 5.000, 180.0], ["cadeira_reuniao", 2.939, 4.045, 216.0], ["cadeira_reuniao", 4.755, 1.545, 252.0], ["cadeira_reuniao", 4.755, -1.545, 288.0], ["cadeira_reuniao", 2.939, -4.045, 324.0], ["cadeira_reuniao", 0.000, -5.000, 360.0], ["cadeira_reuniao", -2.939, -4.045, 396.0], ["cadeira_reuniao", -4.755, -1.545, 432.0], ["cadeira_reuniao", -4.755, 1.545, 468.0], ["cadeira_reuniao", -2.939, 4.045, 504.0],  ["coluna", -8.4, -5.0, 0], ["coluna", 8.4, -5.0, 0], ["coluna", -8.4, 5.0, 0], ["coluna", 8.4, 5.0, 0],
		["bancada_consoles", -5.6, -9.0, 0], ["bancada_consoles", 5.6, -9.0, 0], ["telao_ui", -5.6, -9.9, 0, 2.3], ["telao_mapa", 5.6, -9.9, 0, 2.3],
		["servidor", -13.1, -4.3, 90], ["servidor", 13.1, -4.3, -90], ["servidor", -13.1, 4.5, 90], ["servidor", 13.1, 4.5, -90], ["telao_ui", 0, 9.9, 180, 2.3],
		["mesa_computador", -10.9, 7.0, 135], ["mesa_computador", 10.9, 7.0, -135], ["planta", -2.4, 9.3, 0], ["planta", 2.4, 9.3, 0]],
	"Laboratorio": [
		["mesa_pequena", -0.8, 4.4, 0], ["cadeira", -0.8, 5.6, 180], ["caixa_tecnica", 10.4, 4.6, 20], ["caixa_papelao_p", -11.0, -1.8, 10], ["cadeira", -4.4, 6.2, 0],
		["tanque_verde", 12.4, -5.0, -45], ["bancada_quimica", 5.0, -7.6, 0], ["telao_ui", 4.4, -8.65, 0, 2.5], ["telao_mapa", 9.0, -8.65, 0, 2.5],
		["estante_lab", -8.6, -8.1, 0], ["estante_lab", -11.4, -7.0, 45], ["bancada_quimica", -7.2, 0.6, 0], ["bancada_quimica", -7.2, 2.2, 180], ["bancada_quimica", 5.4, 1.2, 0], ["bancada_quimica", 5.4, 2.8, 180],
		["banco_azul", -8.4, 4.0, 0], ["banco_vermelho", -6.4, 4.0, 0], ["banco_azul", 4.4, 4.6, 0], ["banco_vermelho", 6.4, 4.6, 0], ["banco_azul", -7.6, -1.4, 0],
		["balcao_branco", 14.6, 0.6, -90], ["mesa_computador", 14.4, 4.0, -90], ["mesa_computador", -4.4, 8.0, 180], ["balcao_branco", -8.6, 8.0, 180], ["bancada_quimica", 8.6, 8.0, 180],
		["tanque_azul", -12.9, 4.6, 90], ["monitor_medico", 15.4, 0.8, -90, 2.2], ["planta", -11.8, 7.2, 0]],
	"SalaDaCaldeira": [
		["caixa_papelao", 4.0, 3.6, 10], ["cone", 1.0, -3.4, 0], ["cone", 1.0, -0.8, 0], ["caixa_vermelha", 0.0, 5.6, 20], ["cadeira", 3.6, 7.2, 180], ["extintor_solto", 7.4, 2.8, 0],
		["caldeira", -6.4, -2.6, 0], ["canos_teto", -6.4, -2.6, 0], ["canos_parede", 4.6, -9.3, 0], ["canos_parede", -13.0, 3.0, 90],
		["guarda_corpo", -8.6, 2.6, 0], ["guarda_corpo", -4.6, 2.6, 0], ["guarda_corpo", -2.4, 0.4, 90],
		["bomba", 3.4, -7.4, 0], ["bomba", 6.0, -7.4, 0], ["painel_controle", 13.0, 4.5, -90], ["painel_controle", 3.6, 9.2, 180], ["bomba", -9.8, 6.4, 90],
		["barril_vermelho", 10.4, 6.9, 0], ["barril_vermelho", 9.5, 7.9, 0], ["caixa_media", -5.6, 8.6, 0], ["caixa_media", -4.2, 8.7, 12], ["bancada_ferramentas", 0.2, 9.1, 180], ["canos_parede", 6.9, 9.4, 180]],
	"Refeitorio": [
		["cadeira", 5.2, 1.8, -90], ["mesa_pequena", 6.6, 1.8, 90], ["cadeira", 8.0, 1.8, 90], ["caixa_papelao", 7.4, -4.8, 15], ["caixa_papelao_p", 7.4, -4.8, 40, 0.76],
		["mesa_piquenique", -5.6, -3.4, 0], ["mesa_piquenique", 0.2, -3.4, 0], ["mesa_piquenique", -5.6, 2.4, 0], ["mesa_piquenique", 0.2, 2.4, 0], ["mesa_piquenique", -5.6, 6.6, 0], ["mesa_piquenique", 0.2, 6.6, 0],
		["balcao_comida", -6.2, -9.0, 0], ["balcao_comida", -0.8, -9.0, 0], ["placa_hamburguer", -3.4, -9.85, 0, 2.3], ["cardapio", -7.6, -9.85, 0, 2.4], ["cardapio", 0.6, -9.85, 0, 2.4],
		["maquina_azul", 11.6, 3.6, -90], ["maquina_azul", 11.6, 5.5, -90], ["geladeira", -11.7, -5.6, 90], ["maquina_azul", 11.6, -5.7, -90],
		["planta", -9.8, -7.9, 0], ["planta", 10.0, 7.9, 0], ["planta", -11.4, 3.2, 0], ["caixa_media", -11.2, 6.6, 0], ["caixa_media", -11.1, 6.6, 9, 1.2], ["caixa_media", -11.1, 8.0, -6], ["telao_ui", 5.6, 9.9, 180, 2.4]],
	"Oficina": [
		["caixa_papelao", 4.8, 1.6, 10], ["caixa_media", 4.6, 4.8, -10], ["cone", -4.4, 0.6, 0], ["cadeira", -3.4, 4.0, 70], ["caixa_vermelha", 3.6, -2.2, 60], ["mesa_pequena", -4.0, -3.6, 10],
		["bancada_painel", -1.2, -8.8, 0], ["bancada_painel", 3.5, -8.8, 0], ["banco_azul", -1.4, -7.1, 0], ["banco_azul", 3.3, -7.1, 0],
		["robo", 7.4, -5.9, -40], ["armario_vermelho", 9.3, 4.0, -90], ["armario_vermelho", 7.3, 6.8, -135], ["caixa_vermelha", 1.1, -7.0, 15],
		["bancada_ferramentas", -8.8, 4.3, 90], ["bancada_ferramentas", 0, 2.4, 0], ["motor", 0, 4.6, 0], ["furadeira", -7.2, 7.0, 135], ["extintor", 9.95, -4.2, -90, 1.0],
		["porta_palete_misto", -2.4, 8.5, 180], ["porta_palete_caixas", 2.2, 8.5, 180], ["barril_azul", 5.2, 8.6, 0], ["caixa_media", -5.5, 8.0, 5]],
	"SalaDeSeguranca": [
		["caixa_tecnica", 4.6, -1.8, 20], ["mesa_pequena", -6.4, 2.8, 0], ["cadeira", -6.4, 4.2, 180], ["caixa_papelao", 7.8, 4.0, 10], ["caixa_papelao_p", 7.8, 4.0, 35, 0.76], ["cone", -3.4, 0.0, 0],
		["telao_cameras", -7.6, -10.6, 0, 2.0], ["mesa_seguranca", -7.6, -8.4, 0], ["cadeira", -9.0, -6.6, 180], ["cadeira", -6.2, -6.6, 160],
		["telao_cameras", 7.4, -10.6, 0, 2.0], ["mesa_seguranca", 7.4, -8.4, 0], ["cadeira", 7.4, -6.6, 190],
		["alarme", 14.2, -4.0, -90, 3.4], ["servidor", 13.7, -5.2, -90], ["servidor", 13.7, -3.6, -90], ["servidor", 13.7, -2.0, -90],
		["armario_cinza", 13.6, 1.2, -90], ["armario_cinza", 13.6, 3.2, -90], ["armario_cinza", 13.6, 5.2, -90],
		["mesa_controle", 0, 3.2, 0], ["cadeira", 0, 1.6, 0], ["telao_cameras", 0, 10.6, 180, 2.0], ["bancada_consoles", 0, 9.8, 180],
		["caixa_tecnica", -8.6, 8.6, 0], ["caixa_tecnica", -7.0, 8.9, 10], ["caixa_tecnica", 8.4, 8.8, 0], ["servidor", -13.7, 5.2, 90], ["servidor", -13.7, -4.6, 90], ["faixa_perigo", 9.8, -0.4, 90]],
}

# Objetos que a arma de gravidade levanta: nome -> peso em kg.
const SOLTOS := {"cadeira": 12, "banco_azul": 7, "banco_vermelho": 7, "barril_azul": 40, "barril_vermelho": 40, "caixa_media": 35, "caixa_grande": 90, "caixa_tecnica": 30, "caixa_vermelha": 14,
	"planta": 15, "soro": 6, "mesa_piquenique": 60, "mesa_computador": 55, "mesa_pequena": 20, "caixa_papelao": 8, "caixa_papelao_p": 4, "cone": 3, "leito": 50, "motor": 80, "extintor_solto": 8, "cofre": 220}

const STEEL := Color(0.52, 0.54, 0.62, 0.5)
const DARKM := Color(0.2, 0.21, 0.27, 0.6)
const DARK := Color("2f3038")
const WHITE := Color("cdd2de")
const LIGHTG := Color("9298ac")
const WOOD := Color("b8762f")
const WOOD_D := Color("7d4b1f")
const CARD := Color("bd8447")
const CARD_D := Color("94612f")
const BLUE := Color("2a58c4")
const BLUE_R := Color("2f5fb0")
const ORANGE := Color("e8641c")
const PIPE := Color(0.93, 0.42, 0.08, 0.75)
const YELLOW := Color("f2b01e")
const RED := Color("c4272a")
const CYAN := Color("35bfff")
const GREEN := Color("4dff7c")
const MAG := Color("d655ff")

var X := Transform3D.IDENTITY
var S := {}          # superfícies em construção: nome do material -> SurfaceTool
var mats := {}
var props := {}
var openings := []   # {room, p, dir (para dentro da sala), title}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed = 11
	_materials()
	_props()
	_build()
	_sala()
	print("OK: base gerada")
	quit()

# ================= malhas =================
func p2(a) -> Vector2: return (Vector2(a[0], a[1]) - ORIGIN) / PX
func st(m: String) -> SurfaceTool:
	if not S.has(m):
		S[m] = SurfaceTool.new(); S[m].begin(Mesh.PRIMITIVE_TRIANGLES)
	return S[m]
func begin() -> void: S = {}; X = Transform3D.IDENTITY
func finish() -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in S:
		S[k].index(); S[k].commit(m); m.surface_set_material(m.get_surface_count() - 1, mats[k])
	return m
func vert(m: String, p: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO, uv2 := Vector2.ZERO) -> void:
	var s := st(m)
	s.set_color(c); s.set_normal((X.basis * n).normalized()); s.set_uv(uv); s.set_uv2(uv2); s.add_vertex(X * p)
func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, m := "prop") -> void:
	var f := (b - a).cross(c - a)
	if f.length_squared() < 1e-12: return
	if f.dot(n) > 0: var t := b; b = c; c = t
	for v in [a, b, c]: vert(m, v, n, col)
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, m := "prop", inside := Vector3.INF) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10: n = (c - a).cross(d - a)
	n = n.normalized()
	if inside != Vector3.INF and n.dot((a + b + c + d) / 4.0 - inside) < 0: n = -n
	tri(a, b, c, n, col, m); tri(a, c, d, n, col, m)
func lite(c: Color, k: float) -> Color: var r := c.lightened(k); r.a = c.a; return r
func dim(c: Color, k: float) -> Color: var r := c.darkened(k); r.a = c.a; return r
func box(x: float, y: float, z: float, sx: float, sy: float, sz: float, col: Color, m := "prop", bev := 0.04) -> void:
	bev = min(bev, sx * 0.3, sy * 0.4, sz * 0.3)
	var hx := sx / 2; var hz := sz / 2; var c := Vector3(x, y + sy / 2, z); var r := []
	for lv in [[y, 0.0], [y + sy - bev, 0.0], [y + sy, bev]]:
		var i: float = lv[1]
		r.append([Vector3(x - hx + i, lv[0], z - hz + i), Vector3(x + hx - i, lv[0], z - hz + i), Vector3(x + hx - i, lv[0], z + hz - i), Vector3(x - hx + i, lv[0], z + hz - i)])
	for k in 2:
		if k == 1 and bev <= 0.0: continue
		for i in 4:
			var j := (i + 1) % 4
			quad(r[k][i], r[k][j], r[k + 1][j], r[k + 1][i], col if k == 0 else lite(col, 0.22), m, c)
	quad(r[2][0], r[2][1], r[2][2], r[2][3], lite(col, 0.05), m, c)
	quad(r[0][0], r[0][1], r[0][2], r[0][3], col, m, c)
func cyl(x: float, y: float, z: float, r1: float, r2: float, h: float, col: Color, m := "prop", n := 16, caps := true) -> void:
	var o := Vector3(x, y, z); var up := Vector3.UP; var s := (r1 - r2) / h
	for i in n:
		var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var u0 := float(i) / n; var u1 := float(i + 1) / n
		var vs := [[o + d0 * r1, d0, Vector2(u0, 0)], [o + d1 * r1, d1, Vector2(u1, 0)], [o + d1 * r2 + up * h, d1, Vector2(u1, 1)], [o + d0 * r2 + up * h, d0, Vector2(u0, 1)]]
		for q in [0, 1, 2, 0, 2, 3]: vert(m, vs[q][0], vs[q][1] + up * s, col, vs[q][2])
		if caps:
			tri(o + up * h, o + d0 * r2 + up * h, o + d1 * r2 + up * h, up, lite(col, 0.08), m); tri(o, o + d0 * r1, o + d1 * r1, -up, col, m)
func ball(x: float, y: float, z: float, r: float, sy: float, col: Color, m := "prop", lat0 := -1.0, n := 16) -> void:
	var o := Vector3(x, y, z); var k := maxi(4, n / 2)
	for i in k:
		var t0 := PI / 2 * lerpf(lat0, 1.0, float(i) / k); var t1 := PI / 2 * lerpf(lat0, 1.0, float(i + 1) / k)
		for j in n:
			var u0 := TAU * j / n; var u1 := TAU * (j + 1) / n; var vs := []
			for q in [[t0, u0], [t0, u1], [t1, u1], [t1, u0]]:
				var d := Vector3(cos(q[0]) * cos(q[1]), sin(q[0]), cos(q[0]) * sin(q[1]))
				vs.append([o + Vector3(d.x * r, d.y * r * sy, d.z * r), Vector3(d.x, d.y / sy, d.z), Vector2(q[1] / TAU, q[0] / PI + 0.5)])
			for q in [0, 1, 2, 0, 2, 3]: vert(m, vs[q][0], vs[q][1], col, vs[q][2])
## Aplica um deslocamento/rotação (graus) só durante f.
func at(p: Vector3, rot: Vector3, f: Callable) -> void:
	var k := X; X = X * Transform3D(Basis.from_euler(rot * PI / 180.0), p); f.call(); X = k
func pipe(pts: Array, r: float, col: Color, n := 14) -> void:
	var keep := X
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var y := (b - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
		X = keep * Transform3D(Basis(x, y, x.cross(y)), a)
		var l := a.distance_to(b)
		cyl(0, 0, 0, r, r, l, col, "prop", n, false)
		if r > 0.09:
			for q in [r * 1.0, l - r * 1.0 - 0.1]: cyl(0, maxf(q, 0.0), 0, r * 1.25, r * 1.25, 0.1, dim(col, 0.2), "prop", n)
		X = keep
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i > 0 and i < pts.size() - 1: ball(p.x, p.y, p.z, r * 1.08, 1.0, col, "prop", -1.0, 12)
## Tela com moldura; frente para +Z. tipo: 1 painel, 2 mapa, 3 câmera, 4 batimentos, 5 texto
func scr(x: float, y: float, z: float, w: float, h: float, kind: int, col := Color("3a9dff"), tilt := 0.0) -> void:
	at(Vector3(x, y, z), Vector3(tilt, 0, 0), func():
		box(0, 0, 0, w, h, 0.1, DARK, "prop", 0.02)
		var a := w / 2 - 0.05; var u2 := Vector2(rng.randf(), rng.randf()); var c := Color(col.r, col.g, col.b, kind / 10.0)
		var vs := [[Vector3(-a, 0.05, 0.062), Vector2(0, 0)], [Vector3(-a, h - 0.05, 0.062), Vector2(0, 1)], [Vector3(a, h - 0.05, 0.062), Vector2(1, 1)], [Vector3(a, 0.05, 0.062), Vector2(1, 0)]]
		for q in [0, 1, 2, 0, 2, 3]: vert("tela", vs[q][0], Vector3.BACK, c, vs[q][1], u2))
func glow(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color) -> void: box(x, y, z, sx, sy, sz, c, "glow", 0.0)
func for_lado() -> void:
	for s in [-1, 1]: box(s * 0.33, 0.1, 0, 0.06, 0.62, 0.34, STEEL)
func for_petalas() -> void:
	for i in 8: var a := i * TAU / 8; ball(cos(a) * 0.36, 1.32 + sin(a) * 0.34, 0.0, 0.14, 1.0, Color("ff7ac0") if i % 2 else Color("ffd84a"))
func buttons(x: float, y: float, z: float, n: int, step := 0.13) -> void:
	for i in n: glow(x + i * step, y, z, 0.07, 0.03, 0.06, [GREEN, YELLOW, CYAN, Color("ff5040"), WHITE][rng.randi() % 5])

# ================= materiais =================
func _shader(name: String, params := {}, file := "") -> Material:
	var m := ShaderMaterial.new(); m.shader = load("res://materials/%s.gdshader" % name)
	for k in params: m.set_shader_parameter(k, params[k])
	return _save_res(m, "res://materials/%s.tres" % (file if file else name))
func _save_res(r: Resource, path: String) -> Resource:
	ResourceSaver.save(r, path); r.take_over_path(path); return r
func _materials() -> void:
	mats.prop = _shader("prop", {}, "moveis"); mats.glow = _shader("glow", {"energy": 1.35, "fade_near": 2.6}, "brilho")
	mats.tela = _shader("tela"); mats.holo = _shader("holo"); mats.feixe = _shader("feixe"); mats.liquido = _shader("liquido")
	for r in ROOMS:
		var d: Array = ROOMS[r]; var f: String = r.to_snake_case()
		mats["piso_" + r] = _shader("piso", {"base_color": Color(d[6])}, "piso_" + f)
		mats["parede_" + r] = _shader("parede", {"upper_color": Color(d[7]), "lower_color": Color(d[8]), "stripe_color": Color(d[9]), "height": ROOM_H}, "parede_" + f)
	mats.piso_c = _shader("piso", {"base_color": Color("5b5d78")}, "piso_corredor")
	mats.parede_c = _shader("parede", {"upper_color": Color("777a96"), "lower_color": Color("3d4058"), "stripe_color": Color("ffb02e"), "height": COR_H}, "parede_corredor")
	for w in [["topo", "77767f"], ["externa", "3b3a47"], ["teto", "4a4a5e"]]:
		var s := StandardMaterial3D.new(); s.albedo_color = Color(w[1]); s.roughness = 0.75; s.metallic_specular = 0.3
		mats[w[0]] = _save_res(s, "res://materials/%s.tres" % w[0])

# ================= móveis =================
## solido: "" = caixa do tamanho do móvel, "cil:r" = cilindro, "nao" = sem colisão
func prop(name: String, f: Callable, solid := "") -> void:
	begin(); f.call()
	var solto: bool = SOLTOS.has(name)
	var mesh := finish(); var r: PhysicsBody3D = RigidBody3D.new() if solto else StaticBody3D.new(); r.name = name.to_pascal_case()
	var mi := MeshInstance3D.new(); mi.name = "Mesh"; mi.mesh = mesh; r.add_child(mi)
	if solid != "nao":
		var cs := CollisionShape3D.new(); cs.name = "Collision"; var ab := mesh.get_aabb()
		if solid == "malha": cs.shape = mesh.create_trimesh_shape()
		elif solid.begins_with("cil:"):
			var c := CylinderShape3D.new(); c.radius = float(solid.substr(4)); c.height = minf(ab.size.y, 4.0); cs.shape = c; cs.position.y = c.height / 2
		else:
			var b := BoxShape3D.new(); b.size = ab.size; cs.shape = b; cs.position = ab.get_center()
		r.add_child(cs)
		r.collision_layer = 2 if ab.size.y < 1.7 or solto else 1
		if solto:
			r.mass = SOLTOS[name]; r.collision_mask = 3; r.continuous_cd = true; r.angular_damp = 0.6; r.set_script(load("res://scripts/objeto_solto.gd"))
	props[name] = _save(r, "res://moveis/%s.scn" % name)
func _own(c: Node, o: Node) -> void:
	c.owner = o
	if c.scene_file_path == "":
		for k in c.get_children(): _own(k, o)
func _save(n: Node, path: String) -> PackedScene:
	for c in n.get_children(): _own(c, n)
	var ps := PackedScene.new(); ps.pack(n); ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS if path.ends_with("scn") and not path.ends_with("tscn") else 0)
	ps.take_over_path(path); n.free(); return ps

func carton(x: float, y: float, z: float, sx: float, sy: float, sz: float) -> void:
	var c := lite(CARD, rng.randf_range(0, 0.12)) if rng.randf() < 0.6 else dim(CARD, rng.randf_range(0, 0.15))
	box(x, y, z, sx, sy, sz, c, "prop", 0.02)
	box(x, y + sy - 0.005, z, sx * 0.16, 0.012, sz * 0.98, Color("e0b67c"), "prop", 0.0)
	box(x, y + sy * 0.72, z + sz / 2, sx * 0.16, sy * 0.28, 0.012, Color("e0b67c"), "prop", 0.0)
	box(x + sx * 0.24, y + sy * 0.2, z + sz / 2, sx * 0.26, sy * 0.24, 0.012, WHITE, "prop", 0.0)
func barrel(x: float, y: float, z: float, c: Color, s := 1.0) -> void:
	cyl(x, y, z, 0.42 * s, 0.42 * s, 1.25 * s, Color(c.r, c.g, c.b, 0.8), "prop", 18)
	for h in [0.02, 0.4, 0.82, 1.17]: cyl(x, y + h * s, z, 0.455 * s, 0.455 * s, 0.07 * s, dim(c, 0.3), "prop", 18)
	cyl(x, y + 1.25 * s, z, 0.36 * s, 0.36 * s, 0.015, dim(c, 0.4)); cyl(x + 0.18 * s, y + 1.25 * s, z, 0.06, 0.06, 0.05, STEEL, "prop", 8)
	box(x, y + 0.5 * s, z + 0.42 * s, 0.3 * s, 0.26 * s, 0.03, Color("e8d9a0"), "prop", 0.0)
func pallet(y := 0.0, w := 1.9, d := 1.3) -> void:
	for i in 5: box(0, y + 0.13, -d / 2 + d * (i + 0.5) / 5, w, 0.05, d / 6.5, WOOD, "prop", 0.01)
	for i in 3: box(-w / 2 + 0.1 + i * (w / 2 - 0.1), y, 0, 0.14, 0.13, d, WOOD_D, "prop", 0.0)
func crate(x: float, y: float, z: float, s: float, h: float) -> void:
	box(x, y, z, s * 0.94, h * 0.97, s * 0.94, WOOD, "prop", 0.0)
	for a in [-1, 1]:
		for b in [-1, 1]: box(x + a * s * 0.45, y, z + b * s * 0.45, s * 0.12, h, s * 0.12, dim(WOOD, 0.18))
		for yy in [0.0, h * 0.88]:
			box(x + a * s * 0.45, y + yy, z, s * 0.12, h * 0.12, s * 0.8, dim(WOOD, 0.12)); box(x, y + yy, z + a * s * 0.45, s * 0.8, h * 0.12, s * 0.12, dim(WOOD, 0.12))
		at(Vector3(x, y + h * 0.5, z + a * s * 0.475), Vector3(0, 0, 45 if h > s * 0.9 else 32), func(): box(0, -0.06, 0, s * 1.05, 0.13, 0.05, dim(WOOD, 0.2), "prop", 0.0))
func rack(kind: String) -> void:
	var w := 4.4; var d := 1.4; var h := 5.0
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(sx * w / 2, 0, sz * d / 2, 0.14, h, 0.12, BLUE_R); box(sx * w / 2, 0, sz * d / 2, 0.26, 0.05, 0.24, STEEL)
			for i in 9: box(sx * w / 2, 0.4 + i * 0.5, sz * d / 2 + 0.062, 0.05, 0.12, 0.012, DARK, "prop", 0.0)
		for i in 4: at(Vector3(sx * w / 2, 0.3 + i * 1.15, 0), Vector3(40 if i % 2 else -40, 0, 0), func(): box(0, 0.5, 0, 0.05, 0.06, d * 1.25, BLUE_R, "prop", 0.0))
	for lv in 3:
		var y: float = [0.16, 1.85, 3.5][lv]
		for sz in [-1, 1]: box(0, y - 0.14, sz * d / 2, w - 0.1, 0.16, 0.1, ORANGE)
		box(0, y, 0, w - 0.15, 0.04, d - 0.05, STEEL, "prop", 0.0)
		for k in 2:
			var cx := -1.08 + k * 2.16; var keep := X; X = X * Transform3D(Basis(), Vector3(cx, y + 0.04, 0)); pallet(0, 1.9, 1.25)
			var what := kind
			if kind == "misto": what = "caixas" if (lv + k) % 2 else "barris"
			if what == "barris":
				var c: Color = [BLUE, BLUE, RED, Color("3b7f94")][rng.randi() % 4]
				for q in [-0.45, 0.45]: barrel(q, 0.18, 0.1, c, 0.96)
			else:
				var a := rng.randf_range(0.45, 0.65)
				carton(-0.46, 0.18, 0.05, 0.88, a, 1.05); carton(0.46, 0.18, 0.05, 0.86, a, 1.05)
				if rng.randf() < 0.85: carton(-0.4, 0.18 + a, 0.05, 0.8, 0.5, 0.95)
				if rng.randf() < 0.6: carton(0.45, 0.18 + a, 0.05, 0.7, 0.42, 0.9)
			X = keep
func chair() -> void:
	for i in 5: at(Vector3.ZERO, Vector3(0, i * 72, 0), func(): box(0, 0.09, 0.17, 0.07, 0.06, 0.34, DARKM); cyl(0, 0.0, 0.33, 0.05, 0.05, 0.09, DARK, "prop", 8))
	cyl(0, 0.12, 0, 0.05, 0.05, 0.36, STEEL, "prop", 10); box(0, 0.46, 0, 0.62, 0.13, 0.6, Color("363b56"), "prop", 0.05)
	at(Vector3(0, 0.62, -0.28), Vector3(-8, 0, 0), func(): box(0, 0, 0, 0.58, 0.8, 0.13, Color("363b56"), "prop", 0.05); box(0, 0.12, 0.07, 0.44, 0.5, 0.03, Color("4a5178"), "prop", 0.01))
	for s in [-1, 1]: box(s * 0.34, 0.58, 0, 0.06, 0.2, 0.06, DARKM); box(s * 0.34, 0.77, 0.03, 0.09, 0.05, 0.36, DARK)
func stool(c: Color) -> void:
	for i in 5: at(Vector3.ZERO, Vector3(0, i * 72, 0), func(): box(0, 0.08, 0.15, 0.06, 0.05, 0.3, STEEL); cyl(0, 0, 0.29, 0.045, 0.045, 0.08, DARK, "prop", 8))
	cyl(0, 0.1, 0, 0.045, 0.045, 0.5, STEEL, "prop", 10); cyl(0, 0.58, 0, 0.29, 0.3, 0.05, STEEL, "prop", 20); cyl(0, 0.62, 0, 0.31, 0.29, 0.1, c, "prop", 20)
func drawers(x: float, z: float, w: float, h: float, d: float, n: int, c: Color, c2: Color) -> void:
	box(x, 0.08, z, w, h - 0.08, d, c); box(x, 0, z, w - 0.08, 0.08, d - 0.1, DARK, "prop", 0.0)
	for i in n:
		var hh := (h - 0.16) / n
		box(x, 0.12 + i * hh, z + d / 2, w - 0.08, hh - 0.04, 0.03, c2, "prop", 0.01); box(x, 0.12 + (i + 0.62) * hh, z + d / 2 + 0.03, w * 0.4, 0.03, 0.03, STEEL, "prop", 0.0)
func console_desk(w: float, n: int) -> void:
	box(0, 0, -0.05, w, 0.75, 0.8, Color("70748f")); box(0, 0, 0.1, w - 0.1, 0.1, 0.8, DARK, "prop", 0.0)
	box(0, 0.75, 0, w + 0.06, 0.08, 1.0, WHITE); glow(0, 0.7, 0.5, w - 0.2, 0.03, 0.02, CYAN)
	for i in n:
		var x := -w / 2 + w * (i + 0.5) / n; var ww := w / n
		at(Vector3(x, 0.83, 0.18), Vector3(-62, 0, 0), func(): scr(0, 0, 0, ww * 0.8, 0.5, 1 if i % 2 else 5))
		scr(x, 0.95, -0.3, ww * 0.84, 0.62, [1, 5, 2][(i + n) % 3], Color("3a9dff"), -8)
		buttons(x - ww * 0.25, 0.83, 0.42, 4)
	for i in n: drawers(-w / 2 + w * (i + 0.5) / n, 0.0, w / n - 0.3, 0.7, 0.74, 2, LIGHTG, Color("838aa6"))
func server(c: Color) -> void:
	box(0, 0, 0, 1.5, 2.7, 1.0, Color("2c2f42")); box(0, 0.06, 0.5, 1.36, 2.55, 0.02, Color("191b28"), "prop", 0.0)
	for i in 10:
		box(0, 0.16 + i * 0.245, 0.51, 1.26, 0.19, 0.03, Color("3b3f58"), "prop", 0.01); glow(-0.42, 0.23 + i * 0.245, 0.53, 0.3, 0.05, 0.02, c)
		for k in 3: glow(0.2 + k * 0.13, 0.23 + i * 0.245, 0.53, 0.05, 0.05, 0.02, [GREEN, YELLOW, c][rng.randi() % 3])
	for s in [-1, 1]: glow(s * 0.71, 0.1, 0.5, 0.03, 2.5, 0.03, c)
func flask(x: float, y: float, z: float, c: Color, k := 0) -> void:
	if k == 0:
		cyl(x, y, z, 0.13, 0.05, 0.2, c, "liquido", 14); cyl(x, y + 0.2, z, 0.045, 0.045, 0.13, Color("b9d4ea"), "prop", 10); cyl(x, y + 0.33, z, 0.06, 0.06, 0.02, WHITE, "prop", 10)
	else:
		cyl(x, y, z, 0.07, 0.07, 0.24, c, "liquido", 12); cyl(x, y + 0.24, z, 0.075, 0.075, 0.06, WHITE, "prop", 12)
func counter(w: float) -> void:
	var n := int(round(w / 0.85))
	for i in n: drawers(-w / 2 + w * (i + 0.5) / n, 0, w / n - 0.02, 0.9, 0.8, 3 if i % 2 else 1, WHITE, Color("b4bbcd"))
	box(0, 0.9, 0.02, w + 0.08, 0.07, 0.9, Color("e4e8f0"), "prop", 0.02)
func wall_screens(cols: int, rows: int, w: float, h: float, kinds: Array) -> void:
	box(0, -0.12, -0.05, cols * w + 0.3, rows * h + 0.24, 0.12, DARKM)
	for i in cols:
		for j in rows: scr(-cols * w / 2 + w * (i + 0.5), j * h + 0.03, 0.08, w - 0.08, h - 0.06, kinds[(i + j * 2) % kinds.size()])
	glow(0, -0.16, 0.05, cols * w, 0.03, 0.04, CYAN)

func _props() -> void:
	_props_jogo()
	prop("globo_controle", func():
		cyl(0, 0, 0, 2.0, 1.9, 0.25, DARKM, "prop", 32); cyl(0, 0.25, 0, 1.75, 1.75, 0.03, CYAN, "glow", 32); cyl(0, 0.26, 0, 1.6, 1.2, 0.5, Color("454a6c"), "prop", 32); cyl(0, 0.76, 0, 1.0, 1.0, 0.04, Color("8fe4ff"), "glow", 32)
		ball(0, 3.25, 0, 1.9, 1.0, WHITE, "holo", -1.0, 40)
		cyl(0, 0.8, 0, 0.85, 0.3, 1.0, Color(0.2, 0.6, 1.0, 0.45), "feixe", 24, false); cyl(0, 5.1, 0, 0.3, 0.9, 1.2, Color(0.2, 0.6, 1.0, 0.45), "feixe", 24, false), "cil:1.9")
	prop("projetor", func():
		cyl(0, 6.35, 0, 1.3, 1.6, 0.85, DARKM, "prop", 32); cyl(0, 6.3, 0, 1.05, 1.05, 0.06, Color("8fe4ff"), "glow", 32), "nao")
	prop("mesa_controle", func(): console_desk(3.2, 3))
	prop("bancada_consoles", func(): console_desk(4.4, 4))
	prop("cadeira", func(): chair())
	prop("telao_ui", func(): wall_screens(2, 2, 2.0, 1.15, [1, 5, 1, 2]), "nao")
	prop("telao_mapa", func(): wall_screens(1, 1, 4.4, 2.4, [2]), "nao")
	prop("telao_cameras", func(): wall_screens(3, 2, 1.9, 1.25, [3]), "nao")
	prop("servidor", func(): server(CYAN))
	prop("servidor_roxo", func(): server(MAG))
	prop("corrimao", func():
		for x in [-1.5, 0, 1.5]: pipe([Vector3(x, 0, 0), Vector3(x, 1.05, 0)], 0.05, ORANGE)
		pipe([Vector3(-1.5, 1.05, 0), Vector3(1.5, 1.05, 0)], 0.06, ORANGE); pipe([Vector3(-1.5, 0.55, 0), Vector3(1.5, 0.55, 0)], 0.04, ORANGE); box(0, 0, 0, 3.2, 0.08, 0.3, DARKM))
	prop("guarda_corpo", func():
		for x in [-2.0, -0.67, 0.67, 2.0]: pipe([Vector3(x, 0, 0), Vector3(x, 1.1, 0)], 0.055, YELLOW)
		pipe([Vector3(-2.0, 1.1, 0), Vector3(2.0, 1.1, 0)], 0.07, YELLOW); pipe([Vector3(-2.0, 0.6, 0), Vector3(2.0, 0.6, 0)], 0.045, YELLOW); box(0, 0, 0, 4.0, 0.14, 0.12, dim(YELLOW, 0.3)))
	prop("planta", func():
		cyl(0, 0, 0, 0.3, 0.4, 0.6, Color("3f4c8a"), "prop", 14); cyl(0, 0.55, 0, 0.35, 0.35, 0.06, Color("3a2a20"), "prop", 14)
		for i in 15:
			var a := i * 137.5; var t := 20.0 + (i % 5) * 13.0; var l := 1.25 - (i % 5) * 0.12; var g := Color("3f9a4a").darkened((i % 4) * 0.12)
			at(Vector3(0, 0.58, 0), Vector3(0, a, 0), func(): at(Vector3.ZERO, Vector3(t, 0, 0), func():
				for s in [-1, 1]:
					tri(Vector3(0, 0, 0), Vector3(-0.15, l * 0.55, 0.05), Vector3(0, l, 0.12), Vector3(0, 0, s), g); tri(Vector3(0, 0, 0), Vector3(0, l, 0.12), Vector3(0.15, l * 0.55, 0.05), Vector3(0, 0, s), lite(g, 0.12)))), "cil:0.45")
	prop("extintor", func():
		cyl(0, 0, 0.12, 0.13, 0.13, 0.6, RED, "prop", 14); ball(0, 0.6, 0.12, 0.13, 0.7, RED, "prop", 0.0, 12); box(0, 0.68, 0.12, 0.08, 0.1, 0.16, DARK); box(0, 0.95, 0, 0.45, 0.35, 0.04, RED, "prop", 0.0); box(0, 1.02, 0.03, 0.2, 0.2, 0.01, WHITE, "prop", 0.0), "nao")
	prop("faixa_perigo", func():
		for i in 12:
			var x := -3.0 + i * 0.5; var c := YELLOW if i % 2 else DARK
			tri(Vector3(x, 0.012, 0.18), Vector3(x + 0.25, 0.012, -0.18), Vector3(x + 0.75, 0.012, -0.18), Vector3.UP, c); tri(Vector3(x, 0.012, 0.18), Vector3(x + 0.75, 0.012, -0.18), Vector3(x + 0.5, 0.012, 0.18), Vector3.UP, c), "nao")
	# --- armazém / depósito
	prop("porta_palete_caixas", func(): rack("caixas"))
	prop("porta_palete_barris", func(): rack("barris"))
	prop("porta_palete_misto", func(): rack("misto"))
	prop("palete_caixas", func():
		pallet(0, 2.0, 1.5)
		for i in 2:
			for j in 2: carton(-0.48 + i * 0.96, 0.18, -0.34 + j * 0.7, 0.92, 0.62, 0.66)
		carton(-0.42, 0.8, 0, 0.9, 0.55, 1.1); carton(0.5, 0.8, 0.1, 0.75, 0.42, 0.8))
	prop("palete_barris", func():
		pallet(0, 2.0, 1.9)
		for i in 2:
			for j in 2: barrel(-0.46 + i * 0.92, 0.18, -0.46 + j * 0.92, BLUE if (i + j) % 2 else Color("3b7f94")))
	prop("barril_azul", func(): barrel(0, 0, 0, BLUE), "cil:0.46")
	prop("barril_vermelho", func(): barrel(0, 0, 0, RED), "cil:0.46")
	prop("caixa_grande", func(): crate(0, 0, 0, 2.2, 2.0))
	prop("caixa_media", func(): crate(0, 0, 0, 1.2, 1.2))
	prop("caixa_tecnica", func():
		box(0, 0, 0, 1.3, 0.9, 1.0, Color("424a6b")); box(0, 0.55, 0, 1.36, 0.08, 1.06, Color("2c3148"))
		for s in [-1, 1]: box(s * 0.45, 0.45, 0.52, 0.14, 0.22, 0.05, STEEL)
		glow(0, 0.3, 0.51, 0.3, 0.06, 0.02, CYAN))
	prop("empilhadeira", func():
		box(0, 0.35, -0.5, 1.3, 0.75, 1.9, YELLOW, "prop", 0.1); box(0, 0.45, -1.5, 1.25, 0.9, 0.35, DARK, "prop", 0.1); box(0, 1.1, -0.95, 0.75, 0.16, 0.7, DARK); box(0, 1.2, -1.28, 0.7, 0.75, 0.14, DARK, "prop", 0.05)
		for sx in [-1, 1]:
			for z in [0.25, -1.2]: at(Vector3(sx * 0.62, 0.38, z), Vector3(0, 0, 90), func(): cyl(0, -0.15, 0, 0.38, 0.38, 0.3, Color("22232c"), "prop", 20); cyl(0, -0.17, 0, 0.18, 0.18, 0.34, YELLOW, "prop", 12))
			box(sx * 0.56, 1.1, 0.28, 0.09, 1.35, 0.09, DARK); box(sx * 0.56, 1.1, -1.35, 0.09, 1.35, 0.09, DARK)
			box(sx * 0.42, 0.1, 0.72, 0.13, 3.3, 0.16, DARKM); box(sx * 0.32, 0.12, 1.5, 0.16, 0.06, 1.5, STEEL)
			glow(sx * 0.5, 2.36, 0.36, 0.16, 0.12, 0.05, Color("fff0c0"))
		box(0, 2.42, -0.53, 1.25, 0.07, 1.85, DARK)
		for y in [0.5, 1.7, 3.3]: box(0, y, 0.72, 0.9, 0.12, 0.12, DARKM)
		box(0, 0.3, 0.84, 1.0, 0.6, 0.07, DARKM); at(Vector3(0, 1.3, -0.1), Vector3(-55, 0, 0), func(): cyl(0, 0, 0, 0.2, 0.2, 0.04, DARK)); box(0, 0.7, 0.1, 0.5, 0.7, 0.3, dim(YELLOW, 0.1)))
	prop("transpalete", func():
		for s in [-1, 1]: box(s * 0.3, 0.1, 0.8, 0.22, 0.09, 1.8, YELLOW); cyl(s * 0.3, 0, 1.5, 0.08, 0.08, 0.1, DARK)
		box(0, 0.1, -0.2, 0.85, 0.75, 0.4, YELLOW, "prop", 0.08); at(Vector3(0, 0.8, -0.3), Vector3(-22, 0, 0), func(): box(0, 0, 0, 0.1, 1.1, 0.08, DARK); box(0, 1.1, 0, 0.55, 0.09, 0.09, DARK))
		for s in [-1, 1]: at(Vector3(s * 0.22, 0.17, -0.42), Vector3(0, 0, 90), func(): cyl(0, -0.06, 0, 0.17, 0.17, 0.12, DARK))
		var k := X; X = X * Transform3D(Basis(), Vector3(0, 0.19, 0.85)); pallet(0, 1.5, 1.5); carton(-0.36, 0.18, 0, 0.7, 0.6, 1.2); carton(0.36, 0.18, 0, 0.68, 0.6, 1.2); carton(0, 0.78, 0, 0.9, 0.5, 0.9); X = k)
	prop("bancada_ferramentas", func():
		for x in [-1.4, 1.4]: drawers(x * 0.72, 0, 0.8, 0.85, 0.9, 3, Color("4f5470"), Color("6a7090"))
		box(0, 0.85, 0, 3.0, 0.12, 1.1, WOOD); box(-0.9, 0.97, -0.1, 0.5, 0.3, 0.4, STEEL); box(0.1, 0.97, 0.1, 0.7, 0.05, 0.1, STEEL); box(0.2, 0.97, -0.25, 0.08, 0.05, 0.5, ORANGE); cyl(0.9, 0.97, 0, 0.16, 0.16, 0.3, RED); box(1.2, 0.97, 0.2, 0.3, 0.2, 0.25, BLUE))
	prop("mesa_pequena", func():
		for sx in [-0.65, 0.65]:
			for z in [-0.35, 0.35]: box(sx, 0, z, 0.08, 0.76, 0.08, DARKM)
		box(0, 0.3, 0, 1.3, 0.05, 0.7, STEEL); box(0, 0.76, 0, 1.6, 0.08, 0.95, WHITE); box(0, 0.74, 0, 1.64, 0.04, 0.99, ORANGE))
	prop("caixa_papelao", func(): carton(0, 0, 0, 0.95, 0.75, 0.8))
	prop("caixa_papelao_p", func(): carton(0, 0, 0, 0.6, 0.5, 0.55))
	prop("cone", func():
		box(0, 0, 0, 0.55, 0.06, 0.55, Color("e8501c")); cyl(0, 0.06, 0, 0.2, 0.04, 0.72, Color("f0601e"), "prop", 18); cyl(0, 0.3, 0, 0.152, 0.115, 0.17, WHITE, "prop", 18))
	prop("extintor_solto", func():
		cyl(0, 0, 0, 0.14, 0.14, 0.6, RED, "prop", 14); ball(0, 0.6, 0, 0.14, 0.7, RED, "prop", 0.0, 12); box(0, 0.68, 0, 0.08, 0.12, 0.18, DARK), "cil:0.15")
	# --- médica
	prop("cruz", func():
		box(0, 0, 0, 2.0, 2.0, 0.08, Color("e6eaf2"), "prop", 0.03); box(0, 0.3, 0.05, 0.46, 1.4, 0.07, Color("ff2a35"), "glow", 0.0); box(0, 0.77, 0.052, 1.4, 0.46, 0.07, Color("ff2a35"), "glow", 0.0), "nao")
	prop("monitor_medico", func(): scr(0, 0, 0.12, 1.7, 1.1, 4, Color("52ffd0")); box(0, 0.4, 0, 0.3, 0.3, 0.2, STEEL), "nao")
	prop("leito", func():
		for sx in [-0.5, 0.5]:
			for z in [-1.0, 1.0]: cyl(sx, 0, z, 0.1, 0.1, 0.16, DARK, "prop", 10); box(sx, 0.14, z, 0.08, 0.4, 0.08, STEEL)
		box(0, 0.45, 0, 1.15, 0.12, 2.4, STEEL); box(0, 0.57, 0, 1.1, 0.2, 2.3, WHITE, "prop", 0.07); box(0, 0.62, 0.45, 1.16, 0.18, 1.45, Color("3aa5dc"), "prop", 0.06); box(0, 0.77, -0.8, 0.8, 0.16, 0.45, Color("f2f5fa"), "prop", 0.06)
		box(0, 0.4, -1.24, 1.2, 0.9, 0.08, Color("6f86b4"), "prop", 0.04); box(0, 0.4, 1.24, 1.2, 0.55, 0.08, Color("6f86b4"), "prop", 0.04)
		for sx in [-0.62, 0.62]: pipe([Vector3(sx, 0.6, -0.7), Vector3(sx, 1.05, -0.7), Vector3(sx, 1.05, 0.5), Vector3(sx, 0.6, 0.5)], 0.03, STEEL, 8))
	prop("soro", func():
		for i in 4: at(Vector3.ZERO, Vector3(0, i * 90 + 45, 0), func(): box(0, 0.05, 0.13, 0.05, 0.04, 0.28, STEEL))
		cyl(0, 0.05, 0, 0.03, 0.03, 2.0, STEEL, "prop", 8); box(0, 2.0, 0, 0.5, 0.03, 0.03, STEEL); box(-0.2, 1.6, 0, 0.2, 0.36, 0.08, Color("9fdcff"), "glow", 0.02); box(0, 1.15, 0.08, 0.25, 0.3, 0.12, WHITE); glow(0, 1.27, 0.145, 0.16, 0.1, 0.01, GREEN), "cil:0.2")
	prop("cortina", func():
		pipe([Vector3(-1.5, 0, 0), Vector3(-1.5, 2.7, 0), Vector3(1.5, 2.7, 0), Vector3(1.5, 0, 0)], 0.035, STEEL, 8)
		for i in 40:
			var x0 := -1.35 + i * 0.0675; var x1 := x0 + 0.0675; var z0 := sin(i * 0.9) * 0.08; var z1 := sin((i + 1) * 0.9) * 0.08; var c := Color("45b8dc").darkened(0.18 * (0.5 - z0 * 6.0))
			for s in [-1.0, 1.0]:
				var n = Vector3(-(z1 - z0), 0, x1 - x0).normalized() * s
				tri(Vector3(x0, 0.25, z0), Vector3(x1, 0.25, z1), Vector3(x1, 2.65, z1), n, c); tri(Vector3(x0, 0.25, z0), Vector3(x1, 2.65, z1), Vector3(x0, 2.65, z0), n, c))
	prop("armario_azul", func():
		drawers(0, 0, 1.3, 1.3, 0.8, 4, BLUE, lite(BLUE, 0.12)); box(0, 1.3, 0, 1.36, 0.05, 0.86, WHITE); box(-0.3, 1.35, 0, 0.4, 0.25, 0.3, WHITE); flask(0.25, 1.35, 0, CYAN, 1); flask(0.45, 1.35, 0.1, GREEN, 1))
	prop("balcao_branco", func():
		counter(3.4); scr(-1.0, 1.0, -0.15, 0.85, 0.6, 5, Color("3a9dff"), -8); box(0.1, 0.97, -0.1, 0.5, 0.35, 0.4, Color("7d86a8")); glow(0.1, 1.1, 0.11, 0.3, 0.12, 0.01, GREEN); flask(0.75, 0.97, 0, CYAN); flask(1.05, 0.97, 0.1, MAG, 1); flask(1.3, 0.97, -0.1, GREEN, 1))
	prop("raio_x", func():
		box(0, 0, 0, 2.2, 1.5, 0.12, STEEL); glow(-0.52, 0.12, 0.065, 0.95, 1.26, 0.02, Color("cfe8ff")); glow(0.52, 0.12, 0.065, 0.95, 1.26, 0.02, Color("ffe7b0"))
		for i in 5: box(-0.52, 0.35 + i * 0.18, 0.08, 0.5 - abs(i - 2) * 0.06, 0.06, 0.01, Color("5a7aa8"), "prop", 0.0)
		box(-0.52, 0.25, 0.08, 0.08, 1.0, 0.01, Color("5a7aa8"), "prop", 0.0), "nao")
	prop("mesa_computador", func():
		for x in [-0.95, 0.95]: drawers(x, 0, 0.6, 0.78, 0.8, 3, WHITE, Color("a9b1c8"))
		box(0, 0.78, 0, 2.6, 0.07, 0.95, Color("dfe3ec")); scr(-0.45, 0.93, -0.2, 0.95, 0.65, 5, Color("3a9dff"), -5); scr(0.55, 0.93, -0.2, 0.95, 0.65, 1, Color("3a9dff"), -5)
		for x in [-0.45, 0.55]: box(x, 0.85, -0.22, 0.3, 0.1, 0.2, DARK)
		box(0, 0.85, 0.2, 0.8, 0.03, 0.25, DARK, "prop", 0.01); box(1.1, 0.85, 0.15, 0.1, 0.13, 0.1, ORANGE))
	prop("banco_azul", func(): stool(BLUE), "cil:0.3")
	prop("banco_vermelho", func(): stool(Color("e0452a")), "cil:0.3")
	# --- central
	prop("holo_central", func():
		cyl(0, 0, 0, 6.2, 6.1, 0.07, Color("8d93b4"), "prop", 56); cyl(0, 0.07, 0, 5.75, 5.75, 0.012, CYAN, "glow", 56); cyl(0, 0.08, 0, 5.55, 5.55, 0.02, Color("33385a"), "prop", 56)
		cyl(0, 0.1, 0, 4.2, 4.1, 0.35, Color("565c80"), "prop", 48); cyl(0, 0.45, 0, 3.9, 3.9, 0.02, CYAN, "glow", 48); cyl(0, 0.46, 0, 3.65, 3.55, 0.3, Color("2d3252"), "prop", 48); cyl(0, 0.76, 0, 2.6, 2.6, 0.02, Color("2f9dff"), "glow", 48); cyl(0, 0.77, 0, 2.35, 2.25, 0.2, Color("454b70"), "prop", 48); cyl(0, 0.97, 0, 1.5, 1.5, 0.03, Color("9cecff"), "glow", 40)
		for i in 12: at(Vector3.ZERO, Vector3(0, i * 30, 0), func(): box(0, 0.76, 3.1, 0.9, 0.12, 0.6, Color("5e658c")); glow(0, 0.88, 3.1, 0.6, 0.02, 0.35, CYAN); glow(0, 0.1, 4.85, 0.7, 0.01, 0.9, Color("1d6fc0")))
		ball(0, 3.7, 0, 1.75, 1.0, WHITE, "holo", -1.0, 40)
		cyl(0, 1.0, 0, 1.3, 0.35, 1.2, Color(0.2, 0.7, 1.0, 0.6), "feixe", 28, false); cyl(0, 1.0, 0, 0.1, 0.1, 5.6, Color(0.5, 0.9, 1.0, 0.8), "feixe", 12, false); cyl(0, 5.3, 0, 0.35, 1.5, 1.1, Color(0.2, 0.7, 1.0, 0.6), "feixe", 28, false), "cil:4.2")
	prop("projetor_grande", func():
		cyl(0, 6.4, 0, 2.0, 2.5, 0.8, DARKM, "prop", 40); cyl(0, 6.36, 0, 1.7, 1.7, 0.05, CYAN, "glow", 40); cyl(0, 6.3, 0, 1.2, 1.2, 0.07, DARK, "prop", 40); cyl(0, 6.27, 0, 0.8, 0.8, 0.04, Color("bff4ff"), "glow", 32), "nao")
	prop("coluna", func():
		box(0, 0, 0, 1.7, 0.5, 1.7, Color("3f4468")); box(0, 0.5, 0, 1.3, 6.7, 1.3, Color("767ca4"), "prop", 0.02); box(0, 3.7, 0, 1.6, 0.35, 1.6, Color("4d5378")); box(0, 6.5, 0, 1.7, 0.7, 1.7, Color("4d5378"))
		for i in 4: at(Vector3.ZERO, Vector3(0, i * 90, 0), func(): glow(0, 4.1, 0.655, 0.2, 2.3, 0.03, CYAN); glow(0, 0.6, 0.655, 0.8, 0.05, 0.03, CYAN); glow(0, 3.85, 0.805, 1.2, 0.06, 0.02, CYAN)); scr(0, 1.5, 0.66, 0.95, 1.3, 5))
	# --- laboratório
	for t in [["tanque_verde", Color("3dff55")], ["tanque_azul", Color("2fb4ff")]]:
		prop(t[0], func():
			for i in 6: at(Vector3.ZERO, Vector3(0, i * 60, 0), func(): box(0, 0, 1.25, 1.42, 1.0, 0.2, WHITE); box(0, 0.12, 1.36, 1.2, 0.75, 0.03, Color("a7aec4"), "prop", 0.01))
			cyl(0, 0, 0, 1.3, 1.3, 1.02, LIGHTG, "prop", 24); cyl(0, 1.0, 0, 1.4, 1.35, 0.25, STEEL, "prop", 28); cyl(0, 1.25, 0, 1.1, 1.1, 3.3, t[1], "liquido", 28)
			for i in 4: at(Vector3.ZERO, Vector3(0, i * 90 + 45, 0), func(): box(0, 1.25, 1.17, 0.12, 3.3, 0.1, DARKM))
			cyl(0, 4.55, 0, 1.35, 1.4, 0.3, STEEL, "prop", 28); cyl(0, 4.85, 0, 1.2, 0.6, 0.45, STEEL, "prop", 28); pipe([Vector3(0, 5.3, 0), Vector3(0, 7.1, 0)], 0.25, STEEL); pipe([Vector3(0.5, 5.0, 0), Vector3(0.5, 5.9, 0), Vector3(1.9, 5.9, 0), Vector3(1.9, 0, 0)], 0.16, Color(t[1].r * 0.5, t[1].g * 0.6, t[1].b * 0.5, 0.7))
			glow(0, 0.98, 1.4, 0.9, 0.06, 0.02, t[1]); scr(0, 1.3, 1.25, 0.9, 0.6, 1, t[1], -20), "cil:1.5")
	prop("bancada_quimica", func():
		counter(4.4); scr(-1.75, 0.97, -0.1, 0.8, 0.6, 1, Color("3a9dff"), -6)
		for i in 5: flask(-0.95 + i * 0.36, 0.97, 0.08 * (i % 2), [CYAN, Color("2f6bff"), CYAN, MAG, Color("ff4fa0")][i], 0)
		box(1.0, 0.97, -0.05, 0.35, 0.06, 0.45, DARK); box(1.0, 1.03, -0.2, 0.1, 0.5, 0.1, WHITE); at(Vector3(1.0, 1.4, -0.05), Vector3(25, 0, 0), func(): cyl(0, -0.25, 0, 0.06, 0.08, 0.45, DARK))
		box(1.65, 0.97, 0, 0.6, 0.1, 0.25, WOOD_D)
		for i in 5: cyl(1.42 + i * 0.115, 1.0, 0, 0.035, 0.035, 0.3, [GREEN, YELLOW, MAG, CYAN, GREEN][i], "liquido", 8))
	prop("estante_lab", func():
		box(0, 0, -0.3, 2.6, 2.9, 0.08, LIGHTG, "prop", 0.0)
		for s in [-1, 1]: box(s * 1.3, 0, 0, 0.1, 2.9, 0.7, LIGHTG)
		for lv in 4:
			box(0, 0.1 + lv * 0.72, 0, 2.55, 0.06, 0.68, Color("c08a3e"))
			for i in 7:
				var c: Color = [CYAN, GREEN, MAG, YELLOW, Color("ff7a3a")][rng.randi() % 5]
				if rng.randf() < 0.55: flask(-1.05 + i * 0.35, 0.16 + lv * 0.72, 0.05, c, rng.randi() % 2)
				else: box(-1.05 + i * 0.35, 0.16 + lv * 0.72, 0, 0.26, rng.randf_range(0.25, 0.45), 0.4, dim(c, 0.35)))
	# --- caldeira
	prop("caldeira", func():
		var c := Color(0.62, 0.62, 0.7, 0.62)
		for x in [-2.0, 2.0]: box(x, 0, 0, 0.7, 1.2, 3.2, Color("4a4654"))
		at(Vector3(-3.0, 2.75, 0), Vector3(0, 0, -90), func():
			cyl(0, 0, 0, 2.1, 2.1, 6.0, c, "prop", 36); cyl(0, -0.35, 0, 1.6, 2.1, 0.35, dim(c, 0.12), "prop", 36); cyl(0, 6.0, 0, 2.1, 1.5, 0.45, dim(c, 0.12), "prop", 36); cyl(0, 6.45, 0, 0.9, 0.9, 0.5, STEEL, "prop", 24)
			for y in [0.1, 2.0, 3.9, 5.75]:
				cyl(0, y, 0, 2.2, 2.2, 0.2, dim(c, 0.3), "prop", 36)
				for i in 18: at(Vector3(0, y + 0.1, 0), Vector3(0, i * 20, 0), func(): box(0, -0.05, 2.2, 0.1, 0.1, 0.08, STEEL, "prop", 0.0)))
		box(0.2, 1.9, 2.0, 1.7, 1.2, 0.5, Color("4d5168")); scr(-0.2, 2.2, 2.26, 0.75, 0.6, 1, Color("ffa040"))
		for i in 3: at(Vector3(0.65, 2.25 + i * 0.27, 2.25), Vector3(90, 0, 0), func(): cyl(0, 0, 0, 0.1, 0.1, 0.05, WHITE, "prop", 14))
		box(-1.9, 1.7, 2.05, 1.0, 0.9, 0.3, DARK); glow(-1.9, 1.85, 2.21, 0.75, 0.55, 0.02, Color("ff7a1a")); cyl(0, 4.8, 0, 0.5, 0.5, 0.5, STEEL); cyl(0, 5.3, 0, 0.35, 0.35, 0.12, RED))
	prop("canos_teto", func():
		pipe([Vector3(-3.4, 2.9, 0), Vector3(-5.0, 2.9, 0), Vector3(-5.0, 5.9, 0), Vector3(-5.0, 5.9, -5.6)], 0.52, PIPE, 20); pipe([Vector3(-5.0, 2.9, 0), Vector3(-5.0, 0, 0)], 0.42, PIPE, 20)
		pipe([Vector3(1.6, 4.6, 0), Vector3(1.6, 6.1, 0), Vector3(6.0, 6.1, 0), Vector3(6.0, 6.1, -6.6)], 0.42, PIPE, 20); pipe([Vector3(3.8, 2.75, 0), Vector3(5.0, 2.75, 0), Vector3(5.0, 0, 0)], 0.36, PIPE, 20); pipe([Vector3(-1.4, 4.7, 0), Vector3(-1.4, 7.1, 0)], 0.3, STEEL)
		cyl(-5.0, 0, 0, 0.75, 0.75, 0.14, DARKM, "prop", 24); cyl(5.0, 0, 0, 0.65, 0.65, 0.14, DARKM, "prop", 24), "nao")
	prop("canos_parede", func():
		pipe([Vector3(-1.9, 0, 0), Vector3(-1.9, 3.4, 0), Vector3(1.7, 3.4, 0), Vector3(1.7, 0, 0)], 0.27, PIPE); pipe([Vector3(-1.0, 0, 0.1), Vector3(-1.0, 2.2, 0.1), Vector3(0.9, 2.2, 0.1), Vector3(0.9, 0, 0.1)], 0.18, STEEL); pipe([Vector3(0, 3.4, 0), Vector3(0, 6.6, 0)], 0.22, PIPE)
		at(Vector3(0, 2.2, 0.28), Vector3(90, 0, 0), func(): cyl(0, 0, 0, 0.05, 0.05, 0.25, DARK); cyl(0, 0.22, 0, 0.34, 0.34, 0.06, RED, "prop", 20)))
	prop("bomba", func():
		box(0, 0, 0, 2.0, 0.22, 1.2, DARKM); at(Vector3(-0.8, 0.75, 0), Vector3(0, 0, -90), func(): cyl(0, 0, 0, 0.45, 0.45, 1.1, Color("4a62a8"), "prop", 20); cyl(0, 1.1, 0, 0.3, 0.3, 0.25, STEEL); cyl(0, 1.3, 0, 0.5, 0.5, 0.3, PIPE, "prop", 20))
		pipe([Vector3(0.65, 0.75, 0), Vector3(0.65, 1.7, 0), Vector3(0.65, 1.7, -1.1)], 0.17, PIPE); cyl(0.65, 1.85, 0, 0.28, 0.28, 0.06, RED))
	prop("painel_controle", func():
		box(0, 0, 0, 2.4, 2.4, 0.7, Color("5a5f7c")); scr(-0.55, 1.35, 0.36, 0.95, 0.75, 1, Color("ffa040")); scr(0.55, 1.35, 0.36, 0.95, 0.75, 5, GREEN)
		for i in 5: box(-0.8 + i * 0.4, 0.75, 0.38, 0.14, 0.3, 0.06, DARK); box(-0.8 + i * 0.4, 0.9, 0.44, 0.06, 0.14, 0.08, RED)
		buttons(-0.8, 0.55, 0.37, 12, 0.14); glow(0, 2.42, 0, 0.3, 0.12, 0.2, Color("ff9a30")))
	# --- refeitório
	prop("mesa_piquenique", func():
		for x in [-1.3, 1.3]:
			box(x, 0, 0, 0.12, 0.08, 2.3, DARKM); box(x, 0.05, 0, 0.12, 0.8, 0.14, DARKM); box(x, 0.4, 0, 0.1, 0.08, 2.1, DARKM); box(x, 0.4, 0.95, 0.1, 0.12, 0.3, DARKM); box(x, 0.4, -0.95, 0.1, 0.12, 0.3, DARKM)
		for i in 3: box(0, 0.84, -0.33 + i * 0.33, 3.6, 0.08, 0.31, Color("c98436").darkened(0.06 * (i % 2)))
		for s in [-1, 1]: box(0, 0.51, s * 0.95, 3.6, 0.08, 0.42, Color("d08a38"))
		cyl(-0.9, 0.92, 0.15, 0.2, 0.22, 0.03, WHITE, "prop", 18); ball(-0.9, 0.95, 0.15, 0.12, 0.6, ORANGE, "prop", 0.0, 10); cyl(0.6, 0.92, -0.2, 0.2, 0.22, 0.03, WHITE, "prop", 18); cyl(1.1, 0.92, 0.1, 0.06, 0.075, 0.18, BLUE); cyl(-0.3, 0.92, -0.25, 0.06, 0.075, 0.18, RED))
	prop("balcao_comida", func():
		box(0, 0, -0.1, 5.0, 0.95, 0.9, Color("4a4a72")); box(0, 0.95, 0, 5.2, 0.1, 1.2, WOOD); glow(0, 0.88, 0.37, 4.8, 0.03, 0.02, Color("ffb04a"))
		for i in 6: box(-2.1 + i * 0.84, 0.12, 0.35, 0.76, 0.7, 0.03, Color("5d5e8c"), "prop", 0.01)
		for i in 3: box(-1.9 + i * 0.75, 1.05, -0.1, 0.62, 0.14, 0.5, STEEL); box(-1.9 + i * 0.75, 1.16, -0.1, 0.5, 0.06, 0.4, [ORANGE, Color("6aa84a"), YELLOW][i])
		box(0.8, 1.05, -0.15, 0.6, 0.7, 0.5, RED); glow(0.8, 1.45, 0.11, 0.35, 0.15, 0.01, Color("ffe0a0")); box(1.7, 1.05, -0.15, 0.7, 0.45, 0.5, STEEL); scr(1.7, 1.12, 0.11, 0.45, 0.3, 5, Color("ffa040")))
	prop("placa_hamburguer", func():
		box(0, 0, 0, 2.4, 1.7, 0.1, Color("e08a1e"), "prop", 0.03); box(0, 0.08, 0.03, 2.24, 1.54, 0.06, Color("f7b53c"), "prop", 0.0)
		at(Vector3(0, 0.35, 0.05), Vector3.ZERO, func():
			box(0, 0, 0, 1.3, 0.2, 0.12, Color("c8752a"), "prop", 0.05); box(0, 0.2, 0, 1.4, 0.16, 0.14, Color("5a2c18"), "prop", 0.04); box(0, 0.36, 0, 1.45, 0.06, 0.13, Color("ffd23a"), "prop", 0.0); box(0, 0.42, 0, 1.5, 0.08, 0.14, Color("58a83a"), "prop", 0.0)
			at(Vector3(0, 0.5, 0), Vector3(90, 0, 0), func():
				for i in 12:
					var a0 := PI * i / 12; var a1 := PI * (i + 1) / 12
					tri(Vector3(0, 0.09, 0), Vector3(cos(a0) * 0.7, 0.09, -sin(a0) * 0.5), Vector3(cos(a1) * 0.7, 0.09, -sin(a1) * 0.5), Vector3.UP, Color("d9853a")))), "nao")
	prop("cardapio", func(): scr(0, 0, 0.05, 1.3, 1.5, 5, Color("ffb35a")), "nao")
	prop("maquina_azul", func():
		box(0, 0, 0, 1.7, 2.9, 1.1, Color("2443b8"), "prop", 0.06); box(-0.2, 0.75, 0.55, 1.15, 1.85, 0.03, Color("101a44"), "prop", 0.0)
		for r in 5:
			glow(-0.2, 0.8 + r * 0.36, 0.57, 1.1, 0.025, 0.02, Color("8fd0ff"))
			for i in 5: box(-0.62 + i * 0.21, 0.83 + r * 0.36, 0.575, 0.14, 0.24, 0.04, [Color("ff5a8a"), CYAN, YELLOW, GREEN, Color("ff8a3a")][rng.randi() % 5], "glow", 0.0)
		glow(0, 2.68, 0.56, 1.5, 0.12, 0.02, CYAN); box(0.62, 1.2, 0.56, 0.26, 0.6, 0.04, DARK); buttons(0.56, 1.55, 0.59, 2, 0.11); box(-0.2, 0.25, 0.56, 1.0, 0.32, 0.03, DARK)
		for s in [-1, 1]: glow(s * 0.82, 0.15, 0.55, 0.04, 2.6, 0.03, Color("4a7dff")))
	prop("geladeira", func():
		box(0, 0, 0, 1.5, 2.8, 1.0, WHITE, "prop", 0.06); box(0, 1.8, 0.51, 1.4, 0.03, 0.02, DARK, "prop", 0.0); box(0.55, 1.0, 0.54, 0.07, 0.6, 0.06, STEEL); box(0.55, 2.0, 0.54, 0.07, 0.4, 0.06, STEEL); glow(-0.4, 2.2, 0.51, 0.3, 0.2, 0.01, CYAN))
	# --- oficina
	prop("bancada_painel", func():
		for x in [-1.75, 0, 1.75]: drawers(x, 0, 0.95, 0.9, 0.9, 3, Color("5b5f84"), Color("777cA6"))
		box(0, 0.9, 0, 4.6, 0.12, 1.15, Color("a9adc0")); box(0, 1.35, -0.5, 4.6, 2.1, 0.08, Color("c07a30"), "prop", 0.02)
		for s in [-1, 1]: box(s * 2.3, 1.02, -0.5, 0.1, 2.5, 0.14, DARKM)
		box(0, 3.45, -0.35, 4.7, 0.1, 0.4, DARKM); glow(0, 3.42, -0.3, 4.0, 0.03, 0.12, Color("fff0c8"))
		for i in 13:
			var x := -2.05 + i * 0.34; var h := rng.randf_range(0.4, 0.75); var c: Color = [RED, YELLOW, BLUE, ORANGE][rng.randi() % 4]; var y := 2.95 if i % 2 else 3.05
			box(x, y - h, -0.43, 0.06, h, 0.05, STEEL, "prop", 0.0); box(x, y - h - 0.22, -0.43, 0.09, 0.25, 0.07, c)
			if i % 3 == 0: box(x, y - 0.08, -0.42, 0.24, 0.12, 0.08, STEEL)
			if i % 3 == 1: cyl(x, y - 0.1, -0.42, 0.09, 0.09, 0.08, STEEL, "prop", 6)
		for i in 5: box(-1.9 + i * 0.4, 1.02, -0.25, 0.34, 0.22, 0.3, [BLUE, RED, YELLOW, BLUE, GREEN.darkened(0.4)][i])
		box(0.6, 1.02, 0, 0.5, 0.3, 0.35, Color("4a62a8")); box(0.6, 1.32, 0, 0.7, 0.08, 0.18, STEEL); box(1.5, 1.02, 0.1, 0.7, 0.05, 0.1, STEEL); cyl(2.0, 1.02, -0.1, 0.1, 0.1, 0.25, ORANGE))
	prop("armario_vermelho", func():
		drawers(0, 0, 1.7, 1.75, 0.95, 6, RED, lite(RED, 0.08)); box(0, 1.75, 0, 1.76, 0.06, 1.0, DARK); drawers(0, -0.1, 0.01, 0.1, 0.01, 1, RED, RED); box(0, 1.8, -0.1, 1.5, 0.5, 0.7, dim(RED, 0.1)); box(0, 1.95, 0.26, 0.5, 0.06, 0.05, STEEL)
		box(-0.92, 1.2, 0, 0.06, 0.06, 0.7, STEEL))
	prop("caixa_vermelha", func():
		box(0, 0, 0, 1.0, 0.55, 0.6, RED); box(0, 0.55, 0, 1.04, 0.12, 0.64, dim(RED, 0.15)); pipe([Vector3(-0.3, 0.65, 0), Vector3(-0.3, 0.85, 0), Vector3(0.3, 0.85, 0), Vector3(0.3, 0.65, 0)], 0.03, DARK, 8); box(0, 0.45, 0.31, 0.2, 0.18, 0.03, STEEL))
	prop("robo", func():
		var c := Color("5a55c0"); drawers(0, 0, 2.2, 0.9, 1.3, 2, Color("4b4f70"), Color("666b92"))
		for s in [-1, 1]: box(s * 0.28, 0.9, 0, 0.3, 0.75, 0.38, dim(c, 0.2), "prop", 0.06); box(s * 0.28, 0.9, 0.08, 0.34, 0.2, 0.55, DARK, "prop", 0.05); ball(s * 0.7, 2.45, 0, 0.24, 1.0, c, "prop", -1.0, 14); box(s * 0.78, 1.65, 0.05, 0.22, 0.7, 0.26, dim(c, 0.15), "prop", 0.05); box(s * 0.78, 1.45, 0.12, 0.28, 0.25, 0.32, DARK, "prop", 0.05)
		box(0, 1.65, 0, 1.0, 1.0, 0.7, c, "prop", 0.14); cyl(0, 2.65, 0, 0.16, 0.16, 0.14, DARK); box(0, 2.78, 0, 0.75, 0.6, 0.62, lite(c, 0.1), "prop", 0.12); glow(-0.17, 3.0, 0.31, 0.17, 0.17, 0.03, Color("ffb84a")); glow(0.17, 3.0, 0.31, 0.17, 0.17, 0.03, Color("ffb84a"))
		at(Vector3(0, 2.05, 0.35), Vector3(90, 0, 0), func(): cyl(0, 0, 0, 0.2, 0.2, 0.04, CYAN, "glow", 20)); cyl(0.2, 3.38, 0, 0.02, 0.02, 0.35, STEEL); ball(0.2, 3.75, 0, 0.06, 1.0, Color("ff5040"), "glow", -1.0, 10))
	prop("motor", func():
		for s in [-1, 1]: box(s * 0.7, 0, 0, 0.12, 0.8, 1.0, YELLOW)
		box(0, 0.5, 0, 1.2, 0.8, 0.8, STEEL, "prop", 0.08)
		for i in 4: cyl(-0.42 + i * 0.28, 1.3, 0, 0.11, 0.11, 0.25, DARK, "prop", 12)
		at(Vector3(0.6, 0.85, 0), Vector3(0, 0, -90), func(): cyl(0, 0, 0, 0.32, 0.32, 0.12, DARKM, "prop", 20)); pipe([Vector3(-0.4, 1.0, 0.4), Vector3(-0.4, 1.0, 0.65), Vector3(0.4, 1.0, 0.65), Vector3(0.4, 1.0, 0.4)], 0.06, ORANGE, 10))
	prop("furadeira", func():
		box(0, 0, 0, 0.9, 0.12, 1.0, DARKM); cyl(0, 0.1, -0.25, 0.1, 0.1, 2.2, STEEL); cyl(0, 1.05, 0.1, 0.35, 0.35, 0.08, STEEL, "prop", 18); box(0, 1.75, 0, 0.45, 0.6, 0.9, Color("3f7f5a"), "prop", 0.08); cyl(0, 1.35, 0.25, 0.03, 0.06, 0.42, STEEL); pipe([Vector3(0.22, 1.9, 0.2), Vector3(0.6, 1.7, 0.4)], 0.025, DARK, 8))
	# --- segurança
	prop("mesa_seguranca", func():
		for i in 4: drawers(-2.4 + i * 1.6, 0, 0.75, 0.85, 0.95, 3, WHITE, Color("aab1c8"))
		box(0, 0.85, 0, 6.0, 0.08, 1.2, Color("d6dae6")); glow(0, 0.82, 0.61, 5.8, 0.03, 0.02, CYAN)
		for i in 4: scr(-2.2 + i * 1.45, 1.05, -0.25, 1.25, 0.8, 3 if i % 2 else 1, Color("3a9dff"), -6); box(-2.2 + i * 1.45, 0.93, -0.28, 0.35, 0.13, 0.25, DARK); box(-2.2 + i * 1.45, 0.93, 0.25, 0.8, 0.03, 0.26, DARK, "prop", 0.01)
		buttons(-1.6, 0.93, 0.45, 5))
	prop("armario_cinza", func():
		for s in [-1, 0, 1]:
			box(s * 0.62, 0, 0, 0.6, 2.6, 0.8, Color("59607f")); box(s * 0.62, 0.1, 0.4, 0.52, 2.4, 0.03, Color("6d7598"), "prop", 0.01); box(s * 0.62 + 0.18, 1.2, 0.43, 0.05, 0.22, 0.04, STEEL)
			for i in 3: box(s * 0.62, 2.0 + i * 0.12, 0.42, 0.3, 0.03, 0.02, DARK, "prop", 0.0))
	prop("alarme", func(): box(0, 0, 0, 0.9, 0.4, 0.16, DARK); glow(0, 0.08, 0.09, 0.7, 0.24, 0.05, Color("ff2222")), "nao")

## Anel (tampo da mesa de reunião).
func ring(r0: float, r1: float, y: float, h: float, c: Color, m := "prop", n := 60) -> void:
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n
		var da := Vector3(sin(a), 0, cos(a)); var db := Vector3(sin(b), 0, cos(b)); var u := Vector3.UP * h; var o := Vector3.UP * y
		tri(o + da * r0 + u, o + da * r1 + u, o + db * r1 + u, Vector3.UP, lite(c, 0.08), m); tri(o + da * r0 + u, o + db * r1 + u, o + db * r0 + u, Vector3.UP, lite(c, 0.08), m)
		for q in [[r1, 1.0], [r0, -1.0]]:
			var pa: Vector3 = o + da * q[0]; var pb: Vector3 = o + db * q[0]; var nn: Vector3 = (da + db).normalized() * q[1]
			tri(pa, pb, pb + u, nn, c, m); tri(pa, pb + u, pa + u, nn, c, m)

func _props_jogo() -> void:
	var W2 := Color("454b70")
	prop("mesa_reuniao", func():
		ring(2.7, 4.3, 0.0, 0.12, DARKM); ring(3.1, 3.9, 0.12, 0.6, W2); ring(2.6, 4.4, 0.72, 0.13, Color("6d749c")); ring(4.36, 4.42, 0.76, 0.05, CYAN, "glow"); ring(2.58, 2.63, 0.76, 0.05, Color("ff4030"), "glow"); ring(3.3, 3.34, 0.85, 0.006, CYAN, "glow")
		for i in 10: at(Vector3.ZERO, Vector3(0, i * 36, 0), func(): box(0, 0.12, 3.95, 0.5, 0.6, 0.12, dim(W2, 0.25)); box(0, 0.85, 3.85, 1.7, 0.02, 0.75, DARK, "prop", 0.0); glow(0, 0.87, 4.27, 1.5, 0.01, 0.03, CYAN)), "malha")
	prop("cadeira_reuniao", func():
		cyl(0, 0, 0, 0.36, 0.3, 0.07, DARKM, "prop", 20); cyl(0, 0.07, 0, 0.06, 0.06, 0.36, STEEL); box(0, 0.42, 0, 0.72, 0.12, 0.66, Color("39405f"), "prop", 0.05); box(0, 0.54, -0.31, 0.7, 0.62, 0.12, Color("39405f"), "prop", 0.05); glow(0, 1.1, -0.38, 0.4, 0.03, 0.02, CYAN), "nao")
	prop("cadeira_eletrica", func():
		cyl(0, 0, 0, 1.5, 1.4, 0.18, DARKM, "prop", 32); cyl(0, 0.18, 0, 1.25, 1.25, 0.012, Color("ff4030"), "glow", 32); cyl(0, 0.19, 0, 1.18, 1.15, 0.1, Color("4a4654"), "prop", 32)
		for x in [-0.36, 0.36]:
			for z in [-0.34, 0.34]: box(x, 0.28, z, 0.11, 0.5, 0.11, WOOD_D)
			box(x, 0.9, 0.0, 0.12, 0.09, 0.8, WOOD_D); box(x, 0.75, 0.32, 0.09, 0.2, 0.09, WOOD_D); box(x, 0.94, 0.22, 0.17, 0.07, 0.1, STEEL)
			box(x, 0.28, -0.38, 0.12, 1.75, 0.12, WOOD_D)
		box(0, 0.74, 0, 0.84, 0.09, 0.82, WOOD)
		for i in 3: box(-0.24 + i * 0.24, 0.85, -0.38, 0.19, 1.05, 0.06, WOOD)
		box(0, 1.95, -0.38, 0.9, 0.12, 0.14, WOOD_D); box(0, 2.07, -0.38, 0.12, 0.5, 0.12, STEEL); box(0, 2.5, -0.2, 0.12, 0.1, 0.5, STEEL)
		for s in [-1, 1]:
			cyl(s * 0.95, 0.28, -0.5, 0.16, 0.16, 0.9, DARK, "prop", 14)
			for i in 5: cyl(s * 0.95, 0.4 + i * 0.16, -0.5, 0.2, 0.2, 0.05, Color("b8622a"), "prop", 14)
			ball(s * 0.95, 1.3, -0.5, 0.17, 1.0, Color("8fd8ff"), "glow"); pipe([Vector3(s * 0.95, 0.4, -0.5), Vector3(s * 0.5, 0.35, -0.7), Vector3(s * 0.2, 2.3, -0.5)], 0.035, RED, 8), "cil:1.3")
	prop("globo_alto", func(): ball(0, 5.1, 0, 0.95, 1.0, WHITE, "holo", -1.0, 32); cyl(0, 5.6, 0, 0.2, 1.3, 0.8, Color(0.2, 0.7, 1.0, 0.5), "feixe", 24, false), "nao")
	prop("painel_voto", func():
		box(0, -0.12, 0, 1.75, 0.12, 0.5, DARK); at(Vector3(0, 0, -0.02), Vector3(-38, 0, 0), func(): box(0, -0.05, -0.05, 1.8, 0.86, 0.1, Color("3a4060")); box(0, -0.02, 0.0, 1.7, 0.79, 0.02, Color("1b1e30"), "prop", 0.0); glow(0, 0.79, 0.01, 1.7, 0.02, 0.02, CYAN)), "nao")
	prop("terminal", func():
		box(0, 0, -0.1, 1.3, 0.9, 0.55, Color("5b6184")); box(0, 0, 0.0, 1.36, 0.1, 0.65, DARK); box(0, 0.9, -0.05, 1.4, 0.07, 0.7, WHITE); at(Vector3(0, 0.97, 0.05), Vector3(-55, 0, 0), func(): scr(0, 0, 0, 1.15, 0.42, 5))
		box(0, 0.97, -0.33, 1.3, 1.05, 0.12, DARKM); scr(0, 1.08, -0.25, 1.15, 0.8, 1); buttons(-0.45, 0.97, 0.24, 7); glow(0, 2.05, -0.3, 1.2, 0.05, 0.08, YELLOW))
	prop("terminal_simples", func(): box(0, 0, -0.1, 0.9, 0.95, 0.5, Color("5b6184")); box(0, 0.95, -0.05, 1.0, 0.07, 0.62, WHITE); scr(0, 1.05, -0.22, 0.9, 0.62, 1, Color("ffb648"), -8); buttons(-0.3, 1.02, 0.15, 5); glow(0, 0.6, 0.155, 0.7, 0.05, 0.02, YELLOW))
	prop("duto", func(): # grade na parede, na altura do joelho
		box(0, 0.14, 0.02, 1.36, 0.84, 0.11, Color("c3c9d8"), "prop", 0.03); box(0, 0.24, 0.06, 1.1, 0.64, 0.04, Color("08080c"), "prop", 0.0)
		for i in 5: at(Vector3(0, 0.31 + i * 0.125, 0.09), Vector3(35, 0, 0), func(): box(0, 0, 0, 1.08, 0.075, 0.02, Color("7d8296"), "prop", 0.0))
		for x in [-0.59, 0.59]:
			for y in [0.2, 0.86]: box(x, y, 0.08, 0.06, 0.06, 0.03, DARK), "nao")
	prop("carretel", func():
		box(0, 0, 0, 0.8, 0.12, 0.55, DARKM); for_lado()
		at(Vector3(0, 0.62, 0), Vector3(0, 0, 90), func(): cyl(0, -0.22, 0, 0.3, 0.3, 0.44, Color("ff9a1e"), "prop", 20); cyl(0, -0.27, 0, 0.42, 0.42, 0.05, YELLOW, "prop", 20); cyl(0, 0.22, 0, 0.42, 0.42, 0.05, YELLOW, "prop", 20)))
	prop("tomada", func():
		box(0, 0.7, -0.3, 0.9, 1.1, 0.3, DARKM); box(0, 0.78, -0.14, 0.74, 0.94, 0.04, YELLOW); at(Vector3(0, 1.15, -0.1), Vector3(90, 0, 0), func(): cyl(0, -0.05, 0, 0.22, 0.22, 0.1, DARK, "prop", 20))
		for s in [-1, 1]: box(s * 0.08, 1.1, -0.03, 0.05, 0.1, 0.03, STEEL)
		glow(0, 1.58, -0.12, 0.5, 0.1, 0.05, Color("ff5040")); box(0, 0, -0.3, 0.3, 0.7, 0.2, DARK))
	prop("torneira", func():
		box(0, 0, -0.3, 0.5, 1.1, 0.25, Color("3f7fc4")); pipe([Vector3(0, 0.9, -0.2), Vector3(0, 0.9, 0.12), Vector3(0, 0.72, 0.12)], 0.07, STEEL)
		at(Vector3(0, 0.45, 0.0), Vector3(90, 0, 0), func(): cyl(0, -0.12, 0, 0.36, 0.36, 0.24, Color("2fbf5a"), "prop", 22); cyl(0, 0.12, 0, 0.12, 0.12, 0.04, DARK, "prop", 14))
		box(0, 1.02, 0.0, 0.3, 0.05, 0.08, RED))
	prop("planta_sede", func():
		cyl(0, 0, 0, 0.32, 0.42, 0.55, Color("c4683a"), "prop", 20); cyl(0, 0.5, 0, 0.45, 0.45, 0.1, Color("d97a48"), "prop", 20); cyl(0, 0.55, 0, 0.07, 0.06, 0.6, Color("5f9a3a"), "prop", 10)
		ball(0, 1.32, 0.05, 0.34, 0.95, Color("8ab53a")); for_petalas()
		for s in [-1, 1]: ball(s * 0.12, 1.38, 0.35, 0.07, 1.0, WHITE); ball(s * 0.12, 1.36, 0.41, 0.035, 1.0, DARK)
		ball(0, 1.18, 0.34, 0.09, 0.6, Color("7a2a3a")))
	prop("valvula", func():
		pipe([Vector3(0, 0, 0.18), Vector3(0, 1.2, 0.18), Vector3(0, 1.2, -0.1)], 0.13, Color(0.25, 0.5, 0.85, 0.7)); at(Vector3(0, 1.2, 0.32), Vector3(90, 0, 0), func():
			for i in 4: at(Vector3.ZERO, Vector3(0, i * 45, 0), func(): box(0, 0.12, 0, 0.7, 0.05, 0.06, RED))
			cyl(0, -0.1, 0, 0.05, 0.05, 0.25, STEEL)
			for i in 16: at(Vector3.ZERO, Vector3(0, i * 22.5, 0), func(): box(0, 0.11, 0.36, 0.16, 0.07, 0.07, RED)))
		box(0, 1.75, 0.03, 0.7, 0.3, 0.05, Color("2f6fd0")); glow(0, 1.86, 0.06, 0.5, 0.08, 0.01, WHITE), "")
	prop("alavanca", func(): box(0, 0, 0, 0.8, 0.95, 0.5, YELLOW); box(0, 0.95, 0, 0.86, 0.08, 0.56, DARK); at(Vector3(0, 1.0, 0), Vector3(-25, 0, 0), func(): cyl(0, 0, 0, 0.04, 0.04, 0.55, STEEL); ball(0, 0.6, 0, 0.1, 1.0, RED)); glow(0, 0.55, 0.26, 0.5, 0.16, 0.01, GREEN))
	prop("disjuntor", func():
		box(0, 0.6, 0.0, 1.2, 1.7, 0.3, Color("6b7088")); box(0, 0.7, 0.16, 1.05, 1.5, 0.03, DARK, "prop", 0.0)
		for i in 6: box(-0.3 + (i % 2) * 0.6, 0.85 + (i / 2) * 0.42, 0.19, 0.24, 0.3, 0.06, LIGHTG); glow(-0.3 + (i % 2) * 0.6, 1.02 + (i / 2) * 0.42, 0.23, 0.1, 0.07, 0.02, GREEN))
	prop("plataforma", func():
		box(0, 4.28, 1.25, 3.6, 0.12, 2.5, Color(0.55, 0.57, 0.66, 0.6)); box(0, 4.18, 1.25, 3.7, 0.14, 2.3, DARKM)
		for i in 12: box(-1.75 + i * 0.32, 4.4, 2.42, 0.16, 0.012, 0.16, YELLOW if i % 2 else DARK, "prop", 0.0)
		for x in [-1.6, 1.6]:
			at(Vector3(x, 2.5, 0.1), Vector3(48, 0, 0), func(): box(0, 0, 0, 0.14, 2.6, 0.14, DARKM))
			for z in [0.3, 1.3, 2.3]: box(x * 1.09, 4.4, z, 0.07, 1.0, 0.07, YELLOW)
			box(x * 1.09, 5.36, 1.3, 0.08, 0.08, 2.1, YELLOW); box(x * 1.09, 4.88, 1.3, 0.06, 0.06, 2.1, YELLOW), "malha")
	prop("cofre", func():
		box(0, 0, 0, 1.6, 1.3, 1.3, Color("c9962a"), "prop", 0.08)
		for s in [-1, 1]: box(s * 0.62, -0.0, 0, 0.16, 1.36, 1.38, DARKM)
		glow(0, 0.75, 0.655, 0.7, 0.3, 0.02, Color("ff7a1a")); box(0, 0.2, 0.66, 0.8, 0.4, 0.03, DARK); cyl(0, 1.3, 0, 0.35, 0.35, 0.2, STEEL))
	prop("zona", func():
		for a in 4: at(Vector3.ZERO, Vector3(0, a * 90, 0), func(): glow(0, 0.012, 1.45, 3.0, 0.012, 0.1, GREEN); glow(1.1, 0.012, 1.1, 0.7, 0.01, 0.06, GREEN)), "nao")
	prop("maca_exame", func(): cyl(0, 0, 0, 1.0, 0.95, 0.1, DARKM, "prop", 28); cyl(0, 0.1, 0, 0.8, 0.8, 0.012, Color("52ffd0"), "glow", 28); cyl(0, 0.11, 0, 0.7, 0.7, 0.01, Color("27406a"), "prop", 28), "nao")
	# --- cena final: fachada da usina
	prop("fachada", func():
		var PA := Color("7a7f96")
		for s in [-1, 1]: box(s * 13.0, 0, 0, 18.0, 11.0, 2.0, PA, "prop", 0.0); box(s * 13.0, 0, 1.05, 18.0, 1.4, 0.2, Color("4a4e66"), "prop", 0.0); box(s * 4.4, 0, 0.6, 0.9, 7.4, 1.6, Color("3a3d52")); glow(s * 4.4, 1.0, 1.42, 0.16, 5.2, 0.04, CYAN)
		box(0, 7.0, 0, 9.0, 4.0, 2.0, PA, "prop", 0.0); box(0, 6.9, 0.7, 9.6, 0.6, 1.8, Color("3a3d52")); box(0, 11.0, 0, 45.0, 0.6, 2.8, Color("4a4e66"), "prop", 0.0)
		for i in 10: box(-20.5 + i * 0.7 + (28.0 if i > 4 else 0.0) + (3.0 if i > 4 else 0.0), 4.5, 1.04, 0.4, 3.0, 0.1, DARK, "prop", 0.0)
		for i in 18: box(-4.3 + i * 0.5, 6.98, 1.62, 0.26, 0.5, 0.03, YELLOW if i % 2 else DARK, "prop", 0.0)
		for x in [-17.0, 15.5]: cyl(x, 11.0, -4.0, 3.4, 2.2, 9.0, Color("9a9fb6"), "prop", 28); cyl(x, 19.8, -4.0, 2.35, 2.35, 0.7, RED, "prop", 28)
		for z in 9: box(0, -0.02, 6.0 + z * 4.0, 0.3, 0.04, 2.0, Color("f0e6c0"), "prop", 0.0)
		box(0, -0.12, 20.0, 9.0, 0.12, 40.0, Color("4c4f5c"), "prop", 0.0); box(0, -0.2, -6.0, 9.0, 0.2, 12.0, Color("3a3d52"), "prop", 0.0)
		for i in 5:
			for s in [-1, 1]: cyl(s * (7.5 + (i % 2)), 0, 8.0 + i * 6.5, 0.25, 0.2, 1.6, WOOD_D, "prop", 8); ball(s * (7.5 + (i % 2)), 2.6, 8.0 + i * 6.5, 1.35, 1.2, Color("3f9a4a").darkened(0.08 * (i % 3)), "prop", -1.0, 12), "nao")
	prop("saguao", func():
		var PI2 := Color("626a8c")
		box(0, -0.2, -13.0, 30.0, 0.2, 24.0, Color("4b5068"), "prop", 0.0)
		for i in 7:
			box(0, 0.005, -2.5 - i * 3.2, 29.6, 0.01, 0.06, Color("363a4e"), "prop", 0.0)
		for i in 26: box(-6.3 + i * 0.5, 0.012, -2.0, 0.27, 0.01, 0.6, YELLOW if i % 2 else DARK, "prop", 0.0)
		for s in [-1, 1]:
			box(s * 15.0, 0, -13.0, 0.5, 11.0, 24.0, PI2, "prop", 0.0); box(s * 14.7, 0, -13.0, 0.2, 1.3, 24.0, Color("3a3d52"), "prop", 0.0)
			for k in 4:
				box(s * 14.3, 0, -3.5 - k * 6.0, 0.9, 11.0, 0.9, Color("474c66")); glow(s * 13.83, 2.2, -3.5 - k * 6.0, 0.05, 5.0, 0.2, CYAN)
			cyl(s * 12.6, 8.6, -13.0, 0.35, 0.35, 0.4, PIPE, "prop", 14); box(s * 12.6, 8.4, -13.0, 0.6, 0.6, 24.0, PIPE)
			box(s * 5.4, 0, -1.35, 1.7, 7.8, 0.7, Color("3a3d52")); box(s * 5.4, 0.0, -1.72, 0.5, 7.6, 0.06, YELLOW)
		box(0, 7.1, -1.35, 12.5, 1.5, 0.7, Color("3a3d52")); box(0, 0, -25.0, 30.0, 11.0, 0.5, PI2, "prop", 0.0); box(0, 11.0, -13.0, 30.0, 0.3, 24.0, Color("363a4e"), "prop", 0.0)
		for k in 3:
			for s in [-1, 1]: glow(s * 5.0, 10.85, -5.0 - k * 7.0, 4.5, 0.1, 0.9, Color("dff2ff")), "nao")
	prop("trava", func():
		box(0, -0.32, 0, 5.4, 0.64, 0.42, Color("c9ced9")); box(0, -0.12, -0.23, 5.2, 0.24, 0.06, RED)
		for i in 6: box(-2.2 + i * 0.88, -0.32, -0.225, 0.16, 0.64, 0.05, DARK, "prop", 0.0), "nao")
	prop("roda_trava", func():
		for i in 16: box(cos(i * TAU / 16) * 0.95, sin(i * TAU / 16) * 0.95 - 0.13, 0, 0.42, 0.26, 0.26, RED)
		box(0, -0.09, 0, 1.9, 0.18, 0.18, STEEL); box(0, -0.95, 0, 0.18, 1.9, 0.18, STEEL); ball(0, 0, -0.06, 0.32, 0.32, STEEL), "nao")
	prop("folha_portao", func():
		box(0, 0, 0, 4.1, 6.9, 0.5, Color("5b6184")); box(0, 0.4, 0.26, 3.5, 6.1, 0.08, Color("6d749c"))
		for i in 4: box(0, 0.8 + i * 1.5, 0.34, 3.3, 0.28, 0.06, DARKM)
		for i in 7: box(-1.75 + i * 0.58, 3.2, 0.36, 0.3, 0.5, 0.03, YELLOW if i % 2 else DARK, "prop", 0.0), "nao")
	# --- sala de espera
	prop("armario_roupa", func():
		box(0, 0, 0, 2.6, 2.9, 0.9, Color("5a4a9a")); box(0, 0.12, 0.42, 2.4, 2.62, 0.08, Color("241d44"), "prop", 0.0); box(-1.28, 0.1, 0.75, 0.08, 2.65, 0.75, Color("6b59b4")); box(1.28, 0.1, 0.75, 0.08, 2.65, 0.75, Color("6b59b4")); box(0, 2.3, 0.3, 2.3, 0.05, 0.05, STEEL)
		for i in 7: box(-0.95 + i * 0.32, 1.25, 0.42, 0.2, 1.0, 0.36, [Color("e2762a"), Color("3a7be0"), Color("3fb45a"), Color("d83a4a"), Color("e8c93a"), Color("eef1f6"), Color("23263a")][i], "prop", 0.05)
		for i in 4: ball(-0.85 + i * 0.57, 0.35, 0.45, 0.2, 0.8, [HELM, RED, WHITE, GREEN.darkened(0.3)][i], "prop", 0.0, 14)
		glow(0, 2.78, 0.46, 2.3, 0.06, 0.03, MAG))
	prop("mesa_notebook", func():
		cyl(0, 0, 0, 0.8, 0.7, 0.1, DARKM, "prop", 28); cyl(0, 0.1, 0, 0.2, 0.28, 0.75, STEEL, "prop", 20); cyl(0, 0.85, 0, 1.15, 1.15, 0.09, Color("6d749c"), "prop", 36); cyl(0, 0.9, 0, 1.17, 1.17, 0.025, CYAN, "glow", 36)
		box(0, 0.94, 0.12, 0.85, 0.04, 0.55, Color("3a3f55"), "prop", 0.01); box(0, 0.98, 0.18, 0.72, 0.008, 0.3, DARK, "prop", 0.0); scr(0, 0.98, -0.17, 0.85, 0.56, 1, Color("3a9dff"), -14))
	prop("sofa", func():
		box(0, 0.08, 0, 3.0, 0.4, 1.1, Color("3b4a9a"), "prop", 0.1); box(0, 0.4, -0.45, 3.0, 0.75, 0.3, Color("4457b4"), "prop", 0.1)
		for x in [-1.45, 1.45]: box(x, 0.08, 0, 0.3, 0.75, 1.1, Color("4457b4"), "prop", 0.1)
		for i in 2: box(-0.68 + i * 1.36, 0.46, 0.08, 1.28, 0.16, 0.86, Color("5068cc"), "prop", 0.06))

const HELM := Color("f6c431")

## Sala de espera, separada do mapa.
func _sala() -> void:
	openings = []
	var sala := Node3D.new(); sala.name = "Sala"; var h := 5.2
	var q := PackedVector2Array()
	for v in [[-6.5, -6.5], [6.5, -6.5], [9, -4], [9, 4], [6.5, 6.5], [-6.5, 6.5], [-9, 4], [-9, -4]]: q.append(Vector2(v[0], v[1]))
	begin(); floor_mesh(q, 0.0, "piso_SalaCentral", 1.2); node(sala, "Piso", false)
	begin()
	for i in q.size(): wallq(q[i], q[(i + 1) % q.size()], 0.0, h, "parede_c")
	solid(node(sala, "Paredes", false))
	begin(); fill(q, h, "teto", Color.WHITE, true); _ceiling_simples(q, h); solid(node(sala, "Teto", false))
	begin(); _pillars(q, h, Color("353a5a"), Color("2fc4ff")); node(sala, "Pilares", false)
	var chao := StaticBody3D.new(); chao.name = "Chao"; sala.add_child(chao); var gc := CollisionShape3D.new(); gc.name = "Collision"; var gb := BoxShape3D.new(); gb.size = Vector3(30, 1, 30); gc.shape = gb; gc.position.y = -0.5; chao.add_child(gc)
	var mv := group(sala, "Moveis")
	for it in [["mesa_notebook", 0, 0, 0], ["armario_roupa", -7.0, -4.4, 45], ["sofa", 0, -5.7, 0], ["sofa", 8.1, 0, -90], ["maquina_azul", 6.7, -4.3, -45], ["planta", 2.4, -5.8, 0], ["planta", -2.4, -5.8, 0], ["planta", 7.4, 4.0, 0], ["telao_mapa", 0, -6.45, 0, 1.9], ["telao_ui", 8.95, 0, -90, 1.9], ["placa_hamburguer", -8.95, 1.4, 90, 1.8], ["mesa_pequena", -6.6, 3.6, 45], ["cadeira", -5.4, 2.6, 225], ["caixa_papelao", 5.8, 4.6, 20], ["caixa_papelao_p", 5.8, 4.6, 45, 0.76], ["cone", 4.6, 5.3, 0]]:
		var i: Node3D = props[it[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); i.position = Vector3(it[1], it[4] if it.size() > 4 else 0.0, it[2]); i.rotation_degrees.y = it[3]; mv.add_child(i, true)
	var luz := group(sala, "Luzes")
	for x in [-4.5, 4.5]: _light(luz, "Teto", Vector3(x, 4.0, 0), Color("cfd8ff"), 2.2, 13.0)
	_light(luz, "Armario", Vector3(-6.0, 2.6, -3.2), Color("b060ff"), 2.5, 5.0); _light(luz, "Mesa", Vector3(0, 2.6, 0), Color("38b8ff"), 2.2, 5.0)
	var pr := ReflectionProbe.new(); pr.name = "Reflexo"; pr.position.y = h / 2; pr.size = Vector3(18.4, h + 0.3, 13.4); pr.box_projection = true; pr.interior = true; pr.intensity = 0.7; pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; sala.add_child(pr)
	_save(sala, "res://scenes/sala.tscn")
func _ceiling_simples(q: PackedVector2Array, h: float) -> void:
	for x in [-6.0, -2.0, 2.0, 6.0]:
		var s := span(q, x, 0); box(x, h - 0.4, (s.x + s.y) / 2, 0.3, 0.4, s.y - s.x, Color("3a3b50"), "prop", 0.0)
	for x in [-4.0, 0.0, 4.0]:
		for z in [-2.6, 2.6]: box(x, h - 0.2, z, 2.3, 0.2, 1.0, Color("6b6e88"), "prop", 0.0); glow(x, h - 0.24, z, 2.1, 0.05, 0.8, Color("eaf0ff"))

# ================= arquitetura =================
func area(q: PackedVector2Array) -> float:
	var s := 0.0
	for i in q.size(): s += q[i].cross(q[(i + 1) % q.size()])
	return s / 2
func room_poly(r: String) -> PackedVector2Array:
	var o := PackedVector2Array()
	if CUSTOM.has(r):
		for q in CUSTOM[r]: o.append(p2(q))
		return o
	var d: Array = ROOMS[r]; var a := p2([d[1], d[2]]); var b := p2([d[3], d[4]]); var c: float = d[5] / PX
	for v in [[a.x + c, a.y], [b.x - c, a.y], [b.x, a.y + c], [b.x, b.y - c], [b.x - c, b.y], [a.x + c, b.y], [a.x, b.y - c], [a.x, a.y + c]]: o.append(Vector2(v[0], v[1]))
	return o
func room_center(r: String) -> Vector2: var d: Array = ROOMS[r]; return (p2([d[1], d[2]]) + p2([d[3], d[4]])) / 2
func clip_all(polys: Array, by: Array) -> Array:
	for c in by:
		var out := []
		for q in polys:
			for k in Geometry2D.clip_polygons(q, c):
				if absf(area(k)) > 0.02: out.append(k)
		polys = out
	return polys
## Afasta cada vértice para dentro do polígono (sentido horário visto de cima).
func inset(q: PackedVector2Array, t: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var n := q.size()
	for i in n:
		var d0 := (q[i] - q[(i + n - 1) % n]).normalized(); var d1 := (q[(i + 1) % n] - q[i]).normalized()
		var n0 := Vector2(-d0.y, d0.x); var n1 := Vector2(-d1.y, d1.x)
		o.append(q[i] + (n0 + n1) / maxf(1.0 + n0.dot(n1), 0.3) * t)
	return o
func fill(q: PackedVector2Array, y: float, m: String, c: Color, down := false) -> void:
	var t := Geometry2D.triangulate_polygon(q)
	if t.is_empty(): push_error("polígono inválido " + m)
	for i in range(0, t.size(), 3): tri(Vector3(q[t[i]].x, y, q[t[i]].y), Vector3(q[t[i + 1]].x, y, q[t[i + 1]].y), Vector3(q[t[i + 2]].x, y, q[t[i + 2]].y), Vector3.DOWN if down else Vector3.UP, c, m)
func floor_mesh(q: PackedVector2Array, y: float, m: String, t: float) -> void:
	var k := inset(q, t); var n := q.size(); fill(k, y, m, Color.WHITE)
	var dk := Color(0.5, 0.5, 0.5)
	for i in n:
		var j := (i + 1) % n
		var vs := [[q[i], dk], [q[j], dk], [k[j], Color.WHITE], [k[i], Color.WHITE]]
		for z in [0, 1, 2, 0, 2, 3]: vert(m, Vector3(vs[z][0].x, y, vs[z][0].y), Vector3.UP, vs[z][1])
func extrude(q: PackedVector2Array, y0: float, y1: float, m: String, top := "") -> void:
	if area(q) < 0: q.reverse()
	if top: fill(q, y1, top, Color.WHITE)
	for i in q.size():
		var a := q[i]; var b := q[(i + 1) % q.size()]
		if a.distance_to(b) < 0.001: continue
		var d := (b - a).normalized(); var n := Vector3(d.y, 0, -d.x)
		tri(Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(a.x, y0, a.y), n, Color.WHITE, m); tri(Vector3(b.x, y1, b.y), Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), n, Color.WHITE, m)
func wallq(a: Vector2, b: Vector2, y0: float, y1: float, m: String) -> void: # face para dentro
	if a.distance_to(b) < 0.01: return
	var d := (b - a).normalized(); var n := Vector3(-d.y, 0, d.x)
	tri(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b.x, y0, b.y), n, Color.WHITE, m); tri(Vector3(a.x, y1, a.y), Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), n, Color.WHITE, m)
func near_opening(p: Vector2, r: float) -> bool:
	for o in openings:
		if o.p.distance_to(p) < r: return true
	return false
## Parte alta das paredes, deixando livres as passagens.
func upper(q: PackedVector2Array, h: float, m: String) -> void:
	for i in q.size():
		var a := q[i]; var b := q[(i + 1) % q.size()]; var d := (b - a).normalized(); var l := a.distance_to(b); var cuts := []
		for o in openings:
			var s: float = (o.p - a).dot(d)
			if absf((o.p - a).cross(d)) < 0.12 and s > 0 and s < l and absf(o.dir.dot(d)) < 0.1: cuts.append(s)
		cuts.sort(); var pos := 0.0
		for s in cuts:
			var s0 := maxf(s - COR_W / 2, 0.0); var s1 := minf(s + COR_W / 2, l)
			wallq(a + d * pos, a + d * s0, LOW_H, h, m); wallq(a + d * s0, a + d * s1, OPEN_H, h, m); pos = s1
		wallq(a + d * pos, b, LOW_H, h, m)
func span(q: PackedVector2Array, x: float, axis: int) -> Vector2: # trecho do polígono cortado por uma linha
	var lo := 1e9; var hi := -1e9; var o := 1 - axis
	for i in q.size():
		var a := q[i]; var b := q[(i + 1) % q.size()]
		if (a[axis] - x) * (b[axis] - x) < 0:
			var v := lerpf(a[o], b[o], (x - a[axis]) / (b[axis] - a[axis])); lo = minf(lo, v); hi = maxf(hi, v)
	return Vector2(lo, hi)
func node(parent: Node, name: String, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.name = name; mi.mesh = finish(); parent.add_child(mi)
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
func solid(mi: MeshInstance3D) -> void:
	var sb := StaticBody3D.new(); sb.name = "Corpo"; mi.add_child(sb); var cs := CollisionShape3D.new(); cs.name = "Collision"; cs.shape = mi.mesh.create_trimesh_shape(); sb.add_child(cs)
func occluder(parent: Node, mi: MeshInstance3D) -> void:
	var o := ArrayOccluder3D.new(); var vs := PackedVector3Array(); var ix := PackedInt32Array()
	for f in mi.mesh.get_faces(): vs.append(f); ix.append(ix.size())
	o.set_arrays(vs, ix); var n := OccluderInstance3D.new(); n.name = "Oclusor"; n.occluder = o; parent.add_child(n)
func group(parent: Node, name: String) -> Node3D: var n := Node3D.new(); n.name = name; parent.add_child(n); return n

func _build() -> void:
	var arq := Node3D.new(); arq.name = "Arquitetura"
	var low := group(arq, "Base"); var high := group(arq, "ParteAlta"); high.add_to_group("third_person_only", true)
	var polys := {}; var outs := []; var cors := {}; var cor_ext := []
	for r in ROOMS: polys[r] = room_poly(r); outs.append(Geometry2D.offset_polygon(polys[r], WALL_T, Geometry2D.JOIN_MITER)[0])
	for c in CORRIDORS:
		var poly: PackedVector2Array; var ext: PackedVector2Array
		for i in CORRIDORS[c].size():
			var pts := PackedVector2Array()
			for q in CORRIDORS[c][i]: pts.append(p2(q))
			var n := pts.size(); var e := (pts[n - 1] - pts[n - 2]).normalized(); var s := (pts[1] - pts[0]).normalized()
			for k in ([[pts[0], -s], [pts[n - 1], e]] if i == 0 else [[pts[n - 1], e]]):
				var best := ""; var bd := 1e9
				for r in polys:
					for j in polys[r].size():
						var dd: float = Geometry2D.get_closest_point_to_segment(k[0], polys[r][j], polys[r][(j + 1) % polys[r].size()]).distance_to(k[0])
						if dd < bd: bd = dd; best = r
				assert(bd < 0.15); openings.append({"room": best, "p": k[0], "dir": k[1]})
			var strip: PackedVector2Array = Geometry2D.offset_polyline(pts, COR_W / 2, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)[0]
			pts[n - 1] += e * 0.05
			if i == 0: pts[0] -= s * 0.05
			var strip2: PackedVector2Array = Geometry2D.offset_polyline(pts, COR_W / 2, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)[0]
			poly = strip if i == 0 else Geometry2D.merge_polygons(poly, strip)[0]; ext = strip2 if i == 0 else Geometry2D.merge_polygons(ext, strip2)[0]
		if area(poly) < 0: poly.reverse()
		cors[c] = poly; cor_ext.append(ext)
	# salas
	for r in ROOMS:
		var q: PackedVector2Array = polys[r]; var n := group(low, r); var h := group(high, r); var f: String = r
		begin(); floor_mesh(q, 0.0, "piso_" + r, 1.3); node(n, "Piso", false)
		begin()
		for w in clip_all(clip_all([Geometry2D.offset_polygon(q, WALL_T, Geometry2D.JOIN_MITER)[0]], cor_ext), [q]): extrude(w, -0.6, LOW_H, "parede_" + r, "topo")
		var w1 := node(n, "Paredes"); solid(w1); occluder(n, w1)
		begin(); upper(q, ROOM_H, "parede_" + r); var w2 := node(h, "ParedesAltas", false); solid(w2); occluder(h, w2)
		begin(); fill(q, ROOM_H, "teto", Color.WHITE, true); _ceiling(q, ROOM_H, r); solid(node(h, "Teto", false))
		begin(); _pillars(q, ROOM_H, Color(ROOMS[r][8]), Color(ROOMS[r][9])); node(h, "Pilares", false)
	# corredores
	var all_c := cors.values()
	for c in CORRIDORS:
		var q: PackedVector2Array = cors[c]; var n := group(low, c); var h := group(high, c)
		begin(); floor_mesh(q, -0.01, "piso_c", 0.8); node(n, "Piso", false)
		var others := []
		for k in cors:
			if k != c: others.append(cors[k])
		begin()
		for w in clip_all(clip_all(clip_all([Geometry2D.offset_polygon(q, WALL_T, Geometry2D.JOIN_MITER)[0]], outs), others), [q]): extrude(w, -0.6, LOW_H, "parede_c", "topo")
		var w1 := node(n, "Paredes"); solid(w1); occluder(n, w1)
		begin(); upper(q, COR_H, "parede_c"); var w2 := node(h, "ParedesAltas", false); solid(w2); occluder(h, w2)
		begin(); fill(q, COR_H, "teto", Color.WHITE, true); _corridor_deco(c, q); node(h, "Teto", false)
	# passagens abertas com moldura e placa com o nome da sala
	begin()
	for o in openings: _frame(o)
	var fr := node(low, "Molduras"); solid(fr)
	var signs := group(high, "Placas")
	for o in openings:
		var lb := Label3D.new(); lb.name = "Placa" + o.room; lb.text = ROOMS[o.room][0]
		var p: Vector2 = o.p - o.dir * (WALL_T + 0.3); lb.position = Vector3(p.x, 4.72, p.y); lb.rotation.y = atan2(-o.dir.x, -o.dir.y)
		lb.font_size = 72; lb.pixel_size = 0.0062; lb.outline_size = 10; lb.modulate = Color("eaf6ff"); lb.outline_modulate = Color(0.1, 0.35, 0.7); lb.font = _font(); signs.add_child(lb, true)
	_save(arq, "res://scenes/arquitetura.scn")
	var js := {"salas": {}, "corredores": [], "passagens": []}
	for r in ROOMS:
		var pl := []
		for v in polys[r]: pl.append([v.x, v.y])
		var c := room_center(r); js.salas[r] = {"titulo": ROOMS[r][0], "poli": pl, "centro": [c.x, c.y], "cor": ROOMS[r][9]}
	for k in cors:
		var pl := []
		for v in cors[k]: pl.append([v.x, v.y])
		js.corredores.append(pl)
	for o in openings: js.passagens.append({"sala": o.room, "p": [o.p.x, o.p.y], "dir": [o.dir.x, o.dir.y]})
	FileAccess.open("res://dados/mapa.json", FileAccess.WRITE).store_string(JSON.stringify(js))

	# mapa: arquitetura + móveis + luzes
	var map := Node3D.new(); map.name = "Map"
	map.add_child(load("res://scenes/arquitetura.scn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE))
	var ground := StaticBody3D.new(); ground.name = "Chao"; map.add_child(ground)
	var gc := CollisionShape3D.new(); gc.name = "Collision"; var gb := BoxShape3D.new(); gb.size = Vector3(160, 1, 110); gc.shape = gb; gc.position.y = -0.5; ground.add_child(gc)
	var gr := group(map, "Salas"); var gl := group(map, "LuzesCorredores")
	var bit := 0
	for r in ROOMS:
		var d: Array = ROOMS[r]; var c := room_center(r); var n := group(gr, r); n.position = Vector3(c.x, 0, c.y)
		var ext := (p2([d[3], d[4]]) - p2([d[1], d[2]])) / 2
		var luz := group(n, "Luzes"); var mv := group(n, "Moveis")
		for s in [-1, 1]: _light(luz, "Teto", Vector3(s * ext.x * 0.45, ROOM_H - 1.4, 0), Color(d[10]), d[11] * 2.2, 17.0)
		for a in d[12]: _light(luz, "Cor", Vector3(a[0], a[1], a[2]), Color(a[3]), a[4], a[5])
		for q in ITEMS[r]:
			var i: Node3D = props[q[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
			i.position = Vector3(q[1], q[4] if q.size() > 4 else 0.0, q[2]); i.rotation_degrees.y = q[3]
			if q[0].begins_with("projetor"): i.add_to_group("third_person_only", true)
			mv.add_child(i, true)
		var lb := Label3D.new(); lb.name = "Letreiro"; lb.text = d[0].replace(" DE ", " DE\n").replace(" DA ", " DA\n"); lb.position.y = 8.0; lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.no_depth_test = true
		lb.render_priority = 10; lb.outline_render_priority = 9; lb.font_size = 96; lb.outline_size = 34; lb.pixel_size = 0.026; lb.line_spacing = -22; lb.font = _font(); lb.add_to_group("room_labels", true); n.add_child(lb)
		var pr := ReflectionProbe.new(); pr.name = "Reflexo"; pr.position.y = ROOM_H / 2; pr.size = Vector3(ext.x * 2 + 0.6, ROOM_H + 0.4, ext.y * 2 + 0.6); pr.box_projection = true; pr.interior = true; pr.intensity = 0.75; pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; pr.origin_offset = Vector3(0, -1.5, ext.y * 0.35); n.add_child(pr)
	for c in CORRIDORS:
		for path in CORRIDORS[c]:
			for i in path.size() - 1:
				var a := p2(path[i]); var b := p2(path[i + 1]); var l := a.distance_to(b)
				if l < 3.5: continue
				var k := maxi(1, int(l / 9.0))
				for j in k: var m := a.lerp(b, (j + 0.5) / k); _light(gl, "Luz", Vector3(m.x, COR_H - 1.2, m.y), Color("ffdfb4"), 1.9, 8.5)
	_save(map, "res://scenes/map.tscn")

func _font() -> Font: var f := FontVariation.new(); f.base_font = ThemeDB.fallback_font; f.variation_embolden = 0.9; return f
func _light(parent: Node, name: String, p: Vector3, c: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new(); l.name = name; l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.1; l.light_specular = 0.22; parent.add_child(l, true)
func _frame(o: Dictionary) -> void:
	var c: Vector2 = o.p - o.dir * WALL_T / 2
	X = Transform3D(Basis(Vector3.UP, atan2(o.dir.x, o.dir.y)), Vector3(c.x, 0, c.y)); var t := WALL_T + 0.4; var w := COR_W; var acc := Color(ROOMS[o.room][9])
	for s in [-1, 1]:
		box(s * (w / 2 - 0.1), 0, 0, 0.5, OPEN_H, t, Color("5c5f70")); box(s * (w / 2 - 0.1), 0, 0, 0.66, 0.5, t + 0.12, Color("353850"))
		for z in [-1, 1]: glow(s * (w / 2 - 0.2), 0.7, z * (t / 2 + 0.01), 0.08, 2.6, 0.03, acc)
	X = Transform3D.IDENTITY
func _pillars(q: PackedVector2Array, h: float, dark: Color, acc: Color) -> void:
	var c := lite(dark, 0.12)
	for i in q.size():
		var a := q[i]; var b := q[(i + 1) % q.size()]; var d := (b - a).normalized(); var l := a.distance_to(b); var nrm := Vector2(-d.y, d.x); var ry := atan2(nrm.x, nrm.y)
		var k := maxi(1, int(round(l / 6.5)))
		for j in k:
			var p := a.lerp(b, float(j) / k)
			if near_opening(p, COR_W / 2 + 0.5): continue
			X = Transform3D(Basis(Vector3.UP, ry), Vector3(p.x, 0, p.y))
			box(0, 0, 0.12, 0.75, h, 0.45, c, "prop", 0.0); box(0, 0, 0.16, 0.95, 0.6, 0.6, dim(c, 0.25)); box(0, h - 0.7, 0.16, 0.95, 0.7, 0.6, dim(c, 0.25)); glow(0, 2.6, 0.355, 0.1, 1.5, 0.02, acc)
		# eletrocalhas e canos acima das passagens
		X = Transform3D(Basis(Vector3.UP, ry), Vector3(a.x, 0, a.y)); var s := -1.0 if Vector2(cos(ry), -sin(ry)).dot(d) < 0 else 1.0
		box(s * l / 2, 5.0, 0.2, l, 0.22, 0.24, DARKM, "prop", 0.0); pipe([Vector3(0, 5.55, 0.25), Vector3(s * l, 5.55, 0.25)], 0.085, STEEL, 8); pipe([Vector3(0, 5.8, 0.22), Vector3(s * l, 5.8, 0.22)], 0.05, ORANGE, 8)
	X = Transform3D.IDENTITY
func _ceiling(q: PackedVector2Array, h: float, r: String) -> void:
	var lo := Vector2(1e9, 1e9); var hi := -lo
	for v in q: lo = lo.min(v); hi = hi.max(v)
	var beam := Color("3a3b50"); var n := int((hi.x - lo.x) / 4.6); var col := Color(ROOMS[r][10]).lerp(Color.WHITE, 0.35)
	for i in n:
		var x := lerpf(lo.x, hi.x, (i + 0.5) / n); var s := span(q, x, 0)
		box(x, h - 0.75, (s.x + s.y) / 2, 0.14, 0.75, s.y - s.x, beam, "prop", 0.0); box(x, h - 0.8, (s.x + s.y) / 2, 0.42, 0.09, s.y - s.x, lite(beam, 0.12), "prop", 0.0)
	for i in 3:
		var z := lerpf(lo.y, hi.y, (i + 0.5) / 3); var s := span(q, z, 1)
		box((s.x + s.y) / 2, h - 0.4, z, s.y - s.x, 0.4, 0.2, beam, "prop", 0.0)
	var c := room_center(r)
	for i in n - 1: # luminárias entre as vigas
		var x := lerpf(lo.x, hi.x, (i + 1.0) / n)
		for z in [-0.5, 0.5]:
			var p := Vector2(x, c.y + z * (hi.y - lo.y) * 0.5)
			if not Geometry2D.is_point_in_polygon(p, q) or (r in ["SalaCentral", "SalaDeControle"] and p.distance_to(c) < 5.0): continue
			box(p.x, h - 0.62, p.y, 2.3, 0.16, 1.0, Color("6b6e88"), "prop", 0.0); glow(p.x, h - 0.65, p.y, 2.1, 0.05, 0.8, col)
			for s in [-1, 1]: box(p.x + s * 0.9, h - 0.5, p.y, 0.04, 0.5, 0.04, DARK, "prop", 0.0)
	var dz := lerpf(lo.y, hi.y, 0.2); var sp := span(q, dz, 1) # duto de ar
	pipe([Vector3(sp.x + 0.3, h - 1.25, dz), Vector3(sp.y - 0.3, h - 1.25, dz)], 0.34, Color(0.45, 0.46, 0.55, 0.6), 16)
func _corridor_deco(c: String, q: PackedVector2Array) -> void:
	for path in CORRIDORS[c]:
		for i in path.size() - 1:
			var a := p2(path[i]); var b := p2(path[i + 1]); var l := a.distance_to(b); var d := (b - a).normalized(); var nr := Vector2(-d.y, d.x); var ry := atan2(d.x, d.y); var k := maxi(1, int(round(l / 4.0)))
			for j in k:
				var m := a.lerp(b, (j + 0.5) / k)
				if near_opening(m, 1.4): continue
				var w1 := not Geometry2D.is_point_in_polygon(m + nr * (COR_W / 2 + 0.4), q); var w2 := not Geometry2D.is_point_in_polygon(m - nr * (COR_W / 2 + 0.4), q)
				var ins1 := Geometry2D.is_point_in_polygon(m + nr * (COR_W / 2 - 0.2), q); var ins2 := Geometry2D.is_point_in_polygon(m - nr * (COR_W / 2 - 0.2), q)
				X = Transform3D(Basis(Vector3.UP, ry), Vector3(m.x, 0, m.y)); var side := 1.0 if Vector2(cos(ry), -sin(ry)).dot(nr) > 0 else -1.0
				if w1 and w2 and ins1 and ins2:
					box(0, COR_H - 0.45, 0, COR_W, 0.45, 0.5, Color("3f4260"), "prop", 0.0)
				for z in [[side, w1 and ins1], [-side, w2 and ins2]]:
					if z[1]: box(z[0] * (COR_W / 2 - 0.12), 0, 0, 0.3, COR_H, 0.5, Color("4a4e6e"), "prop", 0.0); glow(z[0] * (COR_W / 2 - 0.29), 1.7, 0, 0.03, 1.4, 0.1, Color("ffb648"))
				X = Transform3D.IDENTITY
			for j in maxi(1, int(l / 5.0)): # luminárias
				var kk := maxi(1, int(l / 5.0)); var m := a.lerp(b, (j + 0.5) / kk)
				if near_opening(m, 1.2): continue
				X = Transform3D(Basis(Vector3.UP, ry), Vector3(m.x, 0, m.y)); box(0, COR_H - 0.2, 0, 1.0, 0.2, 2.2, Color("6b6e88"), "prop", 0.0); glow(0, COR_H - 0.24, 0, 0.75, 0.05, 1.95, Color("fff1d6")); X = Transform3D.IDENTITY

