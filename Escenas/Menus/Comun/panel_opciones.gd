extends VBoxContainer

# Opciones del juego en tres solapas: AUDIO, VIDEO y CONTROLES.
# Lo usan el menú de pausa y el menú principal (dentro de menu_pausa.gd).
# Los cambios se aplican al instante y se guardan en disco al cerrar.

signal cerrado

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")

var _solapas: Array[Button] = []
var _paginas: Array[Control] = []
var _solapa_actual := 0
var _boton_volver: Button
var _ayuda: Label

# Controles: botón de cada acción y la acción que espera una tecla nueva.
var _botones_tecla := {}
var _esperando := ""

func _ready() -> void:
	add_theme_constant_override("separation", 6)

	var fila_solapas := HBoxContainer.new()
	fila_solapas.add_theme_constant_override("separation", 4)
	add_child(fila_solapas)
	for i in 3:
		var b := E.boton(["AUDIO", "VIDEO", "CONTROLES"][i], 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_mostrar_solapa.bind(i))
		b.focus_entered.connect(_mostrar_solapa.bind(i))
		fila_solapas.add_child(b)
		_solapas.append(b)

	var hoja := PanelContainer.new()
	hoja.add_theme_stylebox_override("panel", E.caja(Color("e3cf9f"), E.BORDE_HOJA, 1, 8, 6))
	hoja.custom_minimum_size = Vector2(0, 150)
	add_child(hoja)
	for pagina in [_pagina_audio(), _pagina_video(), _pagina_controles()]:
		hoja.add_child(pagina)
		_paginas.append(pagina)

	_ayuda = E.etiqueta("", 8, E.TINTA_SUAVE)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_ayuda)

	_boton_volver = E.boton("VOLVER")
	_boton_volver.pressed.connect(_cerrar)
	add_child(_boton_volver)
	_mostrar_solapa(0)

func enfocar() -> void:
	_solapas[_solapa_actual].grab_focus()

func _mostrar_solapa(i: int) -> void:
	_solapa_actual = i
	for j in _paginas.size():
		_paginas[j].visible = j == i
		var activa := j == i
		_solapas[j].add_theme_stylebox_override("normal",
			E.caja(Color("d9b871") if activa else E.PERGAMINO_BOTON, E.MARCO, 2, 8, 2, 2))
	_ayuda.text = [
		"A / D o flechas para ajustar el volumen.",
		"A / D o ENTER para cambiar cada opción.",
		"ENTER sobre una tecla y pulsá la nueva. ESC cancela.",
	][i]

# Lo llama la ventana al pulsar ESC. true = lo resolvió el panel (no cerrar).
func atras() -> bool:
	if _esperando != "":
		_cancelar_espera()
		return true
	_cerrar()
	return true

func _cerrar() -> void:
	EstadoJuego.guardar_opciones()
	cerrado.emit()

# ---------------------------------------------------------------- audio
func _pagina_audio() -> Control:
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 12)
	for par in [["GENERAL", "volumen_general"], ["MÚSICA", "volumen_musica"], ["EFECTOS", "volumen_efectos"]]:
		grilla.add_child(_nombre(par[0], 70))
		var barra := E.barra(EstadoJuego.get(par[1]))
		var porcentaje := E.etiqueta("", 10, E.TINTA, E.FUENTE_NEGRITA)
		porcentaje.custom_minimum_size = Vector2(30, 0)
		porcentaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var al_cambiar := func(v: float):
			EstadoJuego.set(par[1], v)
			EstadoJuego.aplicar_audio()
			porcentaje.text = "%d%%" % roundi(v * 100.0)
		barra.value_changed.connect(al_cambiar)
		al_cambiar.call(barra.value)
		grilla.add_child(barra)
		grilla.add_child(porcentaje)
	return grilla

