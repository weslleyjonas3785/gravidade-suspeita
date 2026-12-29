extends Node3D
## Parte visual da reunião: assentos, votação com fotos, contagem e cadeira elétrica.

const T := preload("res://scripts/tema.gd")

var p: Node3D
var etapa_atual := ""
var _ordem := []
var _cartoes := {}        # id -> {b (botão), s (votos), cor}
var _meu_voto := -1
var _ui: Control
var _titulo: Label
var _tempo: Label
var _sub: Label
var _quadro: PanelContainer
var _placas := {}
var _vez := 0
var _ult_seg := -1
var _botao: Node3D        # botão vermelho na cabeça de quem denunciou o corpo
var _denunciou := 0


## Os móveis perto da câmera deixam de sumir enquanto estamos sentados.
func _sumir(s: bool) -> void:
	for m in ["moveis", "brilho", "tela"]: load("res://materials/%s.tres" % m).set_shader_parameter("fade_near", 2.6 if s else 0.0)

func _exit_tree() -> void: _sumir(true)


func _centro() -> Vector3: return Vector3(p.mapa.salas.SalaCentral.centro[0], 0, p.mapa.salas.SalaCentral.centro[1])


func abrir(ordem: Array, quem: int, corpo: int) -> void:
	_limpar(); _sumir(false); _vez += 1; _ordem = ordem; etapa_atual = "abrindo"; _meu_voto = -1; p.hud.visible = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var c := _centro()
	for k in ordem.size():
		var j: Node3D = p.jogador(ordem[k])
		if j == null: continue
		var i := int(k * 10.0 / ordem.size()); var a := TAU * i / 10.0; j.posicionar(c + Vector3(sin(a) * 5.0, 0.0, cos(a) * 5.0), a + PI); j.assento = i; j.armar(false)
		var pl := p._placa(c + Vector3(sin(a) * 5.0, 2.35, cos(a) * 5.0), j.info.nome, Config.CORES[j.info.cor].lightened(0.3), 0.0034) as Label3D; pl.visible = not j.local; _placas[ordem[k]] = pl; j._nome.visible = false
	_denunciou = quem if corpo != 0 else 0
	if _denunciou != 0 and p.jogador(quem): _por_botao(quem)
	var eu: Node3D = p.eu()
	if eu and eu.vivo:
		var a: float = TAU * eu.assento / 10.0; eu.boneco.visible = false; p.camera.fixar(Transform3D(Basis(), c + Vector3(sin(a) * 5.05, 1.62, cos(a) * 5.05)).looking_at(c + Vector3(0, 1.0, 0)), Vector2(1.5, 0.5), 68.0)
	else: p.camera.fixar(Transform3D(Basis(), c + Vector3(3.0, 4.2, 8.2)).looking_at(c + Vector3(0, 0.9, 0)), Vector2(0.8, 0.4), 65.0)
	_ui = Control.new(); _ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.theme = T.tema(); p._ui.add_child(_ui)
	var v := T.coluna(2); v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); v.offset_top = 16; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(v)
	_titulo = T.rotulo("REUNIÃO DE EMERGÊNCIA" if corpo == 0 else "CORPO ENCONTRADO!", 38, T.VERMELHO, true); v.add_child(_titulo); _tempo = T.rotulo("", 44, Color.WHITE, true); v.add_child(_tempo)
	var nq: String = Rede.jogadores.get(quem, {}).get("nome", "?"); _sub = T.rotulo("%s chamou todo mundo" % nq if corpo == 0 else "%s encontrou o corpo de %s" % [nq, Rede.jogadores.get(corpo, {}).get("nome", "?")], 22, T.AMARELO, true); v.add_child(_sub)
	if _denunciou == Rede.meu_id(): _sub.text = "Você encontrou o corpo de %s: todos veem o botão vermelho na sua cabeça" % Rede.jogadores.get(corpo, {}).get("nome", "?")
	p.hud.chat.reparent(_ui)
	if not p.hud.chat.mudou.is_connected(_ajeitar): p.hud.chat.mudou.connect(_ajeitar)


