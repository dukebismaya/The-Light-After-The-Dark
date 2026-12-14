extends Control

## Clean Full-Screen End-of-Prologue / Credit Scene (No modal box, no background circles!).
## Everything is mathematically centered and aligned in a single vertical layout over pitch black:
## Official Blackglass Studio Logo -> IN DEVELOPMENT -> Support Message -> Psych Summary ->
## Clickable bismaya.xyz & Buy Me a Coffee (@knoxcreates) links -> Exit to Main Menu / Replay.

signal exit_to_main_menu_requested
signal replay_prologue_requested

const STUDIO_LOGO_TEX: Texture2D = preload("res://assets/art/ui_icons/logo_blackglass_studio.png")
const ICON_EXIT: Texture2D = preload("res://assets/art/ui_icons/ui_exit.svg")
const ICON_RELOAD: Texture2D = preload("res://assets/art/ui_icons/ui_reload.svg")
const ICON_ABOUT: Texture2D = preload("res://assets/art/ui_icons/ui_tab_about.svg")
const ICON_COFFEE: Texture2D = preload("res://assets/art/ui_icons/deflect.svg")

const WEBSITE_URL: String = "https://bismaya.xyz"
const BMC_URL: String = "https://buymeacoffee.com/knoxcreates"

var _content: VBoxContainer
var _stats_lbl: Label
var _toast_lbl: Label
var _toast_tween: Tween
var _exit_btn: NoirGlassButton
var _replay_btn: NoirGlassButton
var _is_open: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _add_spacer(parent: VBoxContainer, height_px: float) -> void:
	var sp: Control = Control.new()
	sp.custom_minimum_size = Vector2(0.0, height_px)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sp)


