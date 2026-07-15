## GameTable.gd
## 游戏桌面 — 核心游戏画面

extends Control

var main: Control = null

## 常量
const COLOR_TABLE = Color("#1a5c3a")
const COLOR_TABLE_BORDER = Color("#0d3b1f")
const COLOR_TEXT = Color("#ffffff")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_GOLD = Color("#f1c40f")

## 子节点引用
var table_bg: Control = null
var community_cards_container: HBoxContainer = null
var pot_label: Label = null
var phase_label: Label = null
var timer_label: Label = null
var blind_label: Label = null
var variant_label: Label = null

var player_panels: Dictionary = {}  # {player_id: PlayerPanel}
var betting_ui: Control = null
var chat_panel: Control = null
var loan_ui: Control = null
var variant_selector: Control = null

var card_scene = preload("res://scenes/ui/poker_card.gd")
var ai_controller = null
var _last_pot: int = 0

func _ready():
    anchor_right = 1
    anchor_bottom = 1

    _build_table()
    _setup_game_callbacks()

    # 单人模式：初始化AI并自动开始
    if GameState.is_single_player:
        GameState.current_game.use_timer = false
        ai_controller = load("res://scripts/ai_controller.gd").new()
        ai_controller.name = "AIController"
        ai_controller.setup(GameState.current_game, self)
        add_child(ai_controller)
        for ai_id in GameState.ai_player_ids:
            ai_controller.register_ai(ai_id)
        GameState.current_game.start_game()

    # 刷新状态
    if GameState.current_game:
        _refresh_all()

