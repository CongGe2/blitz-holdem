## Lobby.gd
## 游戏大厅 — 等待其他玩家加入

extends Control

var main: Control = null

const COLOR_TEXT = Color("#ffffff")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_PANEL = Color("#16213e")
const COLOR_BUTTON = Color("#e94560")

var player_list: VBoxContainer = null
var start_btn: Button = null

func _ready():
    anchor_right = 1
    anchor_bottom = 1
    
    # 标题
    var title = Label.new()
    title.text = "游戏大厅"
    title.add_theme_font_size_override("font_size", 36)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5
    title.anchor_right = 0.5
    title.anchor_top = 0.05
    title.offset_left = -100
    title.offset_right = 100
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)
    
    # 房间码
    var room_label = Label.new()
    room_label.text = "房间码: " + GameState.room_code
    room_label.add_theme_font_size_override("font_size", 24)
    room_label.add_theme_color_override("font_color", COLOR_TEXT)
    room_label.anchor_left = 0.5
    room_label.anchor_right = 0.5
    room_label.anchor_top = 0.15
    room_label.offset_left = -120
    room_label.offset_right = 120
    room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(room_label)
    
    # 玩家列表面板
    var list_panel = Panel.new()
    list_panel.anchor_left = 0.2
    list_panel.anchor_right = 0.8
    list_panel.anchor_top = 0.25
    list_panel.anchor_bottom = 0.65
    
    var panel_style = StyleBoxFlat.new()
    panel_style.bg_color = COLOR_PANEL
    panel_style.corner_radius_top_left = 10
    panel_style.corner_radius_top_right = 10
    panel_style.corner_radius_bottom_left = 10
    panel_style.corner_radius_bottom_right = 10
    list_panel.add_theme_stylebox_override("panel", panel_style)
    add_child(list_panel)
    
    # 列表标题
    var list_title = Label.new()
    list_title.text = "玩家列表 (%d/%d)" % [get_player_count(), GameState.max_players]
    list_title.add_theme_font_size_override("font_size", 20)
    list_title.add_theme_color_override("font_color", COLOR_ACCENT)
    list_title.anchor_left = 0.5
    list_title.anchor_right = 0.5
    list_title.offset_top = 10
    list_title.offset_left = -80
    list_title.offset_right = 80
    list_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    list_panel.add_child(list_title)
    
    # 玩家列表容器
    player_list = VBoxContainer.new()
    player_list.anchor_left = 0.1
    player_list.anchor_right = 0.9
    player_list.anchor_top = 0.15
    player_list.anchor_bottom = 0.9
    player_list.add_theme_constant_override("separation", 10)
    list_panel.add_child(player_list)
    
    # 更新玩家列表
    _update_player_list()
    
    # 开始游戏按钮（仅主机可见）
    if NetworkManager.is_host():
        start_btn = Button.new()
        start_btn.text = "开始游戏"
        start_btn.add_theme_font_size_override("font_size", 24)
        start_btn.add_theme_color_override("font_color", COLOR_TEXT)
        start_btn.anchor_left = 0.5
        start_btn.anchor_right = 0.5
        start_btn.anchor_top = 0.72
        start_btn.offset_left = -100
        start_btn.offset_right = 100
        start_btn.offset_bottom = 50
        start_btn.disabled = get_player_count() < 3
        start_btn.pressed.connect(_on_start_game)
        
        var btn_style = StyleBoxFlat.new()
        btn_style.bg_color = Color("#27ae60")
        btn_style.corner_radius_top_left = 10
        btn_style.corner_radius_top_right = 10
        btn_style.corner_radius_bottom_left = 10
        btn_style.corner_radius_bottom_right = 10
        start_btn.add_theme_stylebox_override("normal", btn_style)
        add_child(start_btn)
    else:
        var waiting_label = Label.new()
        waiting_label.text = "等待主机开始游戏..."
        waiting_label.add_theme_font_size_override("font_size", 18)
        waiting_label.add_theme_color_override("font_color", Color("#aaaaaa"))
        waiting_label.anchor_left = 0.5
        waiting_label.anchor_right = 0.5
        waiting_label.anchor_top = 0.72
        waiting_label.offset_left = -120
        waiting_label.offset_right = 120
        waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        add_child(waiting_label)
    
    # 返回按钮
    var back_btn = Button.new()
    back_btn.text = "返回"
    back_btn.add_theme_font_size_override("font_size", 18)
    back_btn.anchor_left = 0.5
    back_btn.anchor_right = 0.5
    back_btn.anchor_top = 0.85
    back_btn.offset_left = -60
    back_btn.offset_right = 60
    back_btn.offset_bottom = 40
    back_btn.pressed.connect(_on_back)
    add_child(back_btn)
    
    # 定期更新
    var timer = Timer.new()
    timer.wait_time = 1.0
    timer.autostart = true
    timer.timeout.connect(_update_player_list)
    add_child(timer)

func get_player_count() -> int:
    if GameState.current_game:
        return GameState.current_game.get_active_players().size()
    return 1

func _update_player_list() -> void:
    if not player_list:
        return
    
    # 清除旧项
    for child in player_list.get_children():
        child.queue_free()
    
    if not GameState.current_game:
        return
    
    for player in GameState.current_game.players:
        var row = HBoxContainer.new()
        row.add_theme_constant_override("separation", 20)
        
        var name_label = Label.new()
        name_label.text = player.name
        name_label.add_theme_font_size_override("font_size", 18)
        if player.id == GameState.my_player_id:
            name_label.add_theme_color_override("font_color", COLOR_ACCENT)
        else:
            name_label.add_theme_color_override("font_color", COLOR_TEXT)
        row.add_child(name_label)
        
        var status_label = Label.new()
        if player.id == GameState.my_player_id:
            status_label.text = " (你)"
        elif player.id == 1:
            status_label.text = " (主机)"
        status_label.add_theme_font_size_override("font_size", 14)
        status_label.add_theme_color_override("font_color", Color("#888888"))
        row.add_child(status_label)
        
        player_list.add_child(row)
    
    # 更新开始按钮状态
    if start_btn:
        var count = get_player_count()
        start_btn.disabled = count < 3
        start_btn.text = "开始游戏 (%d/4)" % count

func _on_start_game() -> void:
    if NetworkManager.is_host():
        NetworkManager.start_game.rpc()
        main.show_game_table()

func _on_back() -> void:
    NetworkManager.close_connection()
    GameState.reset()
    main.show_main_menu()
