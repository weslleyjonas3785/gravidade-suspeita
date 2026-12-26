extends Node3D
## Lógica da partida. O anfitrião decide tudo (variáveis h_*); os outros recebem o resultado por RPC.

const T := preload("res://scripts/tema.gd")
const JOG := preload("res://scenes/jogador.tscn")
const PERS := preload("res://scenes/personagem.tscn")

## Tasks individuais possíveis em cada sala (sorteadas a cada partida).
const TIPOS_SALA := {
	"SalaDeControle": ["chao", "orbita", "danca", "robo", "segredo"], "Armazem": ["pilha", "rato", "ima", "solda"], "SalaMedica": ["chao", "robo", "gosmas", "nucleo", "lente"], "Deposito": ["chao", "rato", "pilha", "vazamento", "segredo", "solda"],
	"SalaCentral": ["nucleo", "orbita", "danca", "lente"], "Laboratorio": ["gosmas", "nucleo", "orbita", "lente"], "SalaDaCaldeira": ["vazamento", "nucleo", "ima", "solda"], "Refeitorio": ["chao", "sopa", "gosmas", "pilha", "segredo"],
	"Oficina": ["chao", "ima", "robo", "vazamento", "solda"], "SalaDeSeguranca": ["danca", "rato", "sopa", "segredo", "lente"],
}
## Tasks de puxar algo de um lado ao outro da sala (atrapalha quem passa).
const PUXAR := ["cabo", "mangueira"]
const REGA := ["SalaMedica", "Laboratorio", "Refeitorio", "SalaCentral"]
const NOMES := {
	"cabo": "Puxar o cabo e ligar do outro lado da sala", "mangueira": "Levar a mangueira até a planta com sede", "chao": "Chão maluco: pise nos quadrados acesos",
	"pendrive": "Baixar arquivos no pendrive e levar para outra sala", "segredo": "Abrir o cofre pelo ouvido", "lente": "Limpar a câmera melecada", "solda": "Soldar a rachadura",
	"nucleo": "Acalmar o núcleo", "orbita": "Estilingue espacial", "pilha": "Guindaste bêbado", "ima": "Pescaria de parafusos", "gosmas": "Creche de gosmas", "robo": "Reanimar o robô", "vazamento": "Martelar vazamentos", "sopa": "Sopa sem gravidade", "rato": "Rato-robô no escuro", "danca": "O robô fora do ritmo",
	"altura": "Alavanca ALTA: 2 amigos erguem 2 móveis, suba de um para o outro", "meia": "Alavanca média: 1 amigo ergue um móvel, pule, agarre e suba", "anjo": "Alavanca no alto: voe até ela e puxe", "gerador": "Pedalar o gerador + ligar a chave", "cofre": "Levar o reator dourado à área verde (2 armas)", "cego": "Labirinto invisível", "casal": "2 objetos flutuando nos 2 círculos ao mesmo tempo",
}
const EMERG := {
	"inundacao": {"nome": "INUNDAÇÃO", "tempo": 50.0, "dica": "Fechem as 2 válvulas azuis"}, "portas": {"nome": "PORTAS TRANCADAS", "tempo": 45.0, "dica": "Segure E em uma das barreiras"},
	"apagao": {"nome": "APAGÃO", "tempo": 9999.0, "dica": "Ligue o quadro de luz na Sala da Caldeira"}, "caldeira": {"nome": "CALDEIRA VAI EXPLODIR", "tempo": 65.0, "dica": "2 pessoas nas 2 válvulas da Caldeira ao mesmo tempo"},
	"gravidade": {"nome": "GRAVIDADE FALHOU", "tempo": 25.0, "dica": "Tudo está flutuando! Volta sozinha"}, "controles": {"nome": "COMANDOS INVERTIDOS", "tempo": 15.0, "dica": "Direita é esquerda, frente é trás!"},
	"gas": {"nome": "GÁS DO TONTO", "tempo": 25.0, "dica": "Saia da sala verde ou você desmaia"}, "radio": {"nome": "SEM COMUNICAÇÃO", "tempo": 30.0, "dica": "Lista de tasks, mapa e reunião fora do ar"},
	"terremoto": {"nome": "TERREMOTO", "tempo": 14.0, "dica": "Segure firme!"}, "sono": {"nome": "GÁS DO SONO", "tempo": 60.0, "dica": "Todo mundo em câmera lenta! 2 pessoas nas 2 válvulas da Sala Médica"},
	"festa": {"nome": "FESTA SURPRESA", "tempo": 60.0, "dica": "Ninguém consegue parar de dançar! 2 pessoas nas 2 válvulas do Armazém"},
	"curto": {"nome": "PAINÉIS EM CURTO", "tempo": 35.0, "dica": "Quem mexer nas tasks desta sala leva choque"}, "neblina": {"nome": "FUMAÇA NA USINA", "tempo": 28.0, "dica": "Não dá para ver quem está perto"},
	"alarme": {"nome": "A USINA VAI EXPLODIR", "tempo": 20.0, "dica": "CORRAM TODOS PARA A SALA DA CALDEIRA!"}, "encolher": {"nome": "RAIO ENCOLHEDOR", "tempo": 25.0, "dica": "Todo mundo ficou pequenininho"},
	"piriri": {"nome": "DOR DE BARRIGA", "tempo": 60.0, "dica": "A comida estava estragada! 2 pessoas nas 2 válvulas do Refeitório"}, "malucos": {"nome": "OBJETOS MALUCOS", "tempo": 60.0, "dica": "Cuidado com a cabeça! 2 pessoas nas 2 válvulas da Oficina"},
	"virada": {"nome": "MUNDO DE PONTA-CABEÇA", "tempo": 13.0, "dica": "Sua visão virou"},
	"gosma": {"nome": "CHÃO DE GOSMA", "tempo": 22.0, "dica": "Cuidado, escorrega!"}, "armas": {"nome": "ARMAS SEM ENERGIA", "tempo": 25.0, "dica": "Nenhuma arma de gravidade funciona"},
}
const COM_SALA := ["inundacao", "portas", "gas", "curto"]
## Só desligam com duas pessoas segurando, ao mesmo tempo, as duas válvulas da sala.
const MEIAS := [0, 2]
const EM_DUPLA := {"caldeira": "SalaDaCaldeira", "festa": "Armazem", "sono": "SalaMedica", "piriri": "Refeitorio", "malucos": "Oficina"}
## Fantasma: segundos para poder assombrar de novo, e a que distância.
const RECARGA_SUSTO := 120.0
const ALCANCE_SUSTO := 3.0
const PENA := {"caldeira": 120, "inundacao": 60, "portas": 30}
## O que o sabotador pode estragar em cada sala (duas coisas, cada uma no máximo USOS vezes por partida).
const USOS := 2
const SABOT := {
	"SalaDeControle": [["controles", "Inverter os comandos"], ["terremoto", "Causar terremoto"]], "Armazem": [["gravidade", "Desligar a gravidade"], ["festa", "Festa surpresa"]],
	"SalaMedica": [["gas", "Soltar gás do tonto"], ["sono", "Soltar gás do sono"]], "Deposito": [["portas", "Trancar as portas"], ["curto", "Painéis em curto"]],
	"SalaCentral": [["radio", "Cortar comunicação"], ["alarme", "Alarme falso"]], "Laboratorio": [["gosma", "Gosma no chão"], ["encolher", "Encolher todos"]],
	"SalaDaCaldeira": [["caldeira", "Explodir a caldeira"], ["neblina", "Encher de fumaça"]], "Refeitorio": [["inundacao", "Inundar a sala"], ["piriri", "Estragar a comida"]],
	"Oficina": [["armas", "Descarregar armas"], ["malucos", "Objetos malucos"]], "SalaDeSeguranca": [["apagao", "Apagar as luzes"], ["virada", "Virar a visão"]],
}

var fase := "espera"      # espera, revelacao, jogo, reuniao, fim
var mapa := {}
var pontos := {}
var jogs := {}
var els := {}             # elementos interativos: id -> {tipo, pos, sala, no, alcance}
var tarefas := []         # {i, dono (0 = equipe), tipo, el, sala, feita}
var tempo := 900.0
var progresso := 0.0
var sou_sab := false
var colegas := []
var emergs := {}
var curtos := {}
var corpos := {}
var prog := {}            # progresso das ações em dupla
var recarga_matar := 0.0
var recarga_sab := 0.0
var recarga_susto := 0.0   # fantasma: falta quanto para assombrar de novo
var h_susto := {}
var reunioes_restantes := 1

var camera: Camera3D
var objetos: Node
var hud: Control
var mapa_ui: Control
var minijogo: Control
var reuniao: Node3D
var bots: Node
var ambiente: Environment
var _ui: CanvasLayer
var _foco := ""
var _acao_foco := {}
var _seg := ""            # elemento que estou segurando
var _seg_t := 0.0
var _nuvens := {}
var fotos: Node
var em_cena := false
var cabos := {}            # jogador -> cabo que está puxando
var _chao: Node3D
var _sombras := []
var semente := 1
var _agua := {}
var _lanterna: OmniLight3D
var _luzes := []
var _pausa: Control

var h_sabs := []
var h_aberta := {}          # painel que cada um abriu, e quando
var h_armadilha := {}
var h_matar := {}
var h_sabotar := 0.0
var h_usos := {}
var h_pulso := 0.0
var usos := {}             # sabotagens que já gastei (só o sabotador sabe)
var h_segurando := {}
var h_reunioes := {}
var h_prox_emerg := 60.0
var h_t := 0.0
var h_votos := {}
var h_energia := {}         # gerador (número da task) -> energia
var h_gas := {}


func _ready() -> void:
	if not Rede.conectado(): get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn"); set_process(false); set_physics_process(false); return
	mapa = JSON.parse_string(FileAccess.get_file_as_string("res://dados/mapa.json")); pontos = JSON.parse_string(FileAccess.get_file_as_string("res://dados/pontos.json"))
	ambiente = preload("res://scripts/ambiente.gd").criar(self)
	var m: Node3D = load("res://scenes/map.tscn").instantiate(); m.name = "Map"; add_child(m)
	for l in m.find_children("*", "Label3D", true, false):
		if l.is_in_group("room_labels"): l.visible = false
	_fechar_mapa_solido(m)
	_luzes = m.find_children("*", "OmniLight3D", true, false)
	_montar()
	objetos = preload("res://scripts/objetos.gd").new(); objetos.name = "Objetos"; add_child(objetos); objetos.iniciar(self, self)
	camera = preload("res://scripts/camera_jogo.gd").new(); add_child(camera)
	var ids := Rede.jogadores.keys(); ids.sort()
	for k in ids.size():
		var j: CharacterBody3D = JOG.instantiate(); j.configurar(ids[k], Rede.jogadores[ids[k]]); add_child(j); jogs[ids[k]] = j
		var a := TAU * k / ids.size(); j.posicionar(Vector3(sin(a) * 6.3, 0.05, _cz() + cos(a) * 6.3), a); j.armar(true); j.fator_vel = Rede.regras.velocidade / 100.0; j.arma.objetos = objetos
	fotos = preload("res://scripts/retratos.gd").new(); add_child(fotos)
	for id in ids: fotos.tirar(id, Rede.jogadores[id])
	if eu(): eu().camera = camera; camera.seguir(eu())
	_lanterna = OmniLight3D.new(); _lanterna.light_energy = 1.5; _lanterna.omni_range = 6.5; _lanterna.omni_attenuation = 1.3; _lanterna.light_color = Color("ffe9c4"); _lanterna.visible = false; add_child(_lanterna)
	_ui = CanvasLayer.new(); add_child(_ui)
	hud = preload("res://scripts/hud.gd").new(); hud.p = self; _ui.add_child(hud)
	reuniao = preload("res://scripts/reuniao.gd").new(); reuniao.p = self; reuniao.name = "Reuniao"; add_child(reuniao)
	if Rede.anfitriao(): bots = preload("res://scripts/bots.gd").new(); bots.p = self; add_child(bots)
	reunioes_restantes = Rede.regras.reunioes; tempo = Rede.regras.tempo_partida * 60.0
	Som.musica("partida"); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Rede.cena_pronta()
	if Rede.anfitriao(): _comecar()