## 构建桌面UI
func _build_table() -> void:
    # 桌面背景 — 支持图片或纯色
    var bg_paths = [
        "",  # 0 = classic green (ColorRect below)
        "res://assets/bg_default.png",
        "res://assets/bg_casino.jpg",
    ]
    var theme_idx = GameState.bg_theme
    if theme_idx > 0 and theme_idx < bg_paths.size() and ResourceLoader.exists(bg_paths[theme_idx]):
        var tex = ResourceLoader.load(bg_paths[theme_idx])
        if tex:
            table_bg = TextureRect.new()
            table_bg.texture = tex
            table_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            table_bg.stretch_mode = TextureRect.STRETCH_SCALE
            table_bg.anchor_right = 1
            table_bg.anchor_bottom = 1
            add_child(table_bg)
        else:
            _add_solid_bg()
    else:
        _add_solid_bg()
    
    # 桌面椭圆装饰（用Panel模拟）
    var table_oval = Panel.new()
    table_oval.anchor_left = 0.05
    table_oval.anchor_right = 0.95
    table_oval.anchor_top = 0.1
    table_oval.anchor_bottom = 0.65
    
    var oval_style = StyleBoxFlat.new()
    oval_style.bg_color = Color("#145030")
    oval_style.corner_radius_top_left = 200
    oval_style.corner_radius_top_right = 200
    oval_style.corner_radius_bottom_left = 200
    oval_style.corner_radius_bottom_right = 200
    oval_style.border_width_left = 8
    oval_style.border_width_top = 8
    oval_style.border_width_right = 8
    oval_style.border_width_bottom = 8
    oval_style.border_color = COLOR_TABLE_BORDER
    table_oval.add_theme_stylebox_override("panel", oval_style)
    add_child(table_oval)
    
    # 顶部信息栏
    var top_bar = HBoxContainer.new()
    top_bar.anchor_left = 0.02
    top_bar.anchor_right = 0.98
    top_bar.anchor_top = 0.02
    top_bar.anchor_bottom = 0.08
    top_bar.add_theme_constant_override("separation", 20)
    add_child(top_bar)
    
    blind_label = Label.new()
    blind_label.add_theme_font_size_override("font_size", 16)
    blind_label.add_theme_color_override("font_color", COLOR_ACCENT)
    top_bar.add_child(blind_label)
    
    phase_label = Label.new()
    phase_label.add_theme_font_size_override("font_size", 16)
    phase_label.add_theme_color_override("font_color", COLOR_TEXT)
    top_bar.add_child(phase_label)
    
    variant_label = Label.new()
    variant_label.add_theme_font_size_override("font_size", 14)
    variant_label.add_theme_color_override("font_color", Color("#66ccff"))
    top_bar.add_child(variant_label)
    
    timer_label = Label.new()
    timer_label.add_theme_font_size_override("font_size", 20)
    timer_label.add_theme_color_override("font_color", Color("#ff6666"))
    top_bar.add_child(timer_label)
    
    # 公共牌区域（桌面中央）
    var cc_panel = Panel.new()
    cc_panel.anchor_left = 0.3
    cc_panel.anchor_right = 0.7
    cc_panel.anchor_top = 0.3
    cc_panel.anchor_bottom = 0.42
    
    var cc_style = StyleBoxFlat.new()
    cc_style.bg_color = Color("#0d3b1f")
    cc_style.corner_radius_top_left = 10
    cc_style.corner_radius_top_right = 10
    cc_style.corner_radius_bottom_left = 10
    cc_style.corner_radius_bottom_right = 10
    cc_panel.add_theme_stylebox_override("panel", cc_style)
    add_child(cc_panel)
    
    community_cards_container = HBoxContainer.new()
    community_cards_container.anchor_left = 0.05
    community_cards_container.anchor_right = 0.95
    community_cards_container.anchor_top = 0.1
    community_cards_container.anchor_bottom = 0.9
    community_cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
    community_cards_container.add_theme_constant_override("separation", 8)
    cc_panel.add_child(community_cards_container)
    
    # 底池标签
    pot_label = Label.new()
    pot_label.add_theme_font_size_override("font_size", 22)
    pot_label.add_theme_color_override("font_color", COLOR_GOLD)
    pot_label.anchor_left = 0.5
    pot_label.anchor_right = 0.5
    pot_label.anchor_top = 0.22
    pot_label.offset_left = -100
    pot_label.offset_right = 100
    pot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(pot_label)
    
    # 创建玩家面板
    _create_player_panels()
    
    # 下注操作UI
    betting_ui = preload("res://scenes/ui/betting_ui.gd").new()
    betting_ui.name = "BettingUI"
    betting_ui.game_table = self
    betting_ui.anchor_left = 0.2
    betting_ui.anchor_right = 0.8
    betting_ui.anchor_top = 0.7
    betting_ui.anchor_bottom = 0.85
    add_child(betting_ui)
    
    # 聊天面板（全屏覆盖层，默认隐藏）
    chat_panel = preload("res://scenes/ui/chat_panel.gd").new()
    chat_panel.name = "ChatPanel"
    chat_panel.hide()
    add_child(chat_panel)

    # 聊天切换按钮
    var chat_toggle = Button.new()
    chat_toggle.text = "💬"
    chat_toggle.add_theme_font_size_override("font_size", 20)
    chat_toggle.anchor_left = 0.02
    chat_toggle.anchor_right = 0.07
    chat_toggle.anchor_top = 0.88
    chat_toggle.anchor_bottom = 0.94
    chat_toggle.pressed.connect(func(): chat_panel.visible = not chat_panel.visible)
    var cts = StyleBoxFlat.new(); cts.bg_color = Color("#333355"); cts.corner_radius_top_left = 6; cts.corner_radius_top_right = 6; cts.corner_radius_bottom_left = 6; cts.corner_radius_bottom_right = 6
    chat_toggle.add_theme_stylebox_override("normal", cts)
    add_child(chat_toggle)

    # 借款按钮
    var loan_btn = Button.new()
    loan_btn.text = "💰 借款"
    loan_btn.add_theme_font_size_override("font_size", 14)
    loan_btn.anchor_left = 0.75
    loan_btn.anchor_right = 0.85
    loan_btn.anchor_top = 0.87
    loan_btn.offset_bottom = 35
    loan_btn.pressed.connect(_show_loan_ui)
    add_child(loan_btn)

    # 返回菜单按钮
    var menu_btn = Button.new()
    menu_btn.text = "菜单"
    menu_btn.add_theme_font_size_override("font_size", 14)
    menu_btn.anchor_left = 0.87
    menu_btn.anchor_right = 0.95
    menu_btn.anchor_top = 0.87
    menu_btn.offset_bottom = 35
    menu_btn.pressed.connect(_show_menu)
    add_child(menu_btn)

    # 重试AI按钮
    var retry_btn = Button.new()
    retry_btn.text = "🔄 重试AI"
    retry_btn.add_theme_font_size_override("font_size", 13)
    retry_btn.anchor_left = 0.87
    retry_btn.anchor_right = 0.95
    retry_btn.anchor_top = 0.92
    retry_btn.offset_bottom = 35
    retry_btn.pressed.connect(_retry_ai)
    var rbs = StyleBoxFlat.new(); rbs.bg_color = Color("#8B4513"); rbs.corner_radius_top_left = 6; rbs.corner_radius_top_right = 6; rbs.corner_radius_bottom_left = 6; rbs.corner_radius_bottom_right = 6
    retry_btn.add_theme_stylebox_override("normal", rbs)
    add_child(retry_btn)

