extends VBoxContainer
## Regras da sala: usado ao criar a partida e na engrenagem do anfitrião.

const T := preload("res://scripts/tema.gd")

func _ready() -> void:
	add_theme_constant_override("separation", 10); var dentro := Rede.anfitriao()
	for k in Config.REGRAS:
		var g: Array = Config.REGRAS[k]; var l := T.linha(12); add_child(l); var n := T.rotulo(g[0], 19); n.custom_minimum_size.x = 220; l.add_child(n)
		var v: int = (Rede.regras if dentro else Config.dados.regras)[k]; var q := T.rotulo("", 20, T.AMARELO, true); q.custom_minimum_size.x = 100
		var muda := func(s: int):
			var d: Dictionary = Rede.regras if dentro else Config.dados.regras; var x := clampi(d[k] + s * g[3], g[1], g[2])
			if dentro: Rede.mudar_regra(k, x)
			else: d[k] = x
			q.text = "%d %s" % [x, g[4]]
		q.text = "%d %s" % [v, g[4]]; l.add_child(T.botao("-", muda.bind(-1), 56)); l.add_child(q); l.add_child(T.botao("+", muda.bind(1), 56))
	add_child(T.rotulo("2 sabotadores só valem com 7 ou mais jogadores", 15, Color(1, 1, 1, 0.6), true))
