extends Node
## Atualização automática: ao abrir, o jogo confere no GitHub se saiu versão nova, baixa só o pacote do jogo,
## confere se veio inteiro (SHA-256), troca e reabre. Se não der, joga na versão atual.

const T := preload("res://scripts/tema.gd")
const BASE := "https://raw.githubusercontent.com/weslleyjonas3785/gravidade-suspeita/main/atualizacao/"
const PASTA := "user://atualizacao/"
var _camada: CanvasLayer
var _txt: Label
var _barra: ProgressBar
var _http: HTTPRequest
var _total := 1


func _ready() -> void:
	if DisplayServer.get_name() == "headless" and not OS.has_environment("TESTE_ATUALIZA"): return
	DirAccess.make_dir_recursive_absolute(PASTA)
	if FileAccess.file_exists(_pacote() + ".velho"): DirAccess.remove_absolute(_pacote() + ".velho")
	await get_tree().create_timer(0.4).timeout; conferir()

func _no_godot() -> bool: return OS.has_feature("editor")
## O pacote que fica ao lado do .exe instalado.
func _pacote() -> String: return OS.get_executable_path().get_basename() + ".pck"

static func numero(v: String) -> int:
	var q := v.split("."); return (int(q[0]) * 10000 + int(q[1])) if q.size() == 2 and q[0].is_valid_int() and q[1].is_valid_int() else 0

func _pegar(url: String, arquivo := "") -> Array:
	_http = HTTPRequest.new(); _http.use_threads = true; _http.timeout = 8.0 if arquivo == "" else 0.0; _http.download_file = arquivo; add_child(_http)
	if _http.request(url, ["Cache-Control: no-cache"]) != OK: _http.queue_free(); return [false, PackedByteArray()]
	var r: Array = await _http.request_completed; _http.queue_free(); return [r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200, r[3]]

func conferir() -> void:
	var r := await _pegar(BASE + "versao.json?t=%d" % int(Time.get_unix_time_from_system()))
	if not r[0]: return
	var j = JSON.parse_string((r[1] as PackedByteArray).get_string_from_utf8())
	if not j is Dictionary or numero(str(j.get("versao", ""))) <= numero(Rede.versao()): return
	var v := str(j.versao); _total = maxi(int(j.get("tamanho", 1)), 1)
	while Rede.conectado() or Rede._procurando: await get_tree().create_timer(2.0).timeout # nunca no meio de uma sala
	if str(j.get("motor", "")) != "%d.%d" % [Engine.get_version_info().major, Engine.get_version_info().minor]:
		_pedir_instalador("Saiu a versão %s, que precisa do instalador novo." % v); return
	if _no_godot(): _janela("Saiu a versão %s. Este projeto ainda é a %s." % [v, Rede.versao()], [["JOGAR A VERSÃO NOVA", func(): _baixar(v, str(j.get("sha256", "")))], ["Continuar nesta", _fechar]]); return
	if _tentativas(v) >= 2: _pedir_instalador("Não consegui instalar a versão %s sozinho. Baixe o instalador novo." % v); return
	_baixar(v, str(j.get("sha256", "")))

## Quantas vezes esta versão já foi tentada (evita ficar reabrindo para sempre).
func _tentativas(v: String, soma := 0) -> int:
	var f := PASTA + "tentativas.txt"; var l := FileAccess.get_file_as_string(f).split(" ") if FileAccess.file_exists(f) else PackedStringArray(); var n := int(l[1]) if l.size() == 2 and l[0] == v else 0
	if soma > 0: n += soma; FileAccess.open(f, FileAccess.WRITE).store_string("%s %d" % [v, n])
	return n

func _baixar(v: String, sha: String) -> void:
	_janela("Atualizando para a versão %s..." % v, []); _barra.visible = true
	var arq := PASTA + "jogo-%s.pck" % v
	if not (FileAccess.file_exists(arq) and FileAccess.get_sha256(arq) == sha):
		for x in DirAccess.get_files_at(PASTA): if x.ends_with(".pck"): DirAccess.remove_absolute(PASTA + x)
		var r := await _pegar(BASE + "jogo-%s.pck" % v, arq)
		if not r[0] or sha.length() != 64 or FileAccess.get_sha256(arq) != sha:
			if FileAccess.file_exists(arq): DirAccess.remove_absolute(arq)
			_janela("Não consegui baixar a atualização agora. Tente de novo mais tarde.", [["OK", _fechar]]); return
	var args := []
	if _no_godot(): args = ["--main-pack", ProjectSettings.globalize_path(arq)]
	else:
		_tentativas(v, 1)
		if not _trocar(arq): _pedir_instalador("Não consegui trocar os arquivos para a versão %s. Baixe o instalador novo." % v); return
	_barra.value = 100; _txt.text = "Pronto! Abrindo a versão %s..." % v; await get_tree().create_timer(0.8).timeout
	if OS.create_process(OS.get_executable_path(), args) > 0: get_tree().quit()
	else: _janela("Atualizado! Feche e abra o jogo de novo.", [["FECHAR", func(): get_tree().quit()]])

func _pedir_instalador(msg: String) -> void:
	_janela(msg, [["BAIXAR", func(): OS.shell_open("https://github.com/weslleyjonas3785/gravidade-suspeita/tree/main/INSTALADOR"); _fechar()], ["Agora não", _fechar]])

## Troca o pacote instalado pelo novo. Se algo falhar, devolve o antigo.
func _trocar(arq: String) -> bool:
	var p := _pacote(); var novo := p + ".novo"
	if not FileAccess.file_exists(p) or DirAccess.copy_absolute(ProjectSettings.globalize_path(arq), novo) != OK or FileAccess.get_sha256(novo) != FileAccess.get_sha256(arq): return false
	if DirAccess.rename_absolute(p, p + ".velho") != OK: DirAccess.remove_absolute(novo); return false
	if DirAccess.rename_absolute(novo, p) != OK: DirAccess.rename_absolute(p + ".velho", p); return false
	return true

func _process(_d: float) -> void:
	if _barra and _barra.visible and is_instance_valid(_http) and _http.download_file != "": _barra.value = 100.0 * _http.get_downloaded_bytes() / _total

func _fechar() -> void:
	if _camada: _camada.queue_free(); _camada = null; _barra = null

func _janela(msg: String, botoes: Array) -> void:
	_fechar(); print("ATUALIZA: ", msg); _camada = CanvasLayer.new(); _camada.layer = 90; add_child(_camada)
	var f := ColorRect.new(); f.color = Color(0, 0, 0, 0.75); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); f.theme = T.tema(); _camada.add_child(f)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); f.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size.x = 620; c.add_child(p); var v := T.coluna(16); p.add_child(v)
	_txt = T.rotulo(msg, 26, Color.WHITE, true); _txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _txt.custom_minimum_size.x = 580; v.add_child(_txt)
	_barra = ProgressBar.new(); _barra.custom_minimum_size.y = 30; _barra.visible = false; v.add_child(_barra)
	for b in botoes: v.add_child(T.botao(b[0], b[1], 0, 24))