## 创建玩家面板（4个位置）
func _create_player_panels() -> void:
    if not GameState.current_game:
        return
    
    var positions = [
        {"left": 0.05, "top": 0.15},   # 左上
        {"left": 0.72, "top": 0.15},   # 右上
        {"left": 0.72, "top": 0.55},   # 右下
        {"left": 0.05, "top": 0.55},   # 左下
    ]
    
    var active_players = GameState.current_game.get_active_players()
    for i in range(active_players.size()):
        var player = active_players[i]
        var pos = positions[i]
        
        var panel = preload("res://scenes/ui/player_panel.gd").new()
        panel.name = "PlayerPanel_%d" % player.id
        panel.player_id = player.id
        panel.anchor_left = pos.left
        panel.anchor_right = pos.left + 0.23
        panel.anchor_top = pos.top
        panel.anchor_bottom = pos.top + 0.25
        add_child(panel)
        
        player_panels[player.id] = panel

## 设置游戏回调
func _setup_game_callbacks() -> void:
    if not GameState.current_game:
        return
    
    var game = GameState.current_game
    
    game.on("phase_changed", _on_phase_changed)
    game.on("player_action", _on_player_action)
    game.on("community_cards", _on_community_cards)
    game.on("showdown", _on_showdown)
    game.on("hand_end", _on_hand_end)
    game.on("blind_upgraded", _on_blind_upgraded)
    game.on("player_eliminated", _on_player_eliminated)
    game.on("game_over", _on_game_over)
    game.on("variant_selected", _on_variant_selected)

## 刷新整个桌面
func _refresh_all() -> void:
    if not GameState.current_game:
        return
    
    _update_info_labels()
    _update_community_cards()
    _update_player_panels()
    _update_betting_ui()

## 更新信息标签
func _update_info_labels() -> void:
    var game = GameState.current_game
    if game and game.pot > 0: _last_pot = game.pot

    var blinds = game.get_current_blinds()
    blind_label.text = "盲注 %d/%d | 级别 %d/5" % [blinds.small, blinds.big, game.current_blind_level + 1]
    phase_label.text = " | %s" % game.get_phase_name()
    
    if game.rule_variants.current_variant != RuleVariants.Variant.STANDARD:
        variant_label.text = " | %s" % RuleVariants.get_variant_display(game.rule_variants.current_variant)
    else:
        variant_label.text = " | 标准版"
    
    pot_label.text = "底池: 💰 %d" % game.pot

## 更新公共牌显示
func _update_community_cards() -> void:
    if not GameState.current_game:
        return

    var game = GameState.current_game
    var cc = game.community_cards

    # Clear old
    for child in community_cards_container.get_children():
        child.queue_free()

    # Always show 5 cards (or 6 for double river)
    var total = 5
    if game.rule_variants and game.rule_variants.current_variant == RuleVariants.Variant.DOUBLE_RIVER:
        total = 6

    for i in range(total):
        var card_ui = card_scene.new()
        card_ui.custom_minimum_size = Vector2(60, 84)
        if i < cc.size():
            card_ui.card = cc[i].duplicate()
            card_ui.card.is_face_up = cc[i].is_face_up
        else:
            var ph = Card.new()
            ph.is_face_up = false
            card_ui.card = ph
        community_cards_container.add_child(card_ui)

## 更新玩家面板
func _update_player_panels() -> void:
    if not GameState.current_game:
        return
    
    for player_id in player_panels.keys():
        var panel = player_panels[player_id]
        var player = GameState.current_game.get_player(player_id)
        if player:
            panel.update_display(player, GameState.current_game)