func _cz() -> float: return mapa.salas.SalaCentral.centro[1]
func jogador(id: int) -> Node3D: return jogs.get(id)
func eu() -> CharacterBody3D: return jogs.get(Rede.meu_id())
func vivos_nos() -> Array: return jogs.values().filter(func(j): return j.vivo)
func sala_de(p: Vector3) -> String:
	for r in mapa.salas:
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _poli(r)): return r
	return ""
var _polis := {}
func _poli(r: String) -> PackedVector2Array:
	if not _polis.has(r):
		var q := PackedVector2Array()
		for v in mapa.salas[r].poli: q.append(Vector2(v[0], v[1]))
		_polis[r] = q
	return _polis[r]
## A parte alta das paredes é só uma folha fina: atrás dela vai um bloco grosso e invisível, e os corredores ganham teto.
func _fechar_mapa_solido(m: Node3D) -> void:
	var corpo := StaticBody3D.new(); corpo.name = "Fechamento"; add_child(corpo)
	var poe := func(ps: PackedVector3Array) -> void: var c := ConvexPolygonShape3D.new(); c.points = ps; var n := CollisionShape3D.new(); n.shape = c; corpo.add_child(n)
	for w in m.find_children("ParedesAltas", "MeshInstance3D", true, false):
		var f: PackedVector3Array = w.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i]).normalized() # aponta para dentro da sala
			if n.length() < 0.5 or absf(n.y) > 0.1: continue
			var ps := PackedVector3Array(); for k in 3: ps.append(w.global_transform * f[i + k]); ps.append(w.global_transform * (f[i + k] - n * 0.7))
			poe.call(ps)
	for q in mapa.corredores: # teto dos corredores
		var pol := _pol_corredor(q)
		for c in Geometry2D.decompose_polygon_in_convex(pol):
			var ps := PackedVector3Array(); for v in c: ps.append(Vector3(v.x, 5.4, v.y)); ps.append(Vector3(v.x, 7.2, v.y))
			poe.call(ps)
	var t := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(170, 2, 120); t.shape = b; t.position.y = 8.25; corpo.add_child(t) # por cima de tudo

func _pol_corredor(q) -> PackedVector2Array:
	var r := PackedVector2Array(); for v in (q.poli if q is Dictionary else q): r.append(Vector2(v[0], v[1]))
	return r

## O ponto está dentro de alguma sala ou corredor? (com folga da largura de uma pessoa)
var _areas: Array = []
func dentro(v: Vector3) -> bool:
	if v.y > 7.2 or v.y < -1.0: return false
	if _areas.is_empty():
		for r in mapa.salas: _areas.append(Geometry2D.offset_polygon(_poli(r), 0.25)[0])
		for q in mapa.corredores: _areas.append(Geometry2D.offset_polygon(_pol_corredor(q), 0.25)[0])
	var p := Vector2(v.x, v.z)
	for a in _areas: if Geometry2D.is_point_in_polygon(p, a): return true
	return false

func nome_sala(r: String) -> String: return titulo(r).capitalize().replace(" De ", " de ").replace(" Da ", " da ")
func titulo(r: String) -> String: return mapa.salas[r].titulo if mapa.salas.has(r) else ""

# ================= montagem =================
func _movel(nome: String, p: Vector3, ry: float) -> Node3D:
	var n: Node3D = load("res://moveis/%s.scn" % nome).instantiate(); n.position = p; n.rotation.y = ry; add_child(n); return n

func _el(id: String, tipo: String, p: Vector3, sala: String, no: Node3D, alcance := 2.3) -> void: els[id] = {"tipo": tipo, "pos": p, "sala": sala, "no": no, "alcance": alcance}

func _placa(p: Vector3, txt: String, cor := T.AMARELO, tam := 0.004) -> Label3D:
	var l := Label3D.new(); l.text = txt; l.position = p; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 64; l.pixel_size = tam; l.outline_size = 16; l.modulate = cor; add_child(l); return l

func _montar() -> void:
	var P := func(d: Dictionary) -> Vector3: return Vector3(d.p[0], 0, d.p[1])
	var N := func(d: Dictionary) -> Vector3: return Vector3(sin(d.ry), 0, cos(d.ry))
	for i in pontos.tarefas.size():
		var d: Dictionary = pontos.tarefas[i]; var b: Vector3 = P.call(d) + N.call(d) * 0.5; _el("t%d" % i, "tarefa", b + N.call(d) * 0.4, d.sala, _movel("terminal", b, d.ry))
	for i in pontos.cabos.size():
		var d: Dictionary = pontos.cabos[i]; var rega: bool = d.sala in REGA; var a: Vector3 = P.call(d.a) + N.call(d.a) * 0.6; var b: Vector3 = P.call(d.b) + N.call(d.b) * 0.6
		_el("k%d" % i, "tarefa", a + N.call(d.a) * 0.3, d.sala, _movel("torneira" if rega else "carretel", a, d.a.ry)); els["k%d" % i].puxa = "mangueira" if rega else "cabo"; _el("k%db" % i, "encaixe", b + N.call(d.b) * 0.3, d.sala, _movel("planta_sede" if rega else "tomada", b, d.b.ry))
	for i in pontos.altos.size():
		var d: Dictionary = pontos.altos[i]; var b: Vector3 = P.call(d); var y := altura_de(i); _movel("plataforma", b + Vector3(0, y - 4.4, 0), d.ry).add_to_group("so_com_amigo"); var n := _movel("alavanca", b + N.call(d) * 0.5 + Vector3(0, y, 0), d.ry); _el("alto%d" % i, "alto", b + N.call(d) * 0.8 + Vector3(0, y, 0), d.sala, n)
	for i in pontos.dutos.size(): var d: Dictionary = pontos.dutos[i]; _el("d%d" % i, "duto", P.call(d) + N.call(d) * 0.4, d.sala, _movel("duto", P.call(d), d.ry), 2.6); els["d%d" % i].ry = d.ry
	for i in pontos.valvulas.size(): var d: Dictionary = pontos.valvulas[i]; _el("v%d" % i, "valvula", P.call(d) + N.call(d) * 0.4, d.sala, _movel("valvula", P.call(d), d.ry))
	var dj: Dictionary = pontos.disjuntor; _el("disj", "disjuntor", P.call(dj) + N.call(dj) * 0.4, dj.sala, _movel("disjuntor", P.call(dj) + N.call(dj) * 0.15, dj.ry)); _placa(P.call(dj) + N.call(dj) * 0.3 + Vector3(0, 2.6, 0), "QUADRO DE LUZ", T.AMARELO, 0.0032)
	for z in pontos.zonas: # o reator começa na Caldeira; se cair na partida, muda para a sala sorteada
		if z.sala == "SalaDaCaldeira": _movel("cofre", P.call(z), 0.0).name = "Cofre"; break
	var sh := preload("res://materials/barreira.gdshader")
	for i in mapa.passagens.size():
		var o: Dictionary = mapa.passagens[i]; var d := Vector3(o.dir[0], 0, o.dir[1]); var p := Vector3(o.p[0], 0, o.p[1]) - d * 0.45
		var b := StaticBody3D.new(); b.position = p; b.rotation.y = atan2(d.x, d.z); b.collision_layer = 0; b.visible = false; add_child(b)
		var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(5.8, 4.4, 0.3); c.shape = bx; c.position.y = 2.1; b.add_child(c)
		var mi := MeshInstance3D.new(); var qd := QuadMesh.new(); qd.size = Vector2(5.0, 4.1); mi.mesh = qd; mi.position.y = 2.05; var mt := ShaderMaterial.new(); mt.shader = sh; mi.material_override = mt; b.add_child(mi); _el("p%d" % i, "porta", p, o.sala, b, 3.4)
		# sombra que esconde a sala de quem está fora dela
		var so := MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = Vector2(6.4, 6.0); so.mesh = sq; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.albedo_color = Color(0.01, 0.012, 0.03, 0.0); sm.render_priority = 20; sm.disable_fog = true
		so.material_override = sm; so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; so.position = p + Vector3.UP * 2.9; so.rotation.y = atan2(d.x, d.z); so.visible = false; add_child(so); _sombras.append({"no": so, "sala": o.sala, "p": p, "a": 0.0})
	_el("botao", "botao", Vector3(mapa.salas.SalaCentral.centro[0], 0, _cz()), "SalaCentral", null, 6.2)


# ================= início (anfitrião) =================
func _comecar() -> void:
	var limite := Time.get_ticks_msec() + 25000
	while not Rede.todos_carregados() and Time.get_ticks_msec() < limite: await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.4).timeout
	var ids := jogs.keys(); ids.shuffle(); var n := clampi(Rede.regras.sabotadores, 1, 2 if ids.size() >= 7 else 1); h_sabs = ids.slice(0, n)
	var lista := _sortear_tarefas()
	for id in jogs: h_reunioes[id] = Rede.regras.reunioes; h_matar[id] = 20.0
	h_sabotar = 0.0; h_prox_emerg = Rede.regras.emergencia * randf_range(0.6, 1.1)
	for id in jogs:
		if not jogs[id].bot:
			var s: bool = id in h_sabs
			if id == 1: _papel(s, h_sabs if s else [], n)
			else: _papel.rpc_id(id, s, h_sabs if s else [], n)
	_iniciar_jogo.rpc(lista, randi_range(1, 999999)); _progresso()
	await get_tree().create_timer(15.0).timeout
	if fase == "revelacao": _liberar.rpc()