func _build_ui() -> void:
	# Pure pitch-black cinema backdrop (no modal frame, no background circles)
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 1.0)
	add_child(bg)

	# Full-screen centered layout container — guarantees perfect alignment and zero overlap!
	_content = VBoxContainer.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_theme_constant_override("separation", 0)
	add_child(_content)

	# 1. Official Blackglass Studio Logo (expand_mode set BEFORE texture so it obeys 250x250 cleanly!)
	var logo: TextureRect = TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(250.0, 250.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.texture = STUDIO_LOGO_TEX
	_content.add_child(logo)

	_add_spacer(_content, 26.0)

	# 2. Status Micro-Tag
	var badge: Label = Label.new()
	badge.text = "PROLOGUE COMPLETE  //  ACTIVE DEVELOPMENT"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", NoirFonts.MONO)
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", Color("#F0A83A"))
	_content.add_child(badge)

	_add_spacer(_content, 8.0)

	# 3. IN DEVELOPMENT Display Headline
	var heading: Label = Label.new()
	heading.text = "IN DEVELOPMENT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", NoirFonts.DISPLAY)
	heading.add_theme_font_size_override("font_size", 68)
	heading.add_theme_color_override("font_color", Color("#F6F7FA"))
	_content.add_child(heading)

	_add_spacer(_content, 12.0)

	# Crisp Centered Crimson Accent Hairline
	var bar: ColorRect = ColorRect.new()
	bar.custom_minimum_size = Vector2(440.0, 2.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.color = Color("#E53E3E")
	_content.add_child(bar)

	_add_spacer(_content, 26.0)

	# 4. Support Message
	var msg: Label = Label.new()
	msg.text = "Thank you for experiencing the Prologue of The Light After the Break.\nThe full story is currently in development.\nIf you liked it so far, please consider supporting us."
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_override("font", NoirFonts.SERIF_ITALIC)
	msg.add_theme_font_size_override("font_size", 24)
	msg.add_theme_color_override("font_color", Color("#E4E8F0"))
	_content.add_child(msg)

	_add_spacer(_content, 20.0)

	# 5. Compact Run Psych Profile Summary
	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_override("font", NoirFonts.MONO)
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 0.80))
	_content.add_child(_stats_lbl)

	_add_spacer(_content, 36.0)

	# 6. Support Links Row (bismaya.xyz + Buy Me a Coffee @knoxcreates)
	var links_row: HBoxContainer = HBoxContainer.new()
	links_row.alignment = BoxContainer.ALIGNMENT_CENTER
	links_row.add_theme_constant_override("separation", 28)
	_content.add_child(links_row)

	var web_btn: NoirGlassButton = NoirGlassButton.new()
	web_btn.custom_minimum_size = Vector2(430.0, 66.0)
	web_btn.label_text = "WEBSITE  //  bismaya.xyz"
	web_btn.icon_texture = ICON_ABOUT
	web_btn.accent_color = Color("#9DD5F2")
	web_btn.chamfer_size = 12.0
	web_btn.center_content = true
	web_btn.label_font_size = 19
	web_btn.pressed.connect(func() -> void: _open_link(WEBSITE_URL, "OPENED  bismaya.xyz"))
	links_row.add_child(web_btn)

	var coffee_btn: NoirGlassButton = NoirGlassButton.new()
	coffee_btn.custom_minimum_size = Vector2(430.0, 66.0)
	coffee_btn.label_text = "BUY ME A COFFEE  //  @knoxcreates"
	coffee_btn.icon_texture = ICON_COFFEE
	coffee_btn.accent_color = Color("#F0A83A")
	coffee_btn.chamfer_size = 12.0
	coffee_btn.center_content = true
	coffee_btn.label_font_size = 19
	coffee_btn.pressed.connect(func() -> void: _open_link(BMC_URL, "OPENED  buymeacoffee.com/knoxcreates"))
	links_row.add_child(coffee_btn)

	_add_spacer(_content, 10.0)

	# Link-Opened Toast Feedback
	_toast_lbl = Label.new()
	_toast_lbl.custom_minimum_size = Vector2(0.0, 24.0)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_override("font", NoirFonts.MONO)
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", Color("#F0A83A"))
	_toast_lbl.modulate.a = 0.0
	_content.add_child(_toast_lbl)

	_add_spacer(_content, 18.0)

	# 7. Primary Navigation Row (EXIT TO MAIN MENU + REPLAY PROLOGUE)
	var actions_row: HBoxContainer = HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.add_theme_constant_override("separation", 28)
	_content.add_child(actions_row)

	_exit_btn = NoirGlassButton.new()
	_exit_btn.custom_minimum_size = Vector2(350.0, 66.0)
	_exit_btn.label_text = "EXIT TO MAIN MENU"
	_exit_btn.icon_texture = ICON_EXIT
	_exit_btn.accent_color = Color("#E53E3E")
	_exit_btn.chamfer_size = 12.0
	_exit_btn.solid_accent_fill = true
	_exit_btn.center_content = true
	_exit_btn.label_font_size = 20
	_exit_btn.pressed.connect(func() -> void:
		AudioFX.play_ui_confirm()
		close_screen()
		exit_to_main_menu_requested.emit()
	)
	actions_row.add_child(_exit_btn)

	_replay_btn = NoirGlassButton.new()
	_replay_btn.custom_minimum_size = Vector2(350.0, 66.0)
	_replay_btn.label_text = "REPLAY PROLOGUE"
	_replay_btn.icon_texture = ICON_RELOAD
	_replay_btn.accent_color = Color("#94A3B8")
	_replay_btn.chamfer_size = 12.0
	_replay_btn.center_content = true
	_replay_btn.label_font_size = 20
	_replay_btn.pressed.connect(func() -> void:
		AudioFX.play_ui_confirm()
		close_screen()
		replay_prologue_requested.emit()
	)
	actions_row.add_child(_replay_btn)


func _open_link(url: String, toast_msg: String) -> void:
	AudioFX.play_ui_confirm()
	OS.shell_open(url)
	_toast_lbl.text = toast_msg
	if _toast_tween != null and _toast_tween.is_running():
		_toast_tween.kill()
	_toast_lbl.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.45)


func open_screen(summary_text: String = "") -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_is_open = true
	visible = true
	_stats_lbl.text = summary_text
	_toast_lbl.modulate.a = 0.0
	_exit_btn.set_highlighted(true)
	_replay_btn.set_highlighted(false)

	modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.70).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close_screen() -> void:
	_is_open = false
	visible = false
	if _toast_tween != null and _toast_tween.is_running():
		_toast_tween.kill()