func _por_botao(id: int) -> void:
	var m := func(c: Color, luz: float) -> StandardMaterial3D: var q := StandardMaterial3D.new(); q.albedo_color = c; q.roughness = 0.35; q.emission_enabled = luz > 0.0; q.emission = c; q.emission_energy_multiplier = luz; return q
	_botao = Node3D.new(); p.jogador(id).boneco._head.add_child(_botao); _botao.position = Vector3(0, 0.62, 0)
	var b := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.2; bc.bottom_radius = 0.25; bc.height = 0.12; b.mesh = bc; b.material_override = m.call(Color("ffcf2e"), 0.0); _botao.add_child(b)
	var c := MeshInstance3D.new(); var cc := SphereMesh.new(); cc.radius = 0.17; cc.height = 0.3; c.mesh = cc; c.material_override = m.call(Color("ff1a1a"), 1.6); c.position.y = 0.08; _botao.add_child(c)
	var l := OmniLight3D.new(); l.light_color = Color("ff2020"); l.light_energy = 1.2; l.omni_range = 1.6; l.position.y = 0.4; _botao.add_child(l)
	var t := _botao.create_tween().set_loops(); t.tween_property(c, "scale", Vector3(1, 0.55, 1), 0.35); t.parallel().tween_property(l, "light_energy", 0.3, 0.35); t.tween_property(c, "scale", Vector3.ONE, 0.35); t.parallel().tween_property(l, "light_energy", 1.6, 0.35)
	if _placas.has(id): _placas[id].position.y += 0.35

## Com o chat aberto, os cartões vão para o lado para não ficar um em cima do outro.
var _centro_votos: Control
func _ajeitar() -> void:
	if is_instance_valid(_centro_votos): _centro_votos.offset_left = 470.0 if p.hud.chat.aberto else 0.0

## Tela de votação: foto de cada um e o botão de passar.
func _abrir_votos() -> void:
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.offset_top = 130; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(c); _centro_votos = c; _ajeitar(); p.hud.chat.move_to_front(); _quadro = PanelContainer.new(); c.add_child(_quadro); var v := T.coluna(12); _quadro.add_child(v)
	var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 12); v.add_child(g); var eu: Node3D = p.eu(); var posso: bool = eu != null and eu.vivo
	for id in p.fotos.fotos:
		if not Rede.jogadores.has(id) and not id in _ordem: continue
		var d: Dictionary = Rede.jogadores.get(id, {"nome": "?", "cor": 9}); var vivo: bool = id in _ordem; var b := Button.new(); b.custom_minimum_size = Vector2(196, 214); b.focus_mode = Control.FOCUS_NONE; b.disabled = not vivo or not posso; g.add_child(b)
		var cx := T.coluna(3); cx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8); cx.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(cx)
		var f := TextureRect.new(); f.texture = p.fotos.fotos[id]; f.custom_minimum_size = Vector2(0, 138); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.modulate = Color.WHITE if vivo else Color(0.3, 0.3, 0.35); cx.add_child(f)
		var n := T.rotulo(d.nome + (" (você)" if id == Rede.meu_id() else ""), 17, Config.CORES[d.cor].lightened(0.3), true); n.clip_text = true; cx.add_child(n); var s := HFlowContainer.new(); s.alignment = FlowContainer.ALIGNMENT_CENTER; s.mouse_filter = Control.MOUSE_FILTER_IGNORE; cx.add_child(s)
		if id == _denunciou: var bv := Panel.new(); bv.add_theme_stylebox_override("panel", T.caixa(Color("ff1a1a"), T.AMARELO, 3, 15, 0)); bv.size = Vector2(30, 30); bv.position = Vector2(156, 10); bv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bv)
		if not vivo: s.add_child(T.rotulo("MORTO", 15, T.VERMELHO))
		b.pressed.connect(votar.bind(id)); _cartoes[id] = {"b": b, "s": s, "cor": Config.CORES[d.cor]}
	var ps := T.botao("PASSAR", votar.bind(0), 0, 24); ps.focus_mode = Control.FOCUS_NONE; ps.disabled = not posso; v.add_child(ps); var sp := HFlowContainer.new(); sp.alignment = FlowContainer.ALIGNMENT_CENTER; v.add_child(sp); _cartoes[0] = {"b": ps, "s": sp, "cor": T.LINHA}