func _sortear_tarefas() -> Array:
	var duplas := _sortear_duplas(); var ocupados := {}; for t in duplas: ocupados[t.el] = 1; ocupados[t.get("el2", "")] = 1
	var poco := []
	for id in els:
		if els[id].tipo == "tarefa" and not ocupados.has(id): poco.append([id, els[id].puxa if els[id].has("puxa") else TIPOS_SALA[els[id].sala].pick_random()])
	var res := []; var fios := poco.filter(func(q): return q[1] in PUXAR); fios.shuffle(); var nf := 0
	for id in jogs:
		poco.shuffle(); var usados := {}; var n := 0
		if fios.size() > 0 and Rede.regras.tarefas >= 2: # todo mundo ganha uma task de puxar pela sala
			var q: Array = fios[nf % fios.size()]; nf += 1; usados[q[0]] = q[1]; n = 1; res.append({"i": res.size(), "dono": id, "tipo": q[1], "el": q[0], "sala": els[q[0]].sala, "feita": false})
		if Rede.regras.tarefas >= 3: # e uma de pendrive: baixa em uma sala, envia em outra
			var pn := poco.filter(func(q): return els[q[0]].tipo == "tarefa" and not els[q[0]].has("puxa") and not usados.has(q[0])); var a: String = pn[0][0] if pn.size() > 1 else ""
			for q in pn:
				if a != "" and els[q[0]].sala != els[a].sala: usados[a] = "pendrive"; usados[q[0]] = "pendrive"; n += 1; res.append({"i": res.size(), "dono": id, "tipo": "pendrive", "el": a, "el2": q[0], "etapa": 0, "sala": els[a].sala, "feita": false}); break
		for volta in 2: # primeiro sem repetir tipo
			for q in poco:
				if n >= Rede.regras.tarefas: break
				if usados.has(q[0]) or (volta == 0 and q[1] in usados.values()): continue
				usados[q[0]] = q[1]; n += 1; res.append({"i": res.size(), "dono": id, "tipo": q[1], "el": q[0], "sala": els[q[0]].sala, "feita": false})
	for t in duplas: t.i = res.size(); res.append(t)
	return res

## Tasks de dupla: cada pessoa ganha as suas, com parceiros diferentes, em salas sorteadas. Ninguém tem a mesma lista.
func _sortear_duplas() -> Array:
	var ids := jogs.keys(); ids.shuffle(); var n := mini(ids.size() * int(Rede.regras.tarefas_coop) / 2, 12); var res := []
	if ids.size() < 2: return res
	var pares := []
	for k in n: pares.append([ids[k % ids.size()], ids[(k + 1 + k / ids.size()) % ids.size()]])
	pares.shuffle(); pares.sort_custom(func(a, b): return _com_gente(a) and not _com_gente(b)) # quem tem gente de verdade escolhe primeiro
	var poco := ["cofre", "casal", "casal", "gerador", "gerador", "cego", "cego"]; for i in pontos.altos.size(): poco.append("alto%d" % i)
	poco.shuffle()
	for i in poco.size(): if poco[i].begins_with("alto"): poco.push_front(poco.pop_at(i)); break # pelo menos uma alavanca, que é a marca do jogo
	var paineis := els.keys().filter(func(q): return els[q].tipo == "tarefa" and not els[q].has("puxa")); paineis.shuffle(); var restam := {}; var usadas := {}
	for q in paineis: restam[els[q].sala] = restam.get(els[q].sala, 0) + 1
	var pega := func(fora: String) -> String: # painel na sala menos usada, deixando pelo menos um para as tasks de uma pessoa
		var m := ""
		for q in paineis:
			var sl: String = els[q].sala
			if sl == fora or restam[sl] < 2: continue
			if m == "" or usadas.get(sl, 0) < usadas.get(els[m].sala, 0): m = q
		if m != "": paineis.erase(m); restam[els[m].sala] -= 1; usadas[els[m].sala] = usadas.get(els[m].sala, 0) + 1
		return m
	for par in pares:
		var c: String = poco.pop_front() if _com_gente(par) and not poco.is_empty() else ["gerador", "cego"].pick_random() # dois robôs só fazem as de painel
		var t := {"i": 0, "dono": 0, "dupla": par, "tipo": c, "feita": false}
		if c.begins_with("alto"): t.tipo = "meia" if altura_de(int(c.substr(4))) < 4.0 else "altura"; t.el = c; t.sala = els[c].sala; usadas[t.sala] = usadas.get(t.sala, 0) + 1
		elif c in ["cofre", "casal"]:
			var salas: Array = mapa.salas.keys().filter(func(q): return not usadas.has(q) and _serve_zona(q, c))
			if salas.is_empty(): continue
			t.sala = salas.pick_random(); usadas[t.sala] = 1; var z := _zonas_de(t.sala); z.shuffle(); t.pos = z[0]; t.pos2 = z[1]; t.el = "z%d" % res.size(); t.el2 = "" if c == "cofre" else t.el + "b"
			if c == "cofre": _mudar_reator(t.pos2)
		else:
			t.el = pega.call("")
			if t.el == "": continue
			t.sala = els[t.el].sala; t.el2 = pega.call(t.sala)
			if t.el2 == "": continue
		res.append(t)
	return res
func _com_gente(par: Array) -> bool: return par.any(func(q): return jogs.has(q) and not jogs[q].bot)
func _zonas_de(sl: String) -> Array: return pontos.zonas.filter(func(z): return z.sala == sl).map(func(z): return Vector3(z.p[0], 0, z.p[1]))
func _serve_zona(sl: String, c: String) -> bool:
	var z := _zonas_de(sl)
	if z.size() < 2 or z[0].distance_to(z[1]) < (4.5 if c == "cofre" else 3.2): return false
	return c == "cofre" or objetos.lista.filter(func(o): return not o.pesado and sala_de(o.global_position) == sl).size() >= 2
func _mudar_reator(v: Vector3) -> void:
	for o in objetos.lista:
		if o.pesado: var de: Vector3 = o.global_position; o.global_transform = Transform3D(Basis(), v + Vector3.UP * 0.05); o.linear_velocity = Vector3.ZERO; o.sleeping = false; if bots: bots.mudou_obstaculo(de, v)

## Em cada computador: põe no lugar os painéis, círculos e placas das duplas sorteadas.
func _montar_duplas() -> void:
	for t in tarefas:
		if t.dono != 0: continue
		if t.tipo == "casal": for k in 2: _el(t["el2" if k else "el"], "zona", t["pos2" if k else "pos"], t.sala, _movel("maca_exame", t["pos2" if k else "pos"], 0))
		elif t.tipo == "cofre": _el(t.el, "zona", t.pos, t.sala, _movel("zona", t.pos, 0))
		elif t.tipo in ["gerador", "cego"]:
			for k in 2:
				var e: Dictionary = els[t["el2" if k else "el"]]; e.tipo = "especial"; e.papel = [["pedal", "chave"], ["cego", "guia"]][int(t.tipo == "cego")][k]
				var outra := nome_sala(els[t["el" if k else "el2"]].sala); e.outra = outra
				e.placa = _placa(e.pos + Vector3(0, 2.45, 0), {"pedal": "GERADOR\nchave: %s", "chave": "CHAVE\ngerador: %s", "cego": "LABIRINTO\nmapa: %s", "guia": "MAPA\nlabirinto: %s"}[e.papel] % outra, T.AMARELO, 0.0028)
	_marcar_zonas()

## Nome da task com os detalhes sorteados (onde fica a outra parte e quem é o parceiro).
func nome_tarefa(t: Dictionary) -> String:
	var n: String = NOMES[t.tipo]
	if t.tipo == "pendrive": return "Baixar arquivos no pendrive (levar para: %s)" % nome_sala(els[t.el2].sala) if t.etapa == 0 else "Colocar o pendrive e enviar os arquivos"
	if t.dono != 0: return n
	if t.tipo == "gerador": n += " (%s)" % nome_sala(els[t.el2].sala)
	elif t.tipo == "cego": n += ", mapa: %s" % nome_sala(els[t.el2].sala)
	var com: Array = t.dupla.filter(func(q): return q != Rede.meu_id()).map(func(q): return str(Rede.jogadores.get(q, {}).get("nome", "?")))
	return n + "  -  com " + " e ".join(com)
func minha_dupla(t: Dictionary) -> bool: return t.dono == 0 and Rede.meu_id() in t.dupla and not t.get("fora", false)

@rpc("authority", "reliable")
func _papel(s: bool, outros: Array, total: int) -> void: sou_sab = s; colegas = outros; hud.total_sabs = total

@rpc("authority", "call_local", "reliable")
func _iniciar_jogo(l: Array, sem: int) -> void:
	tarefas = l; fase = "revelacao"; semente = sem; _montar_duplas()
	hud.visible = false; em_cena = true; Som.musica(""); var v := []
	for id in jogs: v.append(jogs[id].info)
	var c := preload("res://scripts/cena_final.gd").new(); add_child(c); c.tocar("abertura", v, [], ambiente, _ui); await c.acabou
	c.desfazer(); em_cena = false; camera.current = true; hud.visible = true; hud.revelar_papel(); Som.tocar("papel"); Som.musica("partida")
	if fase == "jogo": hud.esconder_papel()

func _marcar_zonas() -> void:
	for t in tarefas:
		if not t.has("dupla"): continue
		var on: bool = t.dono == 0 and not t.feita and not t.get("fora", false)
		for k in ["el", "el2"]:
			var e: Dictionary = els.get(t.get(k, ""), {})
			if e.is_empty(): continue
			if e.tipo == "zona": e.no.visible = on
			elif e.has("placa"): e.placa.visible = on

@rpc("authority", "call_local", "reliable")
func _liberar() -> void:
	fase = "jogo"; hud.esconder_papel(); recarga_matar = 20.0; recarga_sab = 0.0

# ================= laço =================
func _process(delta: float) -> void:
	var j := eu()
	if fase == "jogo": tempo = maxf(tempo - delta, 0.0)
	recarga_matar = maxf(recarga_matar - (delta if fase == "jogo" else 0.0), 0.0); recarga_sab = maxf(recarga_sab - (delta if fase == "jogo" else 0.0), 0.0)
	recarga_susto = maxf(recarga_susto - delta, 0.0)
	for t in emergs: emergs[t].resta = maxf(emergs[t].resta - (delta if fase == "jogo" else 0.0), 0.0)
	_visual_emerg(delta); _escurecer(delta)
	if j == null: return
	if j.no_duto >= 0 and fase == "jogo" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # para clicar nas setas
	var ocupado: bool = minijogo != null or _pausa != null or hud.chat.escrevendo
	j.parado = fase != "jogo" or ocupado
	_foco = ""; _acao_foco = {}
	if fase == "jogo" and not ocupado and not j.atordoado: _procurar(j)
	if fase == "jogo": _segurar(j, delta)


func _procurar(j: CharacterBody3D) -> void:
	if j.no_duto >= 0: return
	var melhor := 1e9; var frente := -camera.global_basis.z; var f2 := Vector2(frente.x, frente.z).normalized(); var jp := j.global_position
	for id in els:
		var e: Dictionary = els[id]; var d := Vector2(e.pos.x - jp.x, e.pos.z - jp.z); var l := d.length()
		if l > e.alcance or absf(e.pos.y - jp.y) > 2.0: continue
		if l > 1.0 and d.normalized().dot(f2) < 0.35: continue
		var a := _acao(id, e)
		if a.is_empty(): continue
		var nota: float = l - (4.0 if e.tipo == "corpo" else 0.0) + (3.0 if e.tipo == "botao" else 0.0)
		if nota < melhor: melhor = nota; _foco = id; _acao_foco = a
	if j.vivo or recarga_susto > 0.0: return
	for o in vivos_nos(): # fantasma perto de alguém vivo
		var l: float = o.global_position.distance_to(jp)
		if o.no_duto < 0 and l < ALCANCE_SUSTO and l < melhor: melhor = l; _foco = "susto%d" % o.id; _acao_foco = {"texto": "ASSOMBRAR " + str(o.info.nome).to_upper(), "modo": "toque"}


