## BettingUI.gd
## 下注操作界面 — 弃牌/跟注/加注/全押按钮

extends Control

var game_table: Control = null

const COLOR_BG = Color("#0d1b2a")
const COLOR_FOLD = Color("#e74c3c")
const COLOR_CALL = Color("#3498db")
const COLOR_RAISE = Color("#f39c12")
const COLOR_ALLIN = Color("#e74c3c")
const COLOR_TEXT = Color("#ffffff")

var fold_btn: Button = null
var call_btn: Button = null
var raise_btn: Button = null
var allin_btn: Button = null
var raise_input: SpinBox = null
var info_label: Label = null

func _ready():
    anchor_right = 1
    anchor_bottom = 1
    
    var style = StyleBoxFlat.new()
    style.bg_color = COLOR_BG
    style.corner_radius_top_left = 10
    style.corner_radius_top_right = 10
    style.corner_radius_bottom_left = 10
    style.corner_radius_bottom_right = 10
    add_theme_stylebox_override("panel", style)
    
    _build_ui()
    visible = false

func _build_ui() -> void:
    # 信息标签
    info_label = Label.new()
    info_label.add_theme_font_size_override("font_size", 14)
    info_label.add_theme_color_override("font_color", Color("#aaaaaa"))
    info_label.anchor_left = 0.05
    info_label.anchor_right = 0.95
    info_label.anchor_top = 0.05
    info_label.anchor_bottom = 0.3
    info_label.text = "等待中..."
    add_child(info_label)
    
    # 按钮容器
    var btn_container = HBoxContainer.new()
    btn_container.anchor_left = 0.05
    btn_container.anchor_right = 0.95
    btn_container.anchor_top = 0.35
    btn_container.anchor_bottom = 0.65
    btn_container.add_theme_constant_override("separation", 10)
    btn_container.alignment = BoxContainer.ALIGNMENT_CENTER
    add_child(btn_container)
    
    # 弃牌按钮
    fold_btn = _create_action_button("弃牌 (F)", COLOR_FOLD)
    fold_btn.pressed.connect(_on_fold)
    btn_container.add_child(fold_btn)
    
    # 跟注/过牌按钮
    call_btn = _create_action_button("跟注 (C)", COLOR_CALL)
    call_btn.pressed.connect(_on_call)
    btn_container.add_child(call_btn)
    
    # 加注按钮
    raise_btn = _create_action_button("加注 (R)", COLOR_RAISE)
    raise_btn.pressed.connect(_on_raise)
    btn_container.add_child(raise_btn)
    
    # 全押按钮
    allin_btn = _create_action_button("全押 (A)", COLOR_ALLIN)
    allin_btn.pressed.connect(_on_allin)
    btn_container.add_child(allin_btn)
    
    # 加注金额输入
    var raise_container = HBoxContainer.new()
    raise_container.anchor_left = 0.3
    raise_container.anchor_right = 0.7
    raise_container.anchor_top = 0.7
    raise_container.anchor_bottom = 0.95
    raise_container.alignment = BoxContainer.ALIGNMENT_CENTER
    add_child(raise_container)
    
    var raise_label = Label.new()
    raise_label.text = "加注金额:"
    raise_label.add_theme_color_override("font_color", COLOR_TEXT)
    raise_container.add_child(raise_label)
    
    raise_input = SpinBox.new()
    raise_input.min_value = 0
    raise_input.max_value = 999999
    raise_input.step = 10
    raise_input.value = 100
    raise_input.custom_minimum_size = Vector2(100, 0)
    raise_container.add_child(raise_input)

func _create_action_button(text: String, color: Color) -> Button:
    var btn = Button.new()
    btn.text = text
    btn.add_theme_font_size_override("font_size", 18)
    btn.add_theme_color_override("font_color", COLOR_TEXT)
    btn.custom_minimum_size = Vector2(100, 40)
    
    var style = StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 8
    style.corner_radius_top_right = 8
    style.corner_radius_bottom_left = 8
    style.corner_radius_bottom_right = 8
    btn.add_theme_stylebox_override("normal", style)
    
    var hover = style.duplicate()
    hover.bg_color = color.lightened(0.2)
    btn.add_theme_stylebox_override("hover", hover)
    
    return btn

## 更新按钮状态
func update_for_current_state() -> void:
    if not GameState.current_game:
        visible = false
        return
    
    var game = GameState.current_game
    var my_player = GameState.get_my_player()
    
    if not my_player:
        visible = false
        return
    
    # 检查是否可以操作
    var can_act = game._can_player_decide(my_player.id)
    visible = can_act
    
    if not can_act:
        return
    
    var to_call = game.current_bet - my_player.current_bet
    
    # 更新信息
    if to_call > 0:
        info_label.text = "需跟注: %d | 底池: %d | 你的筹码: %d" % [to_call, game.pot, my_player.chips]
        call_btn.text = "跟注 %d" % to_call
    else:
        info_label.text = "无需跟注 | 底池: %d | 你的筹码: %d" % [game.pot, my_player.chips]
        call_btn.text = "过牌"
    
    # 更新加注输入范围
    var min_raise = game.current_bet + game.last_raise_amount
    raise_input.min_value = min_raise
    raise_input.max_value = my_player.chips + my_player.current_bet
    if raise_input.value < min_raise:
        raise_input.value = min_raise
    
    # 更新按钮可用状态
    fold_btn.disabled = (to_call <= 0)  # 无需跟注时不能弃牌
    call_btn.disabled = false
    raise_btn.disabled = (my_player.chips <= to_call)
    allin_btn.disabled = (my_player.chips <= 0)

## 快捷键盘输入
func _input(event: InputEvent) -> void:
    if not visible:
        return
    
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_F:
                if not fold_btn.disabled:
                    _on_fold()
            KEY_C:
                if not call_btn.disabled:
                    _on_call()
            KEY_R:
                if not raise_btn.disabled:
                    _on_raise()
            KEY_A:
                if not allin_btn.disabled:
                    _on_allin()

func _on_fold() -> void:
    _send_action("fold")

func _on_call() -> void:
    var game = GameState.current_game
    var my_player = GameState.get_my_player()
    var to_call = game.current_bet - my_player.current_bet
    
    if to_call <= 0:
        _send_action("check")
    else:
        _send_action("call")

func _on_raise() -> void:
    var amount = int(raise_input.value)
    _send_action("raise", amount)

func _on_allin() -> void:
    _send_action("allin")

func _send_action(action: String, amount: int = 0) -> void:
    if GameState.is_single_player:
        GameState.current_game.make_decision(GameState.my_player_id, action, amount)
    elif NetworkManager.is_host():
        GameState.current_game.make_decision(GameState.my_player_id, action, amount)
    else:
        NetworkManager.send_player_action.rpc(action, amount)

    visible = false
    
    visible = false