## 更新下注UI
func _update_betting_ui() -> void:
    if betting_ui:
        betting_ui.update_for_current_state()

## === 回调函数 ===

func _on_phase_changed(new_phase: int, phase_name: String) -> void:
    _update_info_labels()

    # 新一局：清空公共牌，显示5张背面
    if new_phase == PokerGame.Phase.SELECT_VARIANT or new_phase == PokerGame.Phase.DEAL_HOLE:
        _update_community_cards()

    # 显示变体选择弹窗（如果大盲注是本玩家）
    if new_phase == PokerGame.Phase.SELECT_VARIANT:
        var bb_player = GameState.current_game.get_big_blind_player()
        if bb_player and bb_player.id == GameState.my_player_id:
            _show_variant_selector()

    # 单人模式提示
    if GameState.is_single_player:
        match new_phase:
            PokerGame.Phase.PRE_FLOP: ChatManager.add_system_message("翻牌前下注 — 请行动")
            PokerGame.Phase.FLOP_BETTING: ChatManager.add_system_message("翻牌圈 — 请行动")
            PokerGame.Phase.TURN_BETTING: ChatManager.add_system_message("转牌圈 — 请行动")
            PokerGame.Phase.RIVER_BETTING: ChatManager.add_system_message("河牌圈 — 请行动")

    _update_betting_ui()

func _on_player_action(player_id: int, action: String, amount: int) -> void:
    _update_info_labels()
    _update_player_panels()

func _on_community_cards(stage: String, cards: Array) -> void:
    _update_community_cards()
    ChatManager.add_system_message("发出%s" % _get_stage_name(stage))

func _on_showdown(winners: Array, player_hands: Dictionary) -> void:
    # 单人模式：翻所有AI底牌
    if GameState.is_single_player:
        for p in GameState.current_game.get_hand_players():
            for card in p.hole_cards:
                card.is_face_up = true

    _update_community_cards()
    _update_player_panels()
    _update_info_labels()

    var game = GameState.current_game
    var winner_names = []
    for wid in winners:
        var wp = game.get_player(wid)
        if wp:
            winner_names.append(wp.name)
    if winner_names.size() > 0:
        ChatManager.add_system_message("🏆 %s 赢得底池 %d！" % [", ".join(winner_names), _last_pot])
    
    if winner_names.size() > 0:
        ChatManager.add_system_message("🏆 赢家: " + ", ".join(winner_names))

func _on_hand_end() -> void:
    _update_player_panels()

    # 延迟后自动开始下一局（单人或主机）
    var timer = Timer.new()
    timer.wait_time = 3.0
    timer.one_shot = true
    timer.timeout.connect(func():
        if GameState.current_game:
            if GameState.is_single_player or NetworkManager.is_host():
                GameState.current_game.start_new_hand()
    )
    add_child(timer)
    timer.start()

func _on_blind_upgraded(level: int) -> void:
    ChatManager.add_system_message("📈 盲注升级至级别 %d" % (level + 1))
    _update_info_labels()

func _on_player_eliminated(player_id: int, reason: String) -> void:
    var player = GameState.current_game.get_player(player_id)
    if player:
        ChatManager.add_system_message("💀 %s 被淘汰！(%s)" % [player.name, reason])
    
    # 更新面板
    if player_id in player_panels:
        player_panels[player_id].mark_eliminated()

func _on_game_over(winner) -> void:
    var winner_name = winner.name if winner else "无"
    ChatManager.add_system_message("🎉 游戏结束！冠军: %s" % winner_name)
    
    # 显示结算画面
    _show_game_over(winner_name)

func _on_variant_selected(variant: int) -> void:
    _update_info_labels()
    ChatManager.add_system_message("本局规则: %s" % RuleVariants.get_variant_display(variant))

## === UI 弹窗 ===

func _show_variant_selector() -> void:
    if variant_selector and is_instance_valid(variant_selector):
        return
    
    variant_selector = preload("res://scenes/ui/variant_selector.gd").new()
    variant_selector.anchor_left = 0.3
    variant_selector.anchor_right = 0.7
    variant_selector.anchor_top = 0.3
    variant_selector.anchor_bottom = 0.6
    variant_selector.on_selected.connect(_on_variant_choice)
    add_child(variant_selector)