func minha_tarefa(el: String) -> Dictionary:
	for t in tarefas:
		if t.el == el and t.dono == Rede.meu_id() and not t.feita: return t
	return {}
## Metade das alavancas fica a meia altura (um amigo basta); as outras são altas (precisa de dois).
func altura_de(i: int) -> float: return 3.2 if i in MEIAS else 4.4
func coop_de(el: String) -> Dictionary:
	for t in tarefas:
		if t.dono == 0 and (t.el == el or t.get("el2", "") == el) and not t.feita and not t.get("fora", false): return t
	return {}

## O que posso fazer neste elemento agora: {texto, modo, tempo, grupo}.
func _acao(id: String, e: Dictionary) -> Dictionary:
	var j := eu(); var vivo: bool = j.vivo
	match e.tipo:
		"tarefa":
			var t := minha_tarefa(id)
			if cabos.has(Rede.meu_id()): return {"texto": "Guardar o cabo" if cabos[Rede.meu_id()].tipo == "cabo" else "Guardar a mangueira", "modo": "toque"} if cabos[Rede.meu_id()].el == id else {}
			if t.is_empty() or _chao != null: return {}
			if curtos.get(id, 0) > Time.get_ticks_msec(): return {"texto": "EM CURTO! Espere um pouco", "modo": "nada"}
			return {"texto": nome_tarefa(t), "modo": "toque"}
		"encaixe": if cabos.has(Rede.meu_id()) and cabos[Rede.meu_id()].el + "b" == id: return {"texto": "LIGAR O CABO" if cabos[Rede.meu_id()].tipo == "cabo" else "REGAR A PLANTA", "modo": "toque"}
		"alto": if (vivo and not coop_de(id).is_empty()) or (not vivo and not minha_tarefa(id).is_empty()): return {"texto": "Segure para puxar a alavanca", "modo": "segurar", "tempo": 3.0}
		"especial":
			if not vivo: return {}
			var t := coop_de(id)
			if t.is_empty(): return {}
			match e.papel:
				"pedal": return {"texto": "Aperte sem parar para pedalar o gerador! (chave: %s)" % e.outra, "modo": "pedal", "grupo": "e%d" % t.i}
				"chave": return {"texto": "Segure a chave (alguém pedala: %s)" % e.outra, "modo": "coop", "grupo": "g%d" % t.i}
				"cego": return {"texto": "Entrar no labirinto invisível (mapa: %s)" % e.outra, "modo": "toque"}
				"guia": return {"texto": "Ver o mapa e guiar pelas setas (labirinto: %s)" % e.outra, "modo": "toque"}
		"valvula":
			if not vivo: return {}
			for k in EM_DUPLA: if emergs.has(k) and e.sala == EM_DUPLA[k]: return {"texto": "Segure a válvula (outra pessoa segura a outra)", "modo": "coop", "grupo": k}
			if emergs.has("inundacao") and emergs.inundacao.sala == e.sala and not id in emergs.inundacao.feitas: return {"texto": "Segure para fechar a válvula", "modo": "segurar", "tempo": 3.0}
		"disjuntor": if vivo and emergs.has("apagao"): return {"texto": "Segure para religar a luz", "modo": "segurar", "tempo": 4.0}
		"porta": if vivo and emergs.has("portas") and emergs.portas.sala == e.sala: return {"texto": "Segure para destravar", "modo": "segurar", "tempo": 5.0}
		"duto": if vivo and sou_sab: return {"texto": "Entrar no duto", "modo": "toque"}
		"corpo": if vivo: return {"texto": "DENUNCIAR O CORPO", "modo": "toque"}
		"botao":
			if vivo and reunioes_restantes > 0 and not emergs.has("caldeira") and not emergs.has("radio") and Vector2(j.global_position.x - e.pos.x, j.global_position.z - e.pos.z).length() > 4.2: return {"texto": "Reunião de emergência (%d)" % reunioes_restantes, "modo": "segurar", "tempo": 1.2}
	return {}


func _segurar(j: CharacterBody3D, delta: float) -> void:
	var quer := ""
	if _foco != "" and _acao_foco.modo in ["segurar", "coop"] and Input.is_action_pressed("interagir"): quer = _foco
	if quer != _seg:
		if _seg != "": _pedir("h_segurar", [_seg, false])
		_seg = quer; _seg_t = 0.0
		if _seg != "" and _acao_foco.modo == "coop": _pedir("h_segurar", [_seg, true])
	if _seg != "" and _acao_foco.modo == "segurar":
		_seg_t += delta
		if _seg_t >= _acao_foco.tempo: _pedir("h_segurou", [_seg]); _seg_t = -99.0
	hud.barra_acao = prog.get(_acao_foco.grupo, 0.0) if not _acao_foco.is_empty() and _acao_foco.modo in ["coop", "pedal"] else (clampf(_seg_t / _acao_foco.tempo, 0.0, 1.0) if _seg != "" and _seg_t > 0.0 else -1.0)
	hud.dica = _acao_foco.get("texto", ""); hud.dica_tecla = _acao_foco.get("modo", "nada") != "nada"

func _unhandled_input(e: InputEvent) -> void:
	var j := eu()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if mapa_ui: _fechar_mapa()
		elif minijogo: minijogo.cancelar()
		elif _pausa: _fechar_pausa()
		else: _abrir_pausa()
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and minijogo == null and mapa_ui == null and _pausa == null and fase == "jogo": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if fase != "jogo" or j == null: return
	if j.no_duto >= 0:
		if e.is_action_pressed("interagir"): _pedir("h_duto_sair", [])
		elif e.is_action_pressed("esquerda") or e.is_action_pressed("ui_left"): _pedir("h_duto_ir", [0])
		elif e.is_action_pressed("direita") or e.is_action_pressed("ui_right"): _pedir("h_duto_ir", [1])
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var lg: float = get_viewport().get_visible_rect().size.x
			if e.position.x < lg * 0.24: _pedir("h_duto_ir", [0])
			elif e.position.x > lg * 0.76: _pedir("h_duto_ir", [1])
		if not e.is_action_pressed("mapa"): return
	if e.is_action_pressed("mapa"):
		if mapa_ui: _fechar_mapa()
		elif minijogo == null and _pausa == null: _abrir_mapa()
	elif e.is_action_pressed("interagir") and _foco != "" and _acao_foco.modo == "toque": _usar(_foco)
	elif e.is_action_pressed("interagir") and _foco != "" and _acao_foco.modo == "pedal": _pedir("h_pedala", [_foco]); Som.tocar("clique", 0.0, 0.7 + prog.get(_acao_foco.grupo, 0.0))
	elif e.is_action_pressed("matar") and sou_sab and j.vivo and recarga_matar <= 0.0:
		var v = vitima()
		if v: _pedir("h_mata", [v.id])


## Vítima ao alcance do sabotador local.
func vitima() -> Node3D:
	var j := eu(); var m: Node3D = null; var d := 2.6
	for o in vivos_nos():
		if o == j or o.id in colegas or o.no_duto >= 0: continue
		var l: float = o.global_position.distance_to(j.global_position)
		if l < d: d = l; m = o
	return m


func _usar(id: String) -> void:
	if id.begins_with("susto"): _pedir("h_assombra", [int(id.substr(5))]); return
	var e: Dictionary = els[id]
	match e.tipo:
		"tarefa": _pedir("h_abrir", [id])
		"encaixe": _pedir("h_liga", [])
		"especial": _abrir_minijogo(e.papel, id)
		"duto": _pedir("h_duto", [int(id.substr(1))])
		"corpo": _pedir("h_reuniao", [int(id.substr(5))])

@rpc("authority", "reliable")
func _pode_abrir(id: String) -> void:
	var t := minha_tarefa(id)
	if t.is_empty() or fase != "jogo": return
	if t.tipo == "chao":
		if _chao: return
		_chao = preload("res://scripts/chao_maluco.gd").new(); _chao.p = self; _chao.sala = t.sala; _chao.volta = els[id].pos; add_child(_chao); hud.aviso("Corra e pise em cada quadrado aceso!", T.VERDE)
		_chao.terminou.connect(func(ok: bool): _chao.queue_free(); _chao = null; if ok: _concluir_minha(id))
	elif t.tipo == "pendrive": _abrir_minijogo("enviar" if t.etapa else "baixar", id)
	else: _abrir_minijogo(t.tipo, id)

func _abrir_minijogo(tipo: String, el: String) -> void:
	if minijogo: return
	minijogo = preload("res://scripts/minijogos.gd").new(); minijogo.tipo = tipo; minijogo.p = self; minijogo.el = el; minijogo.ti = coop_de(el).get("i", -1); minijogo.semente = semente + maxi(minijogo.ti, 0) * 37; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _ui.add_child(minijogo)
	minijogo.terminou.connect(func(ok: bool):
		_fechar_minijogo()
		if ok and tipo == "cego": _pedir("h_labirinto", [el])
		elif ok: _concluir_minha(el))

func _fechar_minijogo() -> void:
	if minijogo: minijogo.queue_free(); minijogo = null
	if fase == "jogo": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _concluir_minha(el: String) -> void:
	var t := minha_tarefa(el)
	if not t.is_empty(): _pedir("h_concluir", [t.i])

func _abrir_mapa() -> void:
	if emergs.has("radio") and not sou_sab: hud.aviso("Mapa fora do ar", T.VERMELHO); return
	mapa_ui = preload("res://scripts/mapa.gd").new(); mapa_ui.p = self; _ui.add_child(mapa_ui)
	if sou_sab: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _fechar_mapa() -> void:
	if mapa_ui: mapa_ui.queue_free(); mapa_ui = null
	if fase == "jogo" and minijogo == null: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _abrir_pausa() -> void:
	var w := T.janela("PAUSA", Vector2(420, 0)); _pausa = w[0]; _ui.add_child(_pausa); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	w[1].add_child(T.botao("Continuar", _fechar_pausa, 0, 20)); w[1].add_child(T.botao("Configurações", func(): _ui.add_child(preload("res://scripts/configuracoes.gd").new()), 0, 20)); w[1].add_child(T.botao("Sair da partida", Rede.sair, 0, 20))
func _fechar_pausa() -> void:
	if _pausa: _pausa.queue_free(); _pausa = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if fase in ["jogo", "revelacao"] and minijogo == null and mapa_ui == null else Input.MOUSE_MODE_VISIBLE

# ================= pedidos ao anfitrião =================
## Todo pedido passa por aqui: o anfitrião executa h_*(quem, ...).
const PEDIDOS := ["h_segurar", "h_segurou", "h_abrir", "h_concluir", "h_duto", "h_duto_sair", "h_duto_ir", "h_mata", "h_reuniao", "h_sabota", "h_vota", "h_labirinto", "h_pedala", "h_liga", "h_seta", "h_cego", "h_assombra"]
func _pedir(f: String, args: Array) -> void:
	if Rede.anfitriao(): callv(f, [Rede.meu_id()] + args)
	else: _pedido.rpc_id(1, f, args)