func etapa(e: String, r: float) -> void:
	if _ui == null: return
	if e != etapa_atual:
		etapa_atual = e
		if e == "voto":
			Som.tocar("porta"); _sub.text = "Clique no nome de quem você acha que é o sabotador, ou em PASSAR" if p.eu() and p.eu().vivo else "Votação aberta"; _abrir_votos()
		else: _sub.text = "Discutam: quem é o sabotador?  Segure %s para falar ou clique no balão para escrever" % Config.tecla("voz").to_upper()
		if not p.hud.chat.escrevendo: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var s := ceili(r); _tempo.text = ("Discussão  %d" if e == "discussao" else "Votação  %d") % s; _tempo.add_theme_color_override("font_color", T.VERMELHO if s <= 5 else Color.WHITE)
	if s != _ult_seg and s <= 5 and s > 0: Som.tocar("tique", 4.0)
	_ult_seg = s


func votar(alvo: int) -> void:
	if etapa_atual != "voto" or _meu_voto >= 0 or p.eu() == null or not p.eu().vivo: return
	_meu_voto = alvo; Som.tocar("voto"); _sub.text = "Voto registrado. Esperando os outros..."; p._pedir("h_vota", [alvo])
	for id in _cartoes:
		var b: Button = _cartoes[id].b; b.disabled = true
		if id == alvo: b.add_theme_stylebox_override("disabled", T.caixa(Color("2c6b45"), T.VERDE, 4, 8, 8))


func votou(id: int) -> void:
	if _placas.has(id): _placas[id].text = Rede.jogadores.get(id, {}).get("nome", "?") + "\n✔ VOTOU"
	Som.tocar("voto", -6.0)


func resultado(v: Dictionary, alvo: int, motivo: String, era: bool) -> void:
	etapa_atual = "resultado"; var vez := _vez; _tempo.text = ""; _titulo.text = "RESULTADO"; _titulo.add_theme_color_override("font_color", T.LINHA); _sub.text = ""; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _quadro == null: _abrir_votos()
	for q in v:
		await get_tree().create_timer(minf(0.3, 3.2 / maxi(v.size(), 1))).timeout
		if vez != _vez: return
		if not _cartoes.has(v[q]): continue
		var c := ColorRect.new(); c.color = Config.CORES[Rede.jogadores.get(q, {"cor": 9}).cor]; c.custom_minimum_size = Vector2(22, 22); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _cartoes[v[q]].s.add_child(c); Som.tocar("tique")
	if alvo != 0 and _cartoes.has(alvo): _cartoes[alvo].b.add_theme_stylebox_override("disabled", T.caixa(Color("7a1c1c"), T.VERMELHO, 5, 8, 8))
	await get_tree().create_timer(maxf(5.0 - minf(0.3, 3.2 / maxi(v.size(), 1)) * v.size(), 0.3)).timeout
	if vez != _vez: return
	_quadro.get_parent().queue_free(); _quadro = null; _cartoes = {}
	if alvo == 0: _titulo.text = "NINGUÉM VAI PARA A CADEIRA"; _sub.text = "Deu empate" if motivo == "empate" else "A maioria preferiu pular"; return
	await _executar(alvo, era, vez)


