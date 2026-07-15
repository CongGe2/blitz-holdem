## PokerCard.gd
## 扑克牌 UI 组件 — 绘制单张扑克牌

extends Control

var card: Card = null

const CARD_WIDTH = 60
const CARD_HEIGHT = 84
const CORNER_RADIUS = 6

func _ready():
    custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
    tooltip_text = str(card) if card else ""

func _draw():
    if not card:
        _draw_back()
        return
    
    if not card.is_face_up:
        _draw_back()
    else:
        _draw_face()

## 绘制牌背
func _draw_back() -> void:
    var rect = Rect2(Vector2.ZERO, size)
    
    # 背景
    draw_rect(rect, Color("#2c3e50"), true)
    
    # 边框
    draw_rect(rect, Color("#1a252f"), false, 2)
    
    # 装饰图案
    var inner = rect.grow(-8)
    draw_rect(inner, Color("#34495e"), false, 1)
    
    # 中心菱形
    var center = size / 2
    var points = PackedVector2Array([
        center + Vector2(0, -12),
        center + Vector2(10, 0),
        center + Vector2(0, 12),
        center + Vector2(-10, 0)
    ])
    draw_colored_polygon(points, Color("#3498db"))

## 绘制牌面
func _draw_face() -> void:
    var rect = Rect2(Vector2.ZERO, size)
    
    # 白色背景（圆角）
    draw_rect(rect, Color.WHITE, true)
    draw_rect(rect, Color("#cccccc"), false, 1)
    
    if card.is_joker():
        _draw_joker()
        return
    
    var color = card.get_color()
    var display = card.get_display_text()
    
    # 左上角
    draw_string(
        get_theme_font("font"),
        Vector2(6, 16),
        card.get_rank_symbol(),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        14,
        color
    )
    
    # 左上角花色
    draw_string(
        get_theme_font("font"),
        Vector2(4, 30),
        card.get_suit_symbol(),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        12,
        color
    )
    
    # 中央大花色
    draw_string(
        get_theme_font("font"),
        size / 2 - Vector2(10, 5),
        card.get_suit_symbol(),
        HORIZONTAL_ALIGNMENT_CENTER,
        -1,
        28,
        color
    )
    
    # 右下角（倒置）
    draw_string(
        get_theme_font("font"),
        Vector2(size.x - 6, size.y - 4),
        card.get_rank_symbol(),
        HORIZONTAL_ALIGNMENT_RIGHT,
        -1,
        14,
        color
    )

## 绘制王牌
func _draw_joker() -> void:
    var center = size / 2
    
    # 背景
    draw_rect(Rect2(Vector2.ZERO, size), Color("#f0e68c"), true)
    
    # 中央星
    draw_string(
        get_theme_font("font"),
        center - Vector2(12, 5),
        "★",
        HORIZONTAL_ALIGNMENT_CENTER,
        -1,
        24,
        Color.GOLD
    )
    
    # JOKER 文字
    draw_string(
        get_theme_font("font"),
        Vector2(center.x, size.y - 10),
        "JOKER",
        HORIZONTAL_ALIGNMENT_CENTER,
        -1,
        10,
        Color("#b8860b")
    )

## 更新卡牌
func set_card(new_card: Card) -> void:
    card = new_card
    tooltip_text = str(card) if card else ""
    queue_redraw()

## 翻开动画
func flip() -> void:
    if card:
        card.is_face_up = not card.is_face_up
        queue_redraw()