@rpc("any_peer", "reliable")
func _pedido(f: String, args: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not Rede.anfitriao(): return
	# coisas que o jogo normal nunca pede
	if not f in PEDIDOS: Guarda.expulsar(id, "comando que não existe no jogo"); return
	if f in ["h_mata", "h_sabota", "h_duto"] and h_sabs.size() > 0 and not id in h_sabs: Guarda.expulsar(id, "tentar agir como sabotador sem ser"); return
	if f in PEDIDOS and jogs.has(id) and args.size() == get_method_argument_count(f) - 1: callv(f, [id] + args)

func _perto(id: int, el: String, folga := 2.5) -> bool:
	return els.has(el) and jogs.has(id) and jogs[id].global_position.distance_to(els[el].pos) < els[el].alcance + folga

## O fantasma assombra: só a vítima ouve. Depois precisa esperar RECARGA_SUSTO.
func h_assombra(id: int, alvo: int) -> void:
	if fase != "jogo" or jogs[id].vivo or not jogs.has(alvo) or not jogs[alvo].vivo or Time.get_ticks_msec() < h_susto.get(id, 0): return
	if jogs[id].global_position.distance_to(jogs[alvo].global_position) > ALCANCE_SUSTO + 1.5: return
	h_susto[id] = Time.get_ticks_msec() + int(RECARGA_SUSTO * 1000.0) - 1000
	if alvo == 1: _buuu()
	elif jogs[alvo].bot: bots.assustar(alvo)
	else: _buuu.rpc_id(alvo)
	if id == 1: _assombrei(alvo)
	elif not jogs[id].bot: _assombrei.rpc_id(id, alvo)
@rpc("authority", "reliable")
func _buuu() -> void: Som.tocar("buu", 3.0)
@rpc("authority", "reliable")
func _assombrei(alvo: int) -> void: recarga_susto = RECARGA_SUSTO; hud.aviso("Você assombrou %s!" % (jogs[alvo].info.nome if jogs.has(alvo) else "?"), T.LINHA)

func h_segurar(id: int, el: String, on: bool) -> void:
	if not h_segurando.has(el): h_segurando[el] = {}
	if on and fase == "jogo" and _perto(id, el) and jogs[id].vivo and not jogs[id].atordoado: h_segurando[el][id] = true
	else: h_segurando[el].erase(id)

func h_segurou(id: int, el: String) -> void:
	if fase != "jogo" or not _perto(id, el): return
	if not jogs[id].vivo: # fantasma: só puxa a alavanca do alto que ficou para ele, e precisa voar até lá
		if els[el].tipo == "alto" and absf(jogs[id].global_position.y - els[el].pos.y) < 2.3:
			for t in tarefas: if t.dono == id and t.el == el and not t.feita: _conclui(id, t.i); return
		return
	match els[el].tipo:
		"valvula":
			if emergs.has("inundacao") and emergs.inundacao.sala == els[el].sala and not el in emergs.inundacao.feitas:
				_valvula.rpc(el)
				if emergs.inundacao.feitas.size() >= 2: _fim_emerg.rpc("inundacao", true)
		"disjuntor": if emergs.has("apagao"): _fim_emerg.rpc("apagao", true)
		"porta": if emergs.has("portas") and emergs.portas.sala == els[el].sala: _fim_emerg.rpc("portas", true)
		"botao": h_reuniao(id, 0)
		"alto":
			var t := coop_de(el)
			if t.is_empty(): return
			if Time.get_ticks_msec() > jogs[id].carona_ate: _recado(id, "Travada! Suba agarrando um móvel que um amigo está segurando"); return
			_feita.rpc(t.i); _progresso(); _verificar()

func h_abrir(id: int, el: String) -> void:
	if fase != "jogo" or not _perto(id, el): return
	if h_armadilha.has(el) and jogs[id].vivo and not id in h_sabs:
		h_armadilha.erase(el); _choque_painel.rpc(el, id); atordoar(id, 4.0, Vector3.ZERO); return
	for t in tarefas:
		if t.dono == id and t.el == el and not t.feita and t.tipo in PUXAR: _cabo.rpc(id, el, t.tipo, not cabos.has(id)); return
	if jogs[id].bot: return
	h_aberta[id] = {"el": el, "t": Time.get_ticks_msec()}
	if id == 1: _pode_abrir(el)
	else: _pode_abrir.rpc_id(id, el)

func h_concluir(id: int, i: int) -> void:
	if fase != "jogo" or i < 0 or i >= tarefas.size() or tarefas[i].dono != id or tarefas[i].feita or tarefas[i].tipo in PUXAR or tarefas[i].tipo == "anjo": return
	if not jogs[id].bot and id != 1: # só vale se abriu o painel, ficou o tempo mínimo e está perto
		var a: Dictionary = h_aberta.get(id, {}); var el: String = tarefas[i].el
		if a.get("el", "") != el or Time.get_ticks_msec() - a.t < (4000 if tarefas[i].tipo == "chao" else 1000) or not _perto(id, el, 5.0): Guarda.falta(id, "concluir task sem fazer", 2); return
		h_aberta.erase(id)
	if tarefas[i].tipo == "pendrive" and tarefas[i].etapa == 0: _pendrive.rpc(i); return
	_conclui(id, i)

## Baixou os arquivos: agora a task é na outra sala, e o pendrive vai na mão da pessoa.
@rpc("authority", "call_local", "reliable")
func _pendrive(i: int) -> void:
	var t: Dictionary = tarefas[i]; t.etapa = 1; t.el = t.el2; t.sala = els[t.el].sala
	if jogs.has(t.dono): jogs[t.dono].boneco.pendrive(true)
	if t.dono == Rede.meu_id(): Som.tocar("tarefa_ok"); hud.aviso("Pendrive pronto! Leve até: %s" % nome_sala(t.sala), T.AMARELO)

func _conclui(id: int, i: int) -> void:
	_feita.rpc(i); _progresso(); _verificar()

## Chegou ao outro lado e encaixou: o cabo some e a task conta.
func h_liga(id: int) -> void:
	if fase != "jogo" or not cabos.has(id) or not _perto(id, cabos[id].el + "b"): return
	var el: String = cabos[id].el; var tp: String = cabos[id].tipo; _cabo.rpc(id, el, tp, false); _ligou.rpc(el + "b", tp)
	for t in tarefas: if t.dono == id and t.el == el and not t.feita: _conclui(id, t.i); return

@rpc("authority", "call_local", "reliable")
func _cabo(id: int, el: String, tp: String, on: bool) -> void:
	_solta_cabo(id)
	if not on or not jogs.has(id): return
	var c: Node3D = preload("res://scripts/cabo.gd").new(); add_child(c); c.montar(jogs[id], el, tp, els[el].pos, els[el + "b"].pos); cabos[id] = c; Som.tocar_em(self, els[el].pos, "clique", 0.0, 14.0, 0.7)
	if id == Rede.meu_id(): hud.aviso("Leve até a seta verde, do outro lado da sala" , T.VERDE)
func _solta_cabo(id: int) -> void:
	if cabos.has(id): cabos[id].queue_free(); cabos.erase(id)
@rpc("authority", "call_local", "reliable")
func _ligou(el: String, tp: String) -> void:
	var e: Dictionary = els[el]; Som.tocar_em(self, e.pos, "tarefa_ok", 2.0, 26.0); var n: Node3D = e.no; var t := create_tween()
	if tp == "cabo": raios(e.pos + Vector3.UP * 1.1, 0.5); t.tween_property(n, "scale", Vector3(1.12, 1.12, 1.12), 0.12); t.tween_property(n, "scale", Vector3.ONE, 0.25)
	else: t.tween_property(n, "scale", Vector3(1.25, 1.5, 1.25), 0.35).set_trans(Tween.TRANS_BACK); t.tween_interval(2.0); t.tween_property(n, "scale", Vector3.ONE, 0.6)

func h_labirinto(id: int, el: String) -> void:
	var t := coop_de(el)
	if fase == "jogo" and _perto(id, el) and jogs[id].vivo and t.get("tipo", "") == "cego" and t.el == el: _feita.rpc(t.i); _progresso(); _verificar()

## Labirinto em dupla: quem vê o mapa manda setas; quem anda manda onde está.
func h_seta(id: int, el: String, d: int) -> void: if fase == "jogo" and _perto(id, el) and jogs[id].vivo and coop_de(el).get("tipo", "") == "cego": _seta.rpc(coop_de(el).i, clampi(d, 0, 3))
func h_cego(id: int, el: String, x: int, y: int) -> void: if fase == "jogo" and _perto(id, el) and jogs[id].vivo and coop_de(el).get("tipo", "") == "cego": _cego.rpc(coop_de(el).i, x, y)
@rpc("authority", "call_local", "reliable")
func _seta(i: int, d: int) -> void: if minijogo and minijogo.ti == i and minijogo.tipo in ["cego", "guia"]: minijogo.seta(d)
@rpc("authority", "call_local", "reliable")
func _cego(i: int, x: int, y: int) -> void:
	cego_pos[i] = Vector2i(x, y)
	if minijogo and minijogo.tipo == "guia": minijogo.queue_redraw()
var cego_pos := {}
func voz_liberada() -> bool: return fase == "reuniao"

func h_pedala(id: int, el: String) -> void:
	var t := coop_de(el)
	if fase == "jogo" and _perto(id, el) and jogs[id].vivo and t.get("tipo", "") == "gerador" and t.el == el: h_energia[t.i] = minf(h_energia.get(t.i, 0.0) + 0.11, 1.0)

func _recado(id: int, txt: String) -> void:
	if jogs[id].bot: return
	if id == 1: _recebe(txt)
	else: _recebe.rpc_id(id, txt)
@rpc("authority", "reliable")
func _recebe(txt: String) -> void: hud.aviso(txt, T.AMARELO); Som.tocar("erro")

@rpc("authority", "call_local", "reliable")
func _feita(i: int) -> void:
	tarefas[i].feita = true; var t: Dictionary = tarefas[i]; var minha: bool = t.dono == Rede.meu_id()
	if t.tipo == "pendrive" and jogs.has(t.dono): jogs[t.dono].boneco.pendrive(false)
	if minijogo and t.dono == 0 and minijogo.ti == i and minijogo._fim < 0.0: _fechar_minijogo()
	if minha or minha_dupla(t): Som.tocar("tarefa_ok"); hud.aviso(("DUPLA: " if t.dono == 0 else "") + NOMES[t.tipo] + " - CONCLUÍDA!", T.VERDE)
	_marcar_zonas()

## Alguém morreu: as duplas dessa pessoa acabam. As duplas dos outros continuam.
@rpc("authority", "call_local", "reliable")
func _dispensa(i: int) -> void:
	tarefas[i].fora = true; _marcar_zonas()
	if minijogo and minijogo.ti == i: _fechar_minijogo()
## Alguém saiu da sala.
func _poucos(id := 0) -> void: _tirar_duplas(id); _progresso(); _verificar()
## A alavanca do alto fica para quem morreu, que agora voa e puxa sozinho (menos o sabotador).
func _tirar_duplas(quem: int) -> void:
	var herda: bool = jogs.has(quem) and not quem in h_sabs; var gente := jogs.keys().filter(func(q): return jogs[q].vivo and not q in h_sabs).size()
	for t in tarefas:
		if t.dono != 0 or t.feita or t.get("fora", false): continue
		if quem in t.dupla:
			if herda and t.tipo in ["altura", "meia"]: _herdou.rpc(t.i, quem)
			else: _dispensa.rpc(t.i)
		elif t.tipo == "altura" and gente < 3: _dispensa.rpc(t.i) # sem três pessoas a alavanca alta fica impossível
@rpc("authority", "call_local", "reliable")
func _herdou(i: int, id: int) -> void: tarefas[i].dono = id; tarefas[i].tipo = "anjo"; _marcar_zonas()

func _progresso() -> void:
	var tot := 0; var ok := 0
	for t in tarefas:
		if t.dono in h_sabs or t.get("fora", false): continue
		tot += 1; ok += 1 if t.feita else 0
	_prog.rpc(float(ok) / maxi(tot, 1))
@rpc("authority", "call_local", "reliable")
func _prog(v: float) -> void: progresso = v

# ================= laço do anfitrião =================
func _physics_process(delta: float) -> void:
	if not Rede.anfitriao() or fase != "jogo": return
	for id in h_matar: h_matar[id] = maxf(h_matar[id] - delta, 0.0)
	h_sabotar = maxf(h_sabotar - delta, 0.0); h_t += delta
	for q in cabos.keys(): if cabos.has(q) and cabos[q].esticou(): _cabo.rpc(q, cabos[q].el, cabos[q].tipo, false); _recado(q, "Esticou demais e voltou para o carretel!")
	_grupos(delta)
	if h_t < 0.25: return
	h_t = 0.0
	_relogio.rpc(tempo, prog)
	if tempo <= 0.0: _acabar("sabotador", "O tempo acabou e a usina explodiu", "explosao"); return
	for t in emergs.keys():
		if emergs[t].resta <= 0.0: _emerg_estourou(t)
	if Rede.regras.emergencia > 0 and emergs.is_empty():
		h_prox_emerg -= 0.25
		if h_prox_emerg <= 0.0: h_prox_emerg = Rede.regras.emergencia * randf_range(0.7, 1.3); h_emergencia(["inundacao", "portas", "gas", "gravidade", "gosma", "apagao", "caldeira", "piriri", "festa", "encolher", "malucos"].pick_random(), mapa.salas.keys().pick_random(), false)
	_entregas(); _pulsos(0.25)
	if emergs.has("gas"):
		for j in vivos_nos():
			if sala_de(j.global_position) != emergs.gas.sala or j.id in h_sabs or j.atordoado: h_gas[j.id] = 0.0; continue
			h_gas[j.id] = h_gas.get(j.id, 0.0) + 0.25
			if h_gas[j.id] > 3.5: h_gas[j.id] = 0.0; atordoar(j.id, 3.0, Vector3.ZERO)

@rpc("authority", "unreliable_ordered")
func _relogio(t: float, pr: Dictionary) -> void: tempo = t; prog = pr

## Ações que precisam de duas pessoas ao mesmo tempo.
func _grupos(delta: float) -> void:
	var g := {}
	for m in EM_DUPLA:
		if emergs.has(m): var vs := els.keys().filter(func(k): return els[k].tipo == "valvula" and els[k].sala == EM_DUPLA[m]); g[m] = [vs[0], vs[1], 3.0]
	for k in g:
		for q in 2:
			for id in h_segurando.get(g[k][q], {}).keys():
				if not jogs.has(id) or not jogs[id].vivo or jogs[id].atordoado or not _perto(id, g[k][q], 1.5): h_segurando[g[k][q]].erase(id)
		var a: Array = h_segurando.get(g[k][0], {}).keys(); var b: Array = h_segurando.get(g[k][1], {}).keys(); var dois: bool = a.size() > 0 and b.size() > 0 and (a[0] != b[0] or a.size() > 1 or b.size() > 1)
		prog[k] = clampf(prog.get(k, 0.0) + (delta / g[k][2] if dois else -delta * 0.6), 0.0, 1.0)
		if prog[k] >= 1.0:
			prog[k] = 0.0
			_fim_emerg.rpc(k, true)
	for t in tarefas:
		if t.dono != 0 or t.feita or t.get("fora", false): continue
		if t.tipo == "gerador": # um pedala, outro segura a chave
			h_energia[t.i] = maxf(h_energia.get(t.i, 0.0) - delta * 0.22, 0.0); prog["e%d" % t.i] = h_energia[t.i]; var k: String = "g%d" % t.i; var seg: Dictionary = h_segurando.get(t.el2, {})
			for id in seg.keys(): if not jogs.has(id) or not jogs[id].vivo or jogs[id].atordoado or not _perto(id, t.el2, 1.5): seg.erase(id)
			prog[k] = clampf(prog.get(k, 0.0) + (delta / 6.0 if h_energia[t.i] > 0.4 and seg.size() > 0 else -delta * 0.15), 0.0, 1.0)
			if prog[k] >= 1.0: prog[k] = 0.0; _coop_ok(t.el)
		elif t.tipo == "casal": # dois objetos flutuando nos círculos, cada um por uma pessoa
			var quem := [[], []]; var k: String = "c%d" % t.i
			for o in objetos.lista:
				for q in 2:
					var z: Vector3 = t["pos2" if q else "pos"]
					if o.seguro_por.size() > 0 and Vector2(o.global_position.x - z.x, o.global_position.z - z.z).length() < 1.5: quem[q].append_array(o.seguro_por.keys())
			prog[k] = clampf(prog.get(k, 0.0) + (delta / 3.0 if quem[0].size() > 0 and quem[1].size() > 0 else -delta), 0.0, 1.0)
			if prog[k] >= 1.0: prog[k] = 0.0; _coop_ok(t.el)

func _coop_ok(el: String) -> void:
	var t := coop_de(el)
	if not t.is_empty(): _feita.rpc(t.i); _progresso(); _verificar()

func _entregas() -> void:
	for t in tarefas:
		if t.feita or t.tipo != "cofre" or t.get("fora", false): continue
		for o in objetos.lista:
			if o.seguro_por.size() > 0 or o.rapidez > 0.6 or not o.pesado: continue
			var d: Vector3 = o.global_position - els[t.el].pos
			if absf(d.x) < 1.5 and absf(d.z) < 1.5: _feita.rpc(t.i); _progresso(); _verificar(); break

# ================= atordoar, choque, morte =================
func atordoar(id: int, seg: float, imp: Vector3) -> void:
	if not jogs.has(id) or not jogs[id].vivo or jogs[id].atordoado or fase != "jogo": return
	objetos.soltar(id); _cair.rpc(id, seg, imp)
	await get_tree().create_timer(seg).timeout
	if jogs.has(id): _levantar.rpc(id)

@rpc("authority", "call_local", "reliable")
func _cair(id: int, seg: float, imp: Vector3) -> void:
	var j = jogador(id)
	if j == null: return
	_solta_cabo(id); j.atordoado = true; j.protegido_ate = Time.get_ticks_msec() + int(seg * 1000) + 3000; j.arma.ligar(false); j.boneco.tonto(true); j.velocity = Vector3(imp.x, 2.0, imp.z).limit_length(6.0); Som.tocar_em(self, j.global_position, "tonto", 0.0, 25.0); Som.tocar_em(self, j.global_position, "impacto", 0.0, 25.0, 1.3)
	if id == Rede.meu_id(): hud.aviso("Você está tonto!", T.AMARELO); if minijogo: _fechar_minijogo()

@rpc("authority", "call_local", "reliable")
func _levantar(id: int) -> void:
	var j = jogador(id)
	if j: j.atordoado = false; j.boneco.tonto(false)

@rpc("authority", "call_local", "reliable")
func _choque_painel(el: String, id: int) -> void:
	curtos[el] = Time.get_ticks_msec() + 20000; raios(els[el].pos + Vector3.UP, 1.6); Som.tocar_em(self, els[el].pos, "choque_laco", 0.0, 30.0)
	if jogs.has(id): jogs[id].boneco.choque = true; get_tree().create_timer(1.1).timeout.connect(func(): if jogs.has(id): jogs[id].boneco.choque = false)
	if id == Rede.meu_id(): hud.aviso("O painel estava SABOTADO!", T.VERMELHO)

## Raios elétricos soltos no ar por alguns segundos.
func raios(p: Vector3, seg: float, raio := 1.0) -> void:
	var n := preload("res://scripts/raios.gd").new(); n.vida = seg; n.raio = raio; n.position = p; add_child(n)

func h_mata(id: int, v: int) -> void:
	if fase != "jogo" or not id in h_sabs or v in h_sabs or not jogs.has(v) or not jogs[id].vivo or not jogs[v].vivo or h_matar[id] > 0.0 or jogs[id].atordoado or jogs[id].no_duto >= 0: return
	if jogs[id].global_position.distance_to(jogs[v].global_position) > 3.6: return
	h_matar[id] = Rede.regras.recarga_matar; objetos.soltar(v); _morreu.rpc(v)
	if id == 1: _matou()
	elif not jogs[id].bot: _matou.rpc_id(id)
	if bots: bots.viu_morte(v, id)
	_tirar_duplas(v); _progresso(); _verificar()

@rpc("authority", "call_local", "reliable")
func _matou() -> void: recarga_matar = Rede.regras.recarga_matar
## Ninguém recebe quem matou: nem um programa espião descobre.
@rpc("authority", "call_local", "reliable")
func _morreu(v: int) -> void:
	var j := jogador(v); var c: Node3D = PERS.instantiate(); add_child(c); c.global_position = Vector3(j.global_position.x, maxf(j.global_position.y, 0.02), j.global_position.z); c.rotation.y = j.rotation.y; c.aplicar(j.info); c.deitar_morto(); corpos[v] = c; _el("corpo%d" % v, "corpo", c.global_position, "", c, 3.2)
	Som.tocar_em(self, c.global_position, "morte", 0.0, 14.0); raios(c.global_position + Vector3.UP * 0.7, 0.6)
	_vira_fantasma(v)
	if v == Rede.meu_id(): hud.morri()

func _vira_fantasma(v: int) -> void:
	var j = jogador(v)
	_solta_cabo(v); _efeitos.call_deferred()
	if j == null: return
	j.assento = -1; j.virar_fantasma()
	if v == Rede.meu_id():
		if minijogo: _fechar_minijogo()
		for o in jogs.values(): o.visible = true
	_visiveis()

## Fantasmas só são vistos por outros fantasmas.
func _visiveis() -> void:
	var j := eu(); var morto: bool = j == null or not j.vivo
	for o in jogs.values(): o.visible = (o.vivo or morto) and o.no_duto < 0

## Cada um só enxerga a sala onde está: as outras ficam escuras até chegar na entrada.
func _escurecer(delta: float) -> void:
	var j := eu(); var livre: bool = j == null or not j.vivo or fase != "jogo" or em_cena
	var minha := "" if livre else sala_de(j.global_position); var da_cam := "" if livre else sala_de(camera.global_position); var abertas := {minha: true, da_cam: true}
	for s in _sombras:
		var alvo := 0.88
		if livre or s.sala == minha or s.sala == da_cam: alvo = 0.0
		else:
			var l := Vector2(j.global_position.x - s.p.x, j.global_position.z - s.p.z).length()
			if l < 2.6: abertas[s.sala] = true
			alvo *= clampf((l - 1.2) / 2.2, 0.0, 1.0)
		s.a = move_toward(s.a, alvo, delta * 4.0); s.no.visible = s.a > 0.01; s.no.material_override.albedo_color.a = s.a
	# além da sombra, quem está em outra sala nem é desenhado
	for o in jogs.values():
		if o == j or o.no_duto >= 0: continue
		var ve: bool = livre
		if not ve: var so := sala_de(o.global_position); ve = so == "" or abertas.has(so)
		o.visible = ve and (o.vivo or livre and (j == null or not j.vivo))
	for v in corpos: var sc := sala_de(corpos[v].global_position); corpos[v].visible = livre or sc == "" or abertas.has(sc)

func objeto_bateu(_o: Node3D, _v: float) -> void: pass

# ================= dutos =================
func h_duto(id: int, i: int) -> void:
	if id in h_sabs and jogs[id].vivo and not jogs[id].atordoado and jogs[id].no_duto < 0 and fase == "jogo" and _perto(id, "d%d" % i): objetos.soltar(id); _duto.rpc(id, i, true)
func h_duto_ir(id: int, lado: int) -> void:
	if jogs[id].no_duto >= 0: _duto.rpc(id, vizinhos(jogs[id].no_duto)[clampi(lado, 0, 1)], false)
func h_duto_sair(id: int) -> void:
	if jogs[id].no_duto >= 0: _duto.rpc(id, -1, true)

## Os dois dutos mais próximos: [o da esquerda, o da direita].
func vizinhos(i: int) -> Array:
	var p: Vector3 = els["d%d" % i].pos; var l := range(pontos.dutos.size()).filter(func(k): return k != i); l.sort_custom(func(a, b): return els["d%d" % a].pos.distance_to(p) < els["d%d" % b].pos.distance_to(p)); l = l.slice(0, 2)
	var dir := Vector3(cos(els["d%d" % i].ry), 0, -sin(els["d%d" % i].ry)); l.sort_custom(func(a, b): return (els["d%d" % a].pos - p).dot(dir) < (els["d%d" % b].pos - p).dot(dir)); return l

@rpc("authority", "call_local", "reliable")
func _duto(id: int, i: int, som: bool) -> void:
	var j := jogador(id)
	if j == null: return
	var antes: int = j.no_duto; var k: String = "d%d" % (i if i >= 0 else antes); var e: Dictionary = els[k]; var n := Vector3(sin(e.ry), 0, cos(e.ry))
	if som: Som.tocar_em(self, e.pos, "duto", 0.0, 16.0); _tampa(e.no)
	j.no_duto = i; j.arma.ligar(false)
	j.posicionar((e.pos + n * 0.5 if i < 0 else e.pos) + Vector3.UP * 0.05, e.ry); _visiveis()
	if id == Rede.meu_id():
		_fechar_mapa()
		hud.piscar_duto()
		if i >= 0:
			camera.fixar(Transform3D(Basis(Vector3.UP, e.ry + PI), e.pos + n * -0.1 + Vector3.UP * 0.56), Vector2(0.5, 0.14), 74.0)
			if antes >= 0: Som.tocar("duto", -8.0, 1.4)
		else: camera.seguir(j); camera.yaw = e.ry + PI; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _tampa(n: Node3D) -> void:
	var t := create_tween(); t.tween_property(n, "rotation:x", -0.35, 0.12); t.tween_property(n, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

# ================= sabotagem e emergências =================
## arg = "Sala:0" ou "Sala:1".
func h_sabota(id: int, arg: String) -> void:
	if fase != "jogo" or not id in h_sabs or h_sabotar > 0.0 or not jogs[id].vivo: return
	var a := arg.split(":")
	if a.size() != 2 or not SABOT.has(a[0]) or not a[1] in ["0", "1"] or h_usos.get(arg, 0) >= USOS: return
	var e: String = SABOT[a[0]][int(a[1])][0]
	if emergs.has(e) or (e == "caldeira" and not emergs.is_empty()): return
	h_usos[arg] = h_usos.get(arg, 0) + 1; h_emergencia(e, a[0], true); h_sabotar = Rede.regras.recarga_sabotagem
	for s in h_sabs:
		if s == 1: _sabotou(arg)
		elif jogs.has(s) and not jogs[s].bot: _sabotou.rpc_id(s, arg)
@rpc("authority", "reliable")
func _sabotou(arg: String) -> void: usos[arg] = usos.get(arg, 0) + 1; recarga_sab = Rede.regras.recarga_sabotagem; Som.tocar("clique")

func h_emergencia(tipo: String, sala: String, sab: bool) -> void: _emergencia.rpc(tipo, sala, EMERG[tipo].tempo, sab)

@rpc("authority", "call_local", "reliable")
func _emergencia(tipo: String, sala: String, t: float, sab: bool) -> void:
	emergs[tipo] = {"sala": sala, "resta": t, "total": t, "feitas": [], "sab": sab}; Som.tocar("sabotagem"); hud.alerta(EMERG[tipo].nome + (": " + titulo(sala) if tipo in COM_SALA else ""), EMERG[tipo].dica)
	if tipo == "portas":
		for id in els: if els[id].tipo == "porta" and els[id].sala == sala: els[id].no.visible = true; els[id].no.collision_layer = 1
		Som.tocar("porta")
	elif tipo == "gravidade":
		for j in jogs.values(): j.fator_grav = 0.28
		if Rede.anfitriao(): for o in objetos.lista: if not o.pesado: o.gravity_scale = 0.0; o.sleeping = false; o.linear_velocity = Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.3), randf_range(-0.6, 0.6)); o.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	elif tipo == "apagao": Som.tocar("feixe_fim", 4.0, 0.6)
	elif tipo == "curto":
		for id in els: if els[id].tipo == "tarefa" and els[id].sala == sala: h_armadilha[id] = true; raios(els[id].pos + Vector3.UP * 1.2, 1.2, 0.5)
	elif tipo == "encolher": for j in jogs.values(): if j.vivo: j.boneco.scale = Vector3.ONE * 0.5
	elif tipo == "gas":
		h_gas = {}; var c := CPUParticles3D.new(); c.position = Vector3(mapa.salas[sala].centro[0], 1.0, mapa.salas[sala].centro[1]); c.amount = 90; c.lifetime = 5.0; c.preprocess = 1.5; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; c.emission_box_extents = Vector3(11, 0.8, 7); c.direction = Vector3.UP; c.spread = 60; c.gravity = Vector3.ZERO; c.initial_velocity_min = 0.2; c.initial_velocity_max = 0.7; c.scale_amount_min = 1.5; c.scale_amount_max = 4.0
		var q := SphereMesh.new(); q.radius = 0.5; q.height = 1.0; q.radial_segments = 8; q.rings = 4; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.45, 0.95, 0.25, 0.13); m.cull_mode = BaseMaterial3D.CULL_BACK; q.material = m; c.mesh = q; add_child(c); _nuvens[tipo] = c
	_efeitos()

