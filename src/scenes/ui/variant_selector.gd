## VariantSelector.gd
## 变体选择弹窗 — 大盲注玩家选择标准版或随机变体

extends Panel

signal on_selected(use_random: bool)

const COLOR_BG = Color("#16213e")
const COLOR_TEXT = Color("#ffffff")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_BUTTON = Color("#0f3460")
const COLOR_BUTTON_HOVER = Color("#1a4a7a")

var timer_label: Label = null
var timer: float = 5.0

func _ready():
    anchor_right = 1
    anchor_bottom = 1
    
    var style = StyleBoxFlat.new()
    style.bg_color = COLOR_BG
    style.corner_radius_top_left = 15
    style.corner_radius_top_right = 15
    style.corner_radius_bottom_left = 15
    style.corner_radius_bottom_right = 15
    style.border_width_left = 3
    style.border_width_top = 3
    style.border_width_right = 3
    style.border_width_bottom = 3
    style.border_color = COLOR_ACCENT
    add_theme_stylebox_override("panel", style)
    
    _build_ui()
    
    # 启动倒计时
    var update_timer = Timer.new()
    update_timer.wait_time = 0.1
    update_timer.autostart = true
    update_timer.timeout.connect(_on_timer_tick)
    add_child(update_timer)

func _build_ui() -> void:
    # 标题
    var title = Label.new()
    title.text = "🎰 你是大盲注！选择本局规则："
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5
    title.anchor_right = 0.5
    title.anchor_top = 0.1
    title.offset_left = -200
    title.offset_right = 200
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)
    
    # 倒计时
    timer_label = Label.new()
    timer_label.add_theme_font_size_override("font_size", 28)
    timer_label.add_theme_color_override("font_color", Color("#ff6666"))
    timer_label.anchor_left = 0.5
    timer_label.anchor_right = 0.5
    timer_label.anchor_top = 0.25
    timer_label.offset_left = -50
    timer_label.offset_right = 50
    timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(timer_label)
    
    # 标准版按钮
    var standard_btn = _create_option_button(
        "🃏 标准版",
        "标准德州扑克规则\n2张底牌 + 5张公共牌",
        0.4
    )
    standard_btn.pressed.connect(func(): on_selected.emit(false))
    add_child(standard_btn)
    
    # 随机变体按钮
    var random_btn = _create_option_button(
        "🎲 随机变体",
        "从以下模式随机一个：\n六张底牌 / 一明一暗 / 换牌权\n最后多翻一张 / 王牌入侵 / 强制亮牌",
        0.65
    )
    random_btn.pressed.connect(func(): on_selected.emit(true))
    add_child(random_btn)
    
    # 提示
    var hint = Label.new()
    hint.text = "5秒内未选择将自动使用标准版"
    hint.add_theme_font_size_override("font_size", 12)
    hint.add_theme_color_override("font_color", Color("#888888"))
    hint.anchor_left = 0.5
    hint.anchor_right = 0.5
    hint.anchor_top = 0.9
    hint.offset_left = -120
    hint.offset_right = 120
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(hint)

func _create_option_button(title: String, desc: String, top: float) -> Button:
    var btn = Button.new()
    btn.anchor_left = 0.1
    btn.anchor_right = 0.9
    btn.anchor_top = top
    btn.anchor_bottom = top + 0.2
    
    # 使用 VBoxContainer 布局按钮内容
    var vbox = VBoxContainer.new()
    vbox.anchor_right = 1
    vbox.anchor_bottom = 1
    vbox.alignment = BoxContainer.ALIGNMENT_CENTER
    btn.add_child(vbox)
    
    var title_label = Label.new()
    title_label.text = title
    title_label.add_theme_font_size_override("font_size", 20)
    title_label.add_theme_color_override("font_color", COLOR_TEXT)
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vbox.add_child(title_label)
    
    var desc_label = Label.new()
    desc_label.text = desc
    desc_label.add_theme_font_size_override("font_size", 11)
    desc_label.add_theme_color_override("font_color", Color("#aaaaaa"))
    desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vbox.add_child(desc_label)
    
    var style = StyleBoxFlat.new()
    style.bg_color = COLOR_BUTTON
    style.corner_radius_top_left = 10
    style.corner_radius_top_right = 10
    style.corner_radius_bottom_left = 10
    style.corner_radius_bottom_right = 10
    btn.add_theme_stylebox_override("normal", style)
    
    var hover = style.duplicate()
    hover.bg_color = COLOR_BUTTON_HOVER
    btn.add_theme_stylebox_override("hover", hover)
    
    return btn

func _on_timer_tick() -> void:
    timer -= 0.1
    timer_label.text = "%.1f" % maxf(0, timer)
    
    if timer <= 0:
        on_selected.emit(false)  # 超时选标准版
