extends RefCounted
## Ajudante da VPN: o passo a passo fica guardado em dados/vpn.txt e é aberto pelo próprio jogo.

const T := preload("res://scripts/tema.gd")

static func roteiro(dono: bool) -> String:
	return FileAccess.get_file_as_string("res://dados/vpn.txt").replace("\r", "").replace("@OP@", "1" if dono else "2").replace("\n", "\r\n")

## Abre a janela que instala (se faltar) e liga a VPN. Devolve "" se deu certo ou o motivo.
static func ligar(dono: bool) -> String:
	if OS.get_name() != "Windows": return "A VPN automática só funciona no Windows."
	var f := FileAccess.open("user://ligar_vpn.bat", FileAccess.WRITE)
	if f == null: return "Não consegui preparar a VPN neste computador."
	f.store_string(roteiro(dono)); f.close()
	return "" if OS.shell_open(ProjectSettings.globalize_path("user://ligar_vpn.bat")) == OK else "O Windows não deixou abrir a ajuda da VPN."

## Quadro para as telas de criar e de entrar: mostra se está ligada e tem o botão.
static func quadro(dono: bool, aviso: Callable) -> Control:
	var v := T.coluna(6); var l := T.rotulo("", 17, Color.WHITE, true); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 500; v.add_child(l)
	v.add_child(T.botao("LIGAR VPN", func(): var e := ligar(dono); aviso.call(e if e != "" else "Siga os passos na janela preta que abriu e depois volte aqui.")))
	var t := Timer.new(); t.wait_time = 1.5; t.autostart = true; v.add_child(t)
	var ver := func():
		var on: bool = Rede.ip_vpn() != ""; l.text = "VPN ligada! Amigos na mesma rede da VPN conseguem jogar." if on else "Amigos em outras casas? Todos precisam ligar a VPN."; l.add_theme_color_override("font_color", T.VERDE if on else T.AMARELO)
	t.timeout.connect(ver); ver.call(); return v