## Efeitos que atrapalham só os funcionários vivos.
func _efeitos() -> void:
	var j := eu()
	if j == null: return
	var sofre: bool = j.vivo and not sou_sab; j.invertido = sofre and emergs.has("controles"); j.escorrega = sofre and emergs.has("gosma"); j.arma.sem_energia = emergs.has("armas")
	camera.virada = sofre and emergs.has("virada"); camera.tremor = 1.0 if emergs.has("terremoto") else 0.0; camera.baixinho = emergs.has("encolher") and j.vivo
	for o in jogs.values(): o.boneco.danca = emergs.has("festa") and o.vivo
	if fase != "fim": Som.musica("sala" if emergs.has("festa") else "partida")
	if not emergs.has("festa"): for l in _luzes: l.light_color = Color(l.get_meta("cor", l.light_color))
	# fumaça: cinza e perto. apagão: preto total, só um pedacinho em volta de você aparece
	var escuro: bool = emergs.has("apagao") and j.vivo; ambiente.fog_enabled = escuro or (sofre and emergs.has("neblina")); ambiente.fog_sky_affect = 1.0; ambiente.fog_light_energy = 1.0
	ambiente.fog_mode = Environment.FOG_MODE_DEPTH if escuro else Environment.FOG_MODE_EXPONENTIAL; ambiente.fog_light_color = Color.BLACK if escuro else Color(0.5, 0.52, 0.56); ambiente.fog_density = 1.0 if escuro else 0.2
	ambiente.fog_depth_begin = 4.5; ambiente.fog_depth_end = 24.0 if sou_sab else 9.0; ambiente.fog_depth_curve = 1.0
	if emergs.has("radio") and not sou_sab: _fechar_mapa()