func _on_variant_choice(use_random: bool) -> void:
    if variant_selector:
        variant_selector.queue_free()
        variant_selector = null
    
    if NetworkManager.is_host():
        GameState.current_game.select_variant(use_random)
    else:
        NetworkManager.select_variant.rpc(use_random)

func _show_loan_ui() -> void:
    if loan_ui and is_instance_valid(loan_ui):
        loan_ui.queue_free()
        loan_ui = null
        return
    
    loan_ui = preload("res://scenes/ui/loan_ui.gd").new()
    loan_ui.anchor_left = 0.25
    loan_ui.anchor_right = 0.75
    loan_ui.anchor_top = 0.2
    loan_ui.anchor_bottom = 0.8
    add_child(loan_ui)

func _show_menu() -> void:
    # 简单的确认弹窗
    var dialog = AcceptDialog.new()
    dialog.title = "确认"
    dialog.dialog_text = "确定要退出到主菜单吗？"
    dialog.confirmed.connect(func():
        NetworkManager.close_connection()
        GameState.reset()
        main.show_main_menu()
    )
    add_child(dialog)
    dialog.popup_centered()

func _show_game_over(winner_name: String) -> void:
    var panel = Panel.new()
    panel.anchor_left = 0.25
    panel.anchor_right = 0.75
    panel.anchor_top = 0.3
    panel.anchor_bottom = 0.7
    
    var style = StyleBoxFlat.new()
    style.bg_color = Color("#16213e")
    style.corner_radius_top_left = 15
    style.corner_radius_top_right = 15
    style.corner_radius_bottom_left = 15
    style.corner_radius_bottom_right = 15
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    
    var title = Label.new()
    title.text = "🎉 游戏结束！"
    title.add_theme_font_size_override("font_size", 36)
    title.add_theme_color_override("font_color", COLOR_GOLD)
    title.anchor_left = 0.5
    title.anchor_right = 0.5
    title.anchor_top = 0.15
    title.offset_left = -120
    title.offset_right = 120
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(title)
    
    var winner = Label.new()
    winner.text = "冠军: %s" % winner_name
    winner.add_theme_font_size_override("font_size", 28)
    winner.add_theme_color_override("font_color", COLOR_TEXT)
    winner.anchor_left = 0.5
    winner.anchor_right = 0.5
    winner.anchor_top = 0.45
    winner.offset_left = -120
    winner.offset_right = 120
    winner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(winner)
    
    var btn = Button.new()
    btn.text = "返回主菜单"
    btn.add_theme_font_size_override("font_size", 20)
    btn.anchor_left = 0.5
    btn.anchor_right = 0.5
    btn.anchor_top = 0.7
    btn.offset_left = -80
    btn.offset_right = 80
    btn.offset_bottom = 40
    btn.pressed.connect(func():
        NetworkManager.close_connection()
        GameState.reset()
        main.show_main_menu()
    )
    panel.add_child(btn)

## === 工具函数 ===

func _add_solid_bg() -> void:
    table_bg = ColorRect.new()
    table_bg.color = COLOR_TABLE
    table_bg.anchor_right = 1
    table_bg.anchor_bottom = 1
    add_child(table_bg)

func _retry_ai() -> void:
    if not GameState.is_single_player or not ai_controller: return
    ChatManager.add_system_message("🔄 强制AI重新行动...")
    var game = GameState.current_game
    for ai_id in GameState.ai_player_ids:
        var p = game.get_player(ai_id)
        if p and p.status == PokerPlayer.Status.ACTIVE:
            p.has_made_decision = false
            p.current_decision = PokerPlayer.Decision.NONE
    ai_controller.rescan()
    _update_betting_ui()

func _get_stage_name(stage: String) -> String:
    match stage:
        "flop": return "翻牌"
        "turn": return "转牌"
        "river": return "河牌"
        _: return stage

## 处理倒计时显示
func _process(delta: float) -> void:
    # 单人模式每帧刷新UI
    if GameState.is_single_player:
        _update_betting_ui()

    if GameState.current_game and timer_label:
        var remaining = GameState.current_game.get_remaining_time()
        if remaining > 0:
            timer_label.text = " | ⏰ %.0fs" % remaining
        else:
            timer_label.text = ""
