## PlayerPanel.gd
## 玩家面板 — 显示单个玩家的信息、手牌、状态

extends Panel

var player_id: int = -1

const COLOR_BG = Color("#16213e")
const COLOR_BG_ACTIVE = Color("#1e3a5f")
const COLOR_BG_ELIMINATED = Color("#3a1e1e")
const COLOR_TEXT = Color("#ffffff")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_GOLD = Color("#f1c40f")

var name_label: Label = null
var chips_label: Label = null
var bet_label: Label = null
var status_label: Label = null
var role_label: Label = null
var cards_container: HBoxContainer = null
var debt_label: Label = null

var card_scene = preload("res://scenes/ui/poker_card.gd")

func _ready():
    var style = StyleBoxFlat.new()
    style.bg_color = COLOR_BG
    style.corner_radius_top_left = 10
    style.corner_radius_top_right = 10
    style.corner_radius_bottom_left = 10
    style.corner_radius_bottom_right = 10
    style.border_width_left = 2
    style.border_width_top = 2
    style.border_width_right = 2
    style.border_width_bottom = 2
    style.border_color = Color("#0f3460")
    add_theme_stylebox_override("panel", style)
    
    _build_ui()

func _build_ui() -> void:
    # 名字
    name_label = Label.new()
    name_label.add_theme_font_size_override("font_size", 16)
    name_label.add_theme_color_override("font_color", COLOR_TEXT)
    name_label.anchor_left = 0.05
    name_label.anchor_right = 0.7
    name_label.anchor_top = 0.05
    name_label.anchor_bottom = 0.25
    name_label.text = "等待中..."
    add_child(name_label)
    
    # 角色标记（庄家/大小盲注）
    role_label = Label.new()
    role_label.add_theme_font_size_override("font_size", 12)
    role_label.anchor_left = 0.7
    role_label.anchor_right = 0.95
    role_label.anchor_top = 0.05
    role_label.anchor_bottom = 0.25
    role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(role_label)
    
    # 筹码
    chips_label = Label.new()
    chips_label.add_theme_font_size_override("font_size", 14)
    chips_label.add_theme_color_override("font_color", COLOR_GOLD)
    chips_label.anchor_left = 0.05
    chips_label.anchor_right = 0.6
    chips_label.anchor_top = 0.28
    chips_label.anchor_bottom = 0.45
    chips_label.text = "💰 0"
    add_child(chips_label)
    
    # 当前下注
    bet_label = Label.new()
    bet_label.add_theme_font_size_override("font_size", 12)
    bet_label.add_theme_color_override("font_color", Color("#66ccff"))
    bet_label.anchor_left = 0.6
    bet_label.anchor_right = 0.95
    bet_label.anchor_top = 0.28
    bet_label.anchor_bottom = 0.45
    bet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(bet_label)
    
    # 手牌区域
    cards_container = HBoxContainer.new()
    cards_container.anchor_left = 0.05
    cards_container.anchor_right = 0.95
    cards_container.anchor_top = 0.5
    cards_container.anchor_bottom = 0.85
    cards_container.add_theme_constant_override("separation", 5)
    cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
    add_child(cards_container)
    
    # 状态
    status_label = Label.new()
    status_label.add_theme_font_size_override("font_size", 11)
    status_label.anchor_left = 0.05
    status_label.anchor_right = 0.5
    status_label.anchor_top = 0.88
    status_label.anchor_bottom = 0.98
    add_child(status_label)
    
    # 债务提示
    debt_label = Label.new()
    debt_label.add_theme_font_size_override("font_size", 10)
    debt_label.add_theme_color_override("font_color", Color("#ff6666"))
    debt_label.anchor_left = 0.5
    debt_label.anchor_right = 0.95
    debt_label.anchor_top = 0.88
    debt_label.anchor_bottom = 0.98
    debt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(debt_label)

## 更新显示
func update_display(player: PokerPlayer, game: PokerGame) -> void:
    if not player:
        return
    
    # 名字（标记自己）
    var name_text = player.name
    if player.id == GameState.my_player_id:
        name_text += " (你)"
        name_label.add_theme_color_override("font_color", COLOR_ACCENT)
    name_label.text = name_text
    
    # 筹码
    chips_label.text = "💰 %d" % player.chips
    
    # 下注
    if player.current_bet > 0:
        bet_label.text = "下注: %d" % player.current_bet
    else:
        bet_label.text = ""
    
    # 角色
    var roles = []
    if player.is_dealer:
        roles.append("🃏")
    if player.is_small_blind:
        roles.append("SB")
    if player.is_big_blind:
        roles.append("BB")
    role_label.text = " | ".join(roles)
    role_label.add_theme_color_override("font_color", COLOR_GOLD if roles.size() > 0 else Color("#888888"))
    
    # 手牌
    _update_cards(player, game)
    
    # 状态
    match player.status:
        PokerPlayer.Status.ACTIVE:
            if player.has_made_decision:
                status_label.text = "✓ 已决策"
                status_label.add_theme_color_override("font_color", Color("#66cc66"))
            else:
                status_label.text = "🔄 思考中..."
                status_label.add_theme_color_override("font_color", Color("#ffaa00"))
        PokerPlayer.Status.FOLDED:
            status_label.text = "🚫 已弃牌"
            status_label.add_theme_color_override("font_color", Color("#888888"))
        PokerPlayer.Status.ALL_IN:
            status_label.text = "🔥 全押！"
            status_label.add_theme_color_override("font_color", Color("#ff6666"))
        PokerPlayer.Status.ELIMINATED:
            status_label.text = "💀 已淘汰"
            status_label.add_theme_color_override("font_color", Color("#ff0000"))
    
    # 边框高亮（当前活跃玩家）
    var style = get_theme_stylebox("panel").duplicate()
    if player.status == PokerPlayer.Status.ACTIVE and not player.has_made_decision:
        style.border_color = COLOR_ACCENT
    elif player.status == PokerPlayer.Status.ELIMINATED:
        style.bg_color = COLOR_BG_ELIMINATED
    else:
        style.border_color = Color("#0f3460")
        style.bg_color = COLOR_BG
    add_theme_stylebox_override("panel", style)
    
    # 债务
    if game and game.loan_system:
        var debt = game.loan_system.get_total_debt(player.id)
        if debt > 0:
            debt_label.text = "债务: %d" % debt
        else:
            debt_label.text = ""

## 更新手牌显示
func _update_cards(player: PokerPlayer, game: PokerGame) -> void:
    # 清除旧牌
    for child in cards_container.get_children():
        child.queue_free()
    
    if player.hole_cards.is_empty():
        return
    
    for card in player.hole_cards:
        var card_ui = card_scene.new()
        card_ui.card = card
        
        # 决定牌是否可见
        var visible = card.is_face_up
        
        # 自己的牌总是可见
        if player.id == GameState.my_player_id:
            visible = true
        
        # 强制亮牌变体：所有底牌可见
        if game and game.rule_variants.force_showdown() and game.phase == PokerGame.Phase.SHOWDOWN:
            visible = true
        
        # 已弃牌或淘汰的玩家的牌不显示
        if player.status == PokerPlayer.Status.FOLDED or player.status == PokerPlayer.Status.ELIMINATED:
            visible = false
        
        card_ui.card.is_face_up = visible
        card_ui.custom_minimum_size = Vector2(40, 56)
        cards_container.add_child(card_ui)

## 标记淘汰
func mark_eliminated() -> void:
    modulate = Color("#555555")
    var style = get_theme_stylebox("panel").duplicate()
    style.bg_color = COLOR_BG_ELIMINATED
    add_theme_stylebox_override("panel", style)