## Sabotagens que mexem nas coisas de tempos em tempos (anfitrião).
func _pulsos(delta: float) -> void:
	h_pulso -= delta
	if h_pulso > 0.0: return
	h_pulso = 0.55
	for k in ["terremoto", "malucos"]:
		if emergs.has(k): for o in objetos.lista: if not o.pesado and o.seguro_por.is_empty() and randf() < (0.35 if k == "terremoto" else 0.25): o.sleeping = false; o.apply_central_impulse(Vector3(randf_range(-1, 1), randf_range(0.8, 1.4), randf_range(-1, 1)) * o.mass * (1.6 if k == "terremoto" else 4.0))
@rpc("authority", "call_local", "reliable")
func _valvula(el: String) -> void: emergs.inundacao.feitas.append(el); Som.tocar_em(self, els[el].pos, "porta"); hud.aviso("Válvula fechada (%d de 2)" % emergs.inundacao.feitas.size(), T.VERDE)

func _emerg_estourou(t: String) -> void:
	match t:
		"caldeira":
			if emergs.caldeira.sab: _acabar("sabotador", "A caldeira explodiu", "explosao"); return
			tempo = maxf(tempo - 120.0, 0.0); _fim_emerg.rpc(t, false)
		"inundacao": tempo = maxf(tempo - 60.0, 0.0); _fim_emerg.rpc(t, false)
		"portas": tempo = maxf(tempo - 30.0, 0.0); _fim_emerg.rpc(t, false)
		_: _fim_emerg.rpc(t, true)

@rpc("authority", "call_local", "reliable")
func _fim_emerg(t: String, ok: bool) -> void:
	if not emergs.has(t): return
	emergs.erase(t); _efeitos()
	if _nuvens.has(t): _nuvens[t].queue_free(); _nuvens.erase(t)
	if t == "portas":
		for id in els: if els[id].tipo == "porta": els[id].no.visible = false; els[id].no.collision_layer = 0
		Som.tocar("porta")
	elif t == "curto": h_armadilha = {}
	elif t == "encolher": for j in jogs.values(): j.boneco.scale = Vector3.ONE
	elif t == "alarme" and fase == "jogo": hud.aviso("Era ALARME FALSO! Alguém mentiu para vocês...", T.AMARELO); Som.tocar("erro"); return
	elif t == "gravidade":
		for j in jogs.values(): j.fator_grav = 1.0
		if Rede.anfitriao(): for o in objetos.lista: if o.seguro_por.is_empty(): o.gravity_scale = 1.0; o.sleeping = false
	if fase == "jogo": hud.aviso(("%s: passou!" if not PENA.has(t) and t != "apagao" else "%s: resolvido!") % EMERG[t].nome if ok else "%s: ninguém resolveu! Perderam %d segundos" % [EMERG[t].nome, PENA.get(t, 0)], T.VERDE if ok else T.VERMELHO); Som.tocar("tarefa_ok" if ok else "erro")

