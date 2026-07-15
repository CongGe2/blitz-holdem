## MainMenu.gd — 主菜单：单人/创建/加入/主题
extends Control

var main: Control = null

const COLOR_BG = Color("#1a1a2e")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_TEXT = Color("#ffffff")
const COLOR_PANEL = Color("#16213e")
const COLOR_BUTTON = Color("#e94560")
const COLOR_BUTTON_HOVER = Color("#ff6b81")

var name_input: LineEdit = null
var room_code_input: LineEdit = null
var server_ip_input: LineEdit = null
var info_panel: Control = null

const THEME_NAMES = ["经典绿", "深色底", "赌场桌"]

func _ready():
    anchor_right = 1; anchor_bottom = 1

    var title = Label.new()
    title.text = "🃏 极速德州"
    title.add_theme_font_size_override("font_size", 48)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5; title.anchor_right = 0.5; title.anchor_top = 0.06
    title.offset_left = -150; title.offset_right = 150
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)

    var subtitle = Label.new()
    subtitle.text = "Blitz Hold'em — 3-4人快速德州扑克"
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color("#aaaaaa"))
    subtitle.anchor_left = 0.5; subtitle.anchor_right = 0.5; subtitle.anchor_top = 0.14
    subtitle.offset_left = -200; subtitle.offset_right = 200
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(subtitle)

    # Name input
    name_input = LineEdit.new()
    name_input.placeholder_text = "输入你的名字..."
    name_input.add_theme_font_size_override("font_size", 20)
    name_input.add_theme_color_override("font_color", COLOR_TEXT)
    name_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    name_input.anchor_left = 0.5; name_input.anchor_right = 0.5; name_input.anchor_top = 0.22
    name_input.offset_left = -150; name_input.offset_right = 150; name_input.offset_bottom = 40
    name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(name_input)

    # Buttons
    var solo_btn = _create_btn("🤖 单人模式 (vs AI)", 0.30)
    solo_btn.pressed.connect(_on_single_player); add_child(solo_btn)

    var create_btn = _create_btn("创建房间", 0.38)
    create_btn.pressed.connect(_on_create_room); add_child(create_btn)

    # Server IP
    server_ip_input = LineEdit.new()
    server_ip_input.placeholder_text = "服务器地址..."
    server_ip_input.add_theme_font_size_override("font_size", 16)
    server_ip_input.add_theme_color_override("font_color", COLOR_TEXT)
    server_ip_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    server_ip_input.anchor_left = 0.5; server_ip_input.anchor_right = 0.5; server_ip_input.anchor_top = 0.46
    server_ip_input.offset_left = -140; server_ip_input.offset_right = 80; server_ip_input.offset_bottom = 36
    server_ip_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(server_ip_input)

    # Room code
    room_code_input = LineEdit.new()
    room_code_input.placeholder_text = "输入6位房间码..."
    room_code_input.add_theme_font_size_override("font_size", 16)
    room_code_input.add_theme_color_override("font_color", COLOR_TEXT)
    room_code_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    room_code_input.anchor_left = 0.5; room_code_input.anchor_right = 0.5; room_code_input.anchor_top = 0.52
    room_code_input.offset_left = -120; room_code_input.offset_right = 80; room_code_input.offset_bottom = 36
    room_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(room_code_input)

    var join_btn = _create_btn("加入房间", 0.58)
    join_btn.pressed.connect(_on_join_room); add_child(join_btn)

    var rules_btn = _create_btn("游戏规则", 0.66)
    rules_btn.pressed.connect(_on_show_rules); add_child(rules_btn)

    # Theme toggle
    var theme_label = Label.new()
    theme_label.name = "ThemeLabel"
    theme_label.text = "主题: " + THEME_NAMES[GameState.bg_theme]
    theme_label.add_theme_font_size_override("font_size", 14)
    theme_label.add_theme_color_override("font_color", Color("#aaaaaa"))
    theme_label.anchor_left = 0.5; theme_label.anchor_right = 0.5; theme_label.anchor_top = 0.74
    theme_label.offset_left = -80; theme_label.offset_right = 80
    theme_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(theme_label)

    var theme_btn = _create_small_btn("🔄 切换主题", 0.78)
    theme_btn.pressed.connect(func():
        GameState.bg_theme = (GameState.bg_theme + 1) % 3
        theme_label.text = "主题: " + THEME_NAMES[GameState.bg_theme]
    )
    add_child(theme_btn)

    # Version
    var version = Label.new()
    version.text = "v1.0 | Summer Engine"
    version.add_theme_font_size_override("font_size", 12)
    version.add_theme_color_override("font_color", Color("#555555"))
    version.anchor_left = 0.5; version.anchor_right = 0.5; version.anchor_top = 0.95
    version.offset_left = -60; version.offset_right = 60
    version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(version)

