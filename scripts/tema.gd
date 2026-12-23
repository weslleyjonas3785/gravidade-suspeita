extends RefCounted
## Peças prontas de interface, para tudo ter a mesma cara.

const FUNDO := Color(0.05, 0.07, 0.14, 0.94)
const LINHA := Color(0.25, 0.75, 1.0)
const AMARELO := Color(1.0, 0.76, 0.24)
const VERDE := Color(0.35, 1.0, 0.6)
const VERMELHO := Color(1.0, 0.32, 0.28)

static func caixa(cor := FUNDO, borda := LINHA, larg := 2, canto := 10, margem := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = cor; s.border_color = borda; s.set_border_width_all(larg); s.set_corner_radius_all(canto); s.set_content_margin_all(margem); return s

static func tema() -> Theme:
	var t := Theme.new(); t.default_font_size = 18
	t.set_stylebox("panel", "PanelContainer", caixa())
	for e in [["normal", Color("1d2a4d"), Color("3a62a8")], ["hover", Color("29407a"), LINHA], ["pressed", Color("3c8fd0"), Color.WHITE], ["disabled", Color("1a1e2c"), Color("333a4e")], ["focus", Color(0, 0, 0, 0), LINHA]]:
		t.set_stylebox(e[0], "Button", caixa(e[1], e[2], 2, 8, 10)); t.set_stylebox(e[0], "OptionButton", caixa(e[1], e[2], 2, 8, 8))
	t.set_stylebox("normal", "LineEdit", caixa(Color("0b1022"), Color("3a62a8"), 2, 8, 9)); t.set_stylebox("focus", "LineEdit", caixa(Color("0b1022"), LINHA, 2, 8, 9))
	t.set_stylebox("panel", "TabContainer", caixa(Color(0.04, 0.06, 0.12, 0.6), Color("2a3c66"), 1, 8, 16))
	t.set_stylebox("tab_selected", "TabContainer", caixa(Color("29407a"), LINHA, 1, 6, 10)); t.set_stylebox("tab_unselected", "TabContainer", caixa(Color("141c34"), Color("2a3c66"), 1, 6, 10)); t.set_stylebox("tab_hovered", "TabContainer", caixa(Color("1d2a4d"), LINHA, 1, 6, 10))
	return t

static func rotulo(txt: String, tam := 18, cor := Color.WHITE, centro := false) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", cor); l.add_theme_constant_override("outline_size", maxi(3, tam / 5)); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	if centro: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func botao(txt: String, f: Callable, larg := 0, tam := 18) -> Button:
	var b := Button.new(); b.text = txt; b.custom_minimum_size = Vector2(larg, tam * 2.3); b.add_theme_font_size_override("font_size", tam); b.pressed.connect(func(): Som.tocar("clique")); b.pressed.connect(f); return b

static func coluna(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v

static func linha(sep := 10) -> HBoxContainer:
	var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v

## Janela centralizada com fundo escurecido. Devolve [raiz, conteúdo].
static func janela(titulo: String, tam: Vector2) -> Array:
	var r := Control.new(); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.theme = tema()
	var f := ColorRect.new(); f.color = Color(0, 0, 0, 0.45); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.add_child(f)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.add_child(c)
	var p := PanelContainer.new(); p.custom_minimum_size = tam; c.add_child(p)
	var v := coluna(12); p.add_child(v); v.add_child(rotulo(titulo, 26, LINHA, true)); return [r, v]