func _visual_emerg(delta: float) -> void:
	if emergs.has("festa"): # luz de discoteca
		for i in _luzes.size():
			var l: Light3D = _luzes[i]
			if not l.has_meta("cor"): l.set_meta("cor", l.light_color)
			l.light_color = Color.from_hsv(fmod(floorf(Time.get_ticks_msec() * 0.004) * 0.37 + i * 0.29, 1.0), 0.8, 1.0)
	Som.laco("alarme_laco", fase == "jogo" and (emergs.has("caldeira") or emergs.has("inundacao") or emergs.has("portas") or emergs.has("gas") or emergs.has("alarme")), -17.0)
	# água
	for r in _agua.keys() + ([emergs.inundacao.sala] if emergs.has("inundacao") and not _agua.has(emergs.inundacao.sala) else []):
		if not _agua.has(r):
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var q := _poli(r); var tr := Geometry2D.triangulate_polygon(q)
			for i in tr: st.set_normal(Vector3.UP); st.add_vertex(Vector3(q[i].x, 0, q[i].y))
			var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var mt := ShaderMaterial.new(); mt.shader = preload("res://materials/agua.gdshader"); mi.material_override = mt; mi.position.y = -0.1; add_child(mi); _agua[r] = mi
		var ativa: bool = emergs.has("inundacao") and emergs.inundacao.sala == r; var a: MeshInstance3D = _agua[r]
		a.position.y = lerpf(0.05, 1.45, 1.0 - emergs.inundacao.resta / emergs.inundacao.total) if ativa else a.position.y - delta * 0.6
		if not ativa and a.position.y < -0.1: a.queue_free(); _agua.erase(r); continue
		if Rede.anfitriao(): # objetos boiam
			for o in objetos.lista:
				if o.pesado or o.seguro_por.size() > 0 or o.global_position.y > a.position.y or sala_de(o.global_position) != r: continue
				o.sleeping = false; o.apply_central_force(Vector3(sin(o.indice + Time.get_ticks_msec() * 0.001) * 2.0, 9.8 * 1.0 + clampf(a.position.y - 0.25 - o.global_position.y, -0.5, 1.0) * 14.0 - o.linear_velocity.y * 4.0, cos(o.indice * 1.7) * 2.0) * o.mass)
	var j := eu(); var molhado := false
	for o in jogs.values():
		var s := 1.0
		for r in _agua: if o.global_position.y < _agua[r].position.y - 0.2 and Geometry2D.is_point_in_polygon(Vector2(o.global_position.x, o.global_position.z), _poli(r)): s = 0.5; molhado = molhado or o == j
		if o.vivo and (o != j or not sou_sab): s *= (0.5 if emergs.has("sono") else 1.0) * (0.75 if emergs.has("piriri") or emergs.has("encolher") else 1.0)
		o.fator_vel = Rede.regras.velocidade / 100.0 * (s if o.vivo else 1.0)
	Som.laco("agua_laco", fase == "jogo" and (molhado or (j != null and emergs.has("inundacao") and sala_de(j.global_position) == emergs.inundacao.sala)), -8.0)
	# luz
	var escuro: bool = emergs.has("apagao") and fase in ["jogo", "revelacao"]; var alvo := 0.03 if escuro else 0.6
	if j and not j.vivo: alvo = maxf(alvo, 0.4)
	if sou_sab and escuro: alvo = 0.28
	if not em_cena: ambiente.ambient_light_energy = lerpf(ambiente.ambient_light_energy, alvo, 1.0 - exp(-4.0 * delta))
	if not _luzes.is_empty() and _luzes[0].visible == escuro: for l in _luzes: l.visible = not escuro
	_lanterna.visible = escuro and j != null and j.vivo
	if _lanterna.visible: _lanterna.global_position = j.global_position + Vector3.UP * 2.0

# ================= reunião =================
func h_reuniao(id: int, corpo: int) -> void:
	if fase != "jogo" or not jogs[id].vivo or (corpo == 0 and emergs.has("radio")): return
	if corpo != 0:
		if not corpos.has(corpo) or jogs[id].global_position.distance_to(els["corpo%d" % corpo].pos) > 6.0: return
	else:
		if h_reunioes[id] <= 0 or emergs.has("caldeira"): return
		h_reunioes[id] -= 1
	objetos.soltar_todos(); h_votos = {}
	for e in emergs.keys(): _fim_emerg.rpc(e, true)
	var ordem := vivos_nos().map(func(j): return j.id); _abrir_reuniao.rpc(ordem, id, corpo); _conduzir(ordem)

@rpc("authority", "call_local", "reliable")
func _abrir_reuniao(ordem: Array, quem: int, corpo: int) -> void:
	fase = "reuniao"; _seg = ""; _fechar_mapa(); if minijogo: _fechar_minijogo()
	if quem == Rede.meu_id() and corpo == 0: reunioes_restantes -= 1
	for v in corpos: corpos[v].queue_free(); els.erase("corpo%d" % v)
	corpos = {}
	for q in cabos.keys(): _solta_cabo(q)
	if _chao: _chao.queue_free(); _chao = null
	for j in jogs.values(): j.no_duto = -1; j.atordoado = false; j.boneco.tonto(false); j.boneco.choque = false; j.arma.ligar(false)
	_visiveis(); Som.tocar("sino_reuniao"); reuniao.abrir(ordem, quem, corpo)

## Roteiro da reunião, no anfitrião.
func _conduzir(ordem: Array) -> void:
	await get_tree().create_timer(3.5).timeout
	var r := float(Rede.regras.tempo_discussao); bots.discutir(ordem, r)
	while r > 0.0: _etapa.rpc("discussao", r); await get_tree().create_timer(0.25).timeout; r -= 0.25
	r = float(Rede.regras.tempo_voto); bots.votar(ordem)
	while r > 0.0:
		_etapa.rpc("voto", r); await get_tree().create_timer(0.1).timeout; r -= 0.1
		var faltam := ordem.filter(func(i): return jogs.has(i) and not h_votos.has(i)).size()
		if faltam == 0 and r > 5.0: r = maxf(5.0, r - maxf(1.5, r * 0.12)) # todos votaram: cai rápido até 5
	var cont := {}
	for v in h_votos.values(): cont[v] = cont.get(v, 0) + 1
	var alvo := 0; var mx := 0; var empate := false
	for a in cont:
		if cont[a] > mx: mx = cont[a]; alvo = a; empate = false
		elif cont[a] == mx: empate = true
	if empate or not jogs.has(alvo): alvo = 0
	var era: bool = alvo in h_sabs; _resultado.rpc(h_votos, alvo, "empate" if empate else "", era)
	await get_tree().create_timer(5.0 + (11.5 if alvo != 0 else 2.0)).timeout
	if alvo != 0 and jogs.has(alvo): _executado.rpc(alvo); _tirar_duplas(alvo); _progresso()
	if _verificar(): return
	for id in h_matar: h_matar[id] = maxf(h_matar[id], 20.0)
	h_sabotar = 0.0; h_prox_emerg = maxf(h_prox_emerg, 25.0); _fechar_reuniao.rpc(vivos_nos().map(func(j): return j.id))

@rpc("authority", "call_local", "unreliable_ordered")
func _etapa(e: String, r: float) -> void:
	if fase == "reuniao": reuniao.etapa(e, r)
func h_vota(id: int, alvo: int) -> void:
	if fase == "reuniao" and jogs[id].vivo and not h_votos.has(id) and (alvo == 0 or (jogs.has(alvo) and jogs[alvo].vivo)): h_votos[id] = alvo; _votou.rpc(id)
@rpc("authority", "call_local", "reliable")
func _votou(id: int) -> void: reuniao.votou(id)
@rpc("authority", "call_local", "reliable")
func _resultado(v: Dictionary, alvo: int, motivo: String, era: bool) -> void: reuniao.resultado(v, alvo, motivo, era)
@rpc("authority", "call_local", "reliable")
func _executado(id: int) -> void: _vira_fantasma(id)
@rpc("authority", "call_local", "reliable")
func _fechar_reuniao(ids: Array) -> void:
	reuniao.fechar(); fase = "jogo"
	for j in jogs.values(): j.assento = -1; j.armar(j.vivo)
	for k in ids.size(): var a := TAU * k / ids.size(); jogs[ids[k]].posicionar(Vector3(sin(a) * 6.4, 0.05, _cz() + cos(a) * 6.4), a)
	recarga_matar = maxf(recarga_matar, 20.0); recarga_sab = 0.0; hud.visible = true
	if eu(): camera.seguir(eu())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func volume_voz(id: int) -> float:
	var j := eu(); var o := jogador(id)
	if j == null or o == null or fase in ["fim", "espera", "revelacao"]: return 1.0
	if not o.vivo: return 0.0 if j.vivo else 1.0
	return 1.0 if fase == "reuniao" else 0.0

# ================= fim =================
func jogador_saiu(id: int) -> void:
	if not jogs.has(id): return
	objetos.soltar(id)
	for t in tarefas: if t.dono == id: t.fora = true
	_sumiu.rpc(id); _poucos.call_deferred(id); h_matar.erase(id)
	if fase in ["jogo", "reuniao"]: _verificar()
@rpc("authority", "call_local", "reliable")
func _sumiu(id: int) -> void:
	_solta_cabo(id)
	if jogs.has(id): hud.aviso("%s saiu da partida" % jogs[id].info.nome, T.AMARELO); jogs[id].queue_free(); jogs.erase(id)

func _verificar() -> bool:
	if not fase in ["jogo", "reuniao"]: return true
	var sab := 0; var trip := 0
	for j in vivos_nos():
		if j.id in h_sabs: sab += 1
		else: trip += 1
	if sab == 0: _acabar("equipe", "Todos os sabotadores foram eliminados"); return true
	if sab >= trip: _acabar("sabotador", "Não sobrou ninguém para impedir o sabotador"); return true
	if progresso >= 0.9999: _acabar("equipe", "Todas as tasks foram feitas. A usina está aberta!", "saida"); return true
	return false

func _acabar(quem: String, motivo: String, cena := "") -> void:
	if fase != "fim": _fim.rpc(quem, motivo, h_sabs, cena)

@rpc("authority", "call_local", "reliable")
func _fim(quem: String, motivo: String, sabs: Array, cena: String) -> void:
	if fase == "reuniao": reuniao.fechar()
	fase = "fim"; _fechar_mapa(); if minijogo: _fechar_minijogo()
	for t in _nuvens: _nuvens[t].queue_free()
	_nuvens = {}; Som.parar_lacos(); Som.musica(""); hud.visible = false
	if cena != "":
		em_cena = true
		var c := preload("res://scripts/cena_final.gd").new(); add_child(c); var v := []; var m := []
		for id in jogs: (v if jogs[id].vivo else m).append(jogs[id].info)
		c.tocar(cena, v, m, ambiente, _ui); await c.acabou; c._tela.visible = false
	else: Som.tocar("vitoria" if (quem == "sabotador") == sou_sab else "derrota")
	hud.visible = true; hud.fim(quem, motivo, sabs, cena); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