func _create_btn(text: String, top: float) -> Button:
    var btn = Button.new()
    btn.text = text
    btn.add_theme_font_size_override("font_size", 20)
    btn.add_theme_color_override("font_color", COLOR_TEXT)
    btn.anchor_left = 0.5; btn.anchor_right = 0.5; btn.anchor_top = top
    btn.offset_left = -110; btn.offset_right = 110; btn.offset_bottom = 42
    var s = StyleBoxFlat.new(); s.bg_color = COLOR_BUTTON
    s.corner_radius_top_left = 8; s.corner_radius_top_right = 8
    s.corner_radius_bottom_left = 8; s.corner_radius_bottom_right = 8
    btn.add_theme_stylebox_override("normal", s)
    var h = s.duplicate(); h.bg_color = COLOR_BUTTON_HOVER
    btn.add_theme_stylebox_override("hover", h)
    return btn

func _create_small_btn(text: String, top: float) -> Button:
    var btn = Button.new()
    btn.text = text
    btn.add_theme_font_size_override("font_size", 15)
    btn.add_theme_color_override("font_color", COLOR_TEXT)
    btn.anchor_left = 0.5; btn.anchor_right = 0.5; btn.anchor_top = top
    btn.offset_left = -80; btn.offset_right = 80; btn.offset_bottom = 35
    var s = StyleBoxFlat.new(); s.bg_color = Color("#333366")
    s.corner_radius_top_left = 6; s.corner_radius_top_right = 6
    s.corner_radius_bottom_left = 6; s.corner_radius_bottom_right = 6
    btn.add_theme_stylebox_override("normal", s)
    var h = s.duplicate(); h.bg_color = Color("#444488")
    btn.add_theme_stylebox_override("hover", h)
    return btn

func _on_single_player() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家"
    GameState.create_game(player_name)
    GameState.is_single_player = true
    var ai_names = ["机器人小明", "机器人小红", "机器人老张"]
    for i in range(3):
        var ai_id = 10 + i
        GameState.current_game.add_player(ai_id, ai_names[i])
        GameState.ai_player_ids.append(ai_id)
    ChatManager.add_system_message("单人模式启动！你 vs 3个AI")
    main.show_game_table()

func _on_create_room() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家" + str(randi() % 1000)
    if NetworkManager.create_host():
        GameState.create_game(player_name)
        ChatManager.add_system_message("房间已创建！房间码: " + GameState.room_code)
        main.show_lobby()
    else:
        _show_error("创建房间失败")

func _on_join_room() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家" + str(randi() % 1000)
    var address = server_ip_input.text.strip_edges()
    if address.is_empty(): address = "127.0.0.1"
    if NetworkManager.join_host(address):
        GameState.join_game(player_name, room_code_input.text.strip_edges().to_upper())
        ChatManager.add_system_message("正在连接 %s ..." % address)
    else:
        _show_error("连接失败")

func _on_show_rules() -> void:
    if info_panel: info_panel.queue_free(); info_panel = null; return
    info_panel = _create_rules_panel(); add_child(info_panel)

func _create_rules_panel() -> Control:
    var panel = Panel.new()
    panel.anchor_left = 0.1; panel.anchor_right = 0.9; panel.anchor_top = 0.1; panel.anchor_bottom = 0.9
    var s = StyleBoxFlat.new(); s.bg_color = COLOR_PANEL
    s.corner_radius_top_left = 12; s.corner_radius_top_right = 12
    s.corner_radius_bottom_left = 12; s.corner_radius_bottom_right = 12
    panel.add_theme_stylebox_override("panel", s)
    var title = Label.new(); title.text = "游戏规则"
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5; title.anchor_right = 0.5; title.offset_top = 15
    title.offset_left = -60; title.offset_right = 60
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(title)
    var rules = RichTextLabel.new()
    rules.anchor_left = 0.05; rules.anchor_right = 0.95; rules.anchor_top = 0.12; rules.anchor_bottom = 0.85
    rules.add_theme_font_size_override("normal_font_size", 14)
    rules.add_theme_color_override("default_color", COLOR_TEXT)
    rules.bbcode_enabled = true; rules.text = _get_rules_text()
    panel.add_child(rules)
    var close_btn = Button.new(); close_btn.text = "关闭"
    close_btn.anchor_left = 0.5; close_btn.anchor_right = 0.5; close_btn.anchor_top = 0.88
    close_btn.offset_left = -50; close_btn.offset_right = 50; close_btn.offset_bottom = 35
    close_btn.pressed.connect(func(): panel.queue_free(); info_panel = null)
    panel.add_child(close_btn)
    return panel

func _get_rules_text() -> String:
    return """[color=#f1c40f]基本规则[/color]
• 3-4人德州扑克，起始筹码2000
• 每局由大盲注玩家选择：标准版 或 随机变体
• 每轮下注限时20秒，超时自动弃牌
• 盲注每2分钟升级
• 最后存活者获胜

[color=#f1c40f]规则变体[/color]
• 六张底牌 / 一明一暗 / 换牌权 / 最后多翻一张 / 王牌入侵 / 强制亮牌

[color=#f1c40f]借款系统[/color]
• 借款50-500（50的倍数），利息10%，5回合内还清

[color=#f1c40f]操作[/color]
• F:弃牌  C:跟注  R:加注  A:全押"""

func _show_error(msg: String) -> void:
    ChatManager.add_system_message("[错误] " + msg)