func _executar(alvo: int, era: bool, vez: int) -> void:
	var j: Node3D = p.jogador(alvo); var c := _centro(); var nome: String = Rede.jogadores.get(alvo, {}).get("nome", "?"); _titulo.text = "%s VAI PARA A CADEIRA ELÉTRICA" % nome.to_upper(); _titulo.add_theme_color_override("font_color", T.VERMELHO)
	if j == null: return
	p.camera.fixar(Transform3D(Basis(), c + Vector3(1.0, 1.95, 3.5)).looking_at(c + Vector3(0, 1.35, 0)), Vector2(0.3, 0.2), 58.0)
	if p.eu(): p.eu().boneco.visible = p.eu().vivo
	j.boneco.visible = true; _placas[alvo].visible = false; var de: Vector3 = j.global_position; var ate := c + Vector3(0, 0.3, 0.02); var y0: float = j.rotation.y
	Som.tocar("feixe_inicio"); var tw := create_tween(); tw.tween_method(func(k: float): if is_instance_valid(j): j.posicionar(de.lerp(ate, k) + Vector3.UP * sin(k * PI) * 2.0, lerp_angle(y0, 0.0, k)), 0.0, 1.0, 1.3)
	if await _parou(2.2, vez) or not is_instance_valid(j): return
	Som.laco("choque_laco", true, -2.0); j.boneco.choque = true; p.raios(c + Vector3(0, 1.3, 0.1), 3.2, 1.3); p.raios(c + Vector3(-0.95, 1.6, -0.5), 3.2, 0.6); p.raios(c + Vector3(0.95, 1.6, -0.5), 3.2, 0.6); _piscar(3.2, vez)
	if await _parou(3.2, vez) or not is_instance_valid(j): return
	# o choque acaba, silêncio... e sai o pum: som, nuvem verde e um pulinho na cadeira
	Som.laco("choque_laco", false); j.boneco.choque = false; Som.tocar("pum", 4.0); _nuvem(c + Vector3(0, 0.85, -0.1), Color(0.45, 0.85, 0.2, 0.55), 26, 0.9)
	var pulo := create_tween(); pulo.tween_method(func(k: float): if is_instance_valid(j): j.posicionar(ate + Vector3.UP * absf(sin(k * PI * 3.0)) * 0.13 * (1.0 - k), 0.0), 0.0, 1.0, 1.0)
	if await _parou(1.5, vez) or not is_instance_valid(j): return
	j.boneco.morrer_sentado(); Som.tocar("morte", -4.0, 0.7); _nuvem(c + Vector3(0, 2.0, 0), Color(0.35, 0.35, 0.38, 0.5), 20, 0.6)
	if await _parou(1.4, vez): return
	if Rede.regras.revelar: _titulo.text = "%s %s O SABOTADOR" % [nome.to_upper(), "ERA" if era else "NÃO ERA"]; _titulo.add_theme_color_override("font_color", T.VERDE if era else T.AMARELO)
	else: _titulo.text = "%s FOI ELETROCUTADO" % nome.to_upper()
	Som.tocar("tarefa_ok" if era else "erro")


func _parou(s: float, vez: int) -> bool:
	await get_tree().create_timer(s).timeout; return vez != _vez or _ui == null


func _piscar(s: float, vez: int) -> void:
	var t := 0.0
	while t < s and vez == _vez:
		var on := randf() > 0.4
		for l in p._luzes: l.visible = on
		await get_tree().create_timer(0.07).timeout; t += 0.07
	for l in p._luzes: l.visible = true


func _nuvem(pos: Vector3, cor: Color, n: int, vel: float) -> void:
	var c := CPUParticles3D.new(); c.position = pos; c.amount = n; c.lifetime = 2.2; c.one_shot = true; c.explosiveness = 0.75; c.direction = Vector3(0, 1, 0); c.spread = 70; c.initial_velocity_min = vel * 0.4; c.initial_velocity_max = vel * 1.3; c.gravity = Vector3(0, 0.35, 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.3
	var q := SphereMesh.new(); q.radius = 0.16; q.height = 0.32; q.radial_segments = 8; q.rings = 4; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material = m; c.mesh = q
	var g := Gradient.new(); g.set_color(0, cor); g.set_color(1, Color(cor, 0.0)); c.color_ramp = g; add_child(c); c.emitting = true; get_tree().create_timer(4.0).timeout.connect(c.queue_free)


func _limpar() -> void:
	if is_instance_valid(_botao): _botao.queue_free()
	_botao = null
	for id in _placas: _placas[id].queue_free()
	_placas = {}; _cartoes = {}; _quadro = null
	if _ui:
		if p.hud.chat.get_parent() == _ui: p.hud.chat.reparent(p.hud)
		_ui.queue_free(); _ui = null


func fechar() -> void:
	_vez += 1; etapa_atual = ""; _limpar(); _sumir(true); Som.laco("choque_laco", false)
	for l in p._luzes: l.visible = true
	for j in p.jogs.values(): j._nome.visible = not j.local; j.boneco.visible = true; j.boneco.choque = false