# ---------------------------------------------------------------- video
func _pagina_video() -> Control:
	var grilla := GridContainer.new()
	grilla.columns = 2
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 10)

	grilla.add_child(_nombre("RESOLUCIÓN", 96))
	var b_res := E.boton("")
	b_res.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pintar_res := func():
		var r: Vector2i = EstadoJuego.RESOLUCIONES[EstadoJuego.resolucion]
		b_res.text = "<  %d x %d  >" % [r.x, r.y]
		b_res.disabled = EstadoJuego.pantalla_completa
	E.hacer_giratorio(b_res, func(paso: int):
		var n := EstadoJuego.RESOLUCIONES.size()
		EstadoJuego.resolucion = (EstadoJuego.resolucion + paso + n) % n
		EstadoJuego.aplicar_video()
		pintar_res.call())
	grilla.add_child(b_res)

	grilla.add_child(_nombre("PANTALLA COMPLETA", 96))
	var b_completa := E.boton("")
	E.hacer_giratorio(b_completa, func(_paso: int):
		EstadoJuego.pantalla_completa = not EstadoJuego.pantalla_completa
		EstadoJuego.aplicar_video()
		b_completa.text = "<  SÍ  >" if EstadoJuego.pantalla_completa else "<  NO  >"
		pintar_res.call())
	b_completa.text = "<  SÍ  >" if EstadoJuego.pantalla_completa else "<  NO  >"
	grilla.add_child(b_completa)

	grilla.add_child(_nombre("V-SYNC", 96))
	var b_vsync := E.boton("")
	E.hacer_giratorio(b_vsync, func(_paso: int):
		EstadoJuego.vsync = not EstadoJuego.vsync
		EstadoJuego.aplicar_video()
		b_vsync.text = "<  SÍ  >" if EstadoJuego.vsync else "<  NO  >")
	b_vsync.text = "<  SÍ  >" if EstadoJuego.vsync else "<  NO  >"
	grilla.add_child(b_vsync)
	pintar_res.call()
	return grilla

# ---------------------------------------------------------------- controles
func _pagina_controles() -> Control:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	var grilla := GridContainer.new()
	grilla.columns = 4
	grilla.add_theme_constant_override("h_separation", 6)
	grilla.add_theme_constant_override("v_separation", 3)
	caja.add_child(grilla)
	for par in EstadoJuego.ACCIONES_REMAPEABLES:
		grilla.add_child(_nombre(par[1].to_upper(), 74, 8))
		var b := E.boton("", 16, 8)
		b.custom_minimum_size.x = 76
		b.pressed.connect(_esperar_tecla.bind(par[0]))
		grilla.add_child(b)
		_botones_tecla[par[0]] = b
	var restablecer := E.boton("RESTABLECER TECLAS", 16, 8)
	restablecer.pressed.connect(func():
		_cancelar_espera()
		EstadoJuego.restablecer_controles()
		_pintar_teclas())
	caja.add_child(restablecer)
	_pintar_teclas()
	return caja

func _pintar_teclas() -> void:
	for accion in _botones_tecla:
		_botones_tecla[accion].text = EstadoJuego.nombre_tecla(EstadoJuego.tecla_de(accion))

func _esperar_tecla(accion: String) -> void:
	_cancelar_espera()
	_esperando = accion
	_botones_tecla[accion].text = "PULSÁ UNA TECLA"

func _cancelar_espera() -> void:
	_esperando = ""
	_pintar_teclas()

# Mientras espera una tecla, la toma antes que nadie (ni la GUI ni la pausa la ven).
func _input(event: InputEvent) -> void:
	if _esperando == "" or not (event is InputEventKey) or not event.pressed or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var tecla: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	var accion := _esperando
	if tecla != KEY_ESCAPE:
		EstadoJuego.cambiar_tecla(accion, tecla)
	_cancelar_espera()
	_botones_tecla[accion].grab_focus()

func _nombre(texto: String, ancho: int, tam := 10) -> Label:
	var l := E.etiqueta(texto, tam, E.TINTA, E.FUENTE_NEGRITA)
	l.custom_minimum_size = Vector2(ancho, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
