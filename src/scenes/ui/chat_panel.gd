## ChatPanel.gd — 全屏黑色覆盖层聊天
extends Panel

const COLOR_SYSTEM = Color("#f1c40f")
const COLOR_TEXT = Color("#ffffff")
const COLOR_SENDER = Color("#66ccff")

var message_list: RichTextLabel = null
var input_field: LineEdit = null

func _ready():
    anchor_left = 0.0; anchor_right = 1.0; anchor_top = 0.0; anchor_bottom = 1.0
    var style = StyleBoxFlat.new()
    style.bg_color = Color("#111111")
    add_theme_stylebox_override("panel", style)
    _build_ui()
    ChatManager.on_message_added = _on_message_added
    _load_history()

func _build_ui() -> void:
    # Title bar
    var tb = Panel.new()
    tb.anchor_left = 0.0; tb.anchor_right = 1.0; tb.anchor_top = 0.0; tb.anchor_bottom = 0.07
    var ts = StyleBoxFlat.new(); ts.bg_color = Color("#1a1a1a")
    tb.add_theme_stylebox_override("panel", ts)
    add_child(tb)
    var title = Label.new()
    title.text = "📢 聊天消息"
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override("font_color", COLOR_SYSTEM)
    title.anchor_left = 0.05; title.anchor_right = 0.7; title.anchor_top = 0.15; title.anchor_bottom = 0.85
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    tb.add_child(title)
    var close_btn = Button.new(); close_btn.text = "✕ 关闭"
    close_btn.add_theme_font_size_override("font_size", 16)
    close_btn.add_theme_color_override("font_color", COLOR_TEXT)
    close_btn.anchor_left = 0.82; close_btn.anchor_right = 0.98; close_btn.anchor_top = 0.15; close_btn.anchor_bottom = 0.85
    close_btn.pressed.connect(func(): hide())
    tb.add_child(close_btn)
    add_child(tb)

    # Message area
    var scroll = ScrollContainer.new()
    scroll.anchor_left = 0.02; scroll.anchor_right = 0.98; scroll.anchor_top = 0.09; scroll.anchor_bottom = 0.85
    add_child(scroll)
    message_list = RichTextLabel.new()
    message_list.add_theme_font_size_override("normal_font_size", 14)
    message_list.add_theme_color_override("default_color", COLOR_TEXT)
    message_list.bbcode_enabled = true; message_list.scroll_following = true
    message_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    message_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.add_child(message_list)

    # Input area
    var ib = Panel.new()
    ib.anchor_left = 0.0; ib.anchor_right = 1.0; ib.anchor_top = 0.87; ib.anchor_bottom = 1.0
    var is2 = StyleBoxFlat.new(); is2.bg_color = Color("#1a1a1a")
    ib.add_theme_stylebox_override("panel", is2)
    add_child(ib)

    input_field = LineEdit.new()
    input_field.placeholder_text = "输入消息，按 Enter 发送..."
    input_field.add_theme_font_size_override("font_size", 16)
    input_field.add_theme_color_override("font_color", COLOR_TEXT)
    input_field.add_theme_color_override("font_placeholder_color", Color("#666666"))
    input_field.anchor_left = 0.03; input_field.anchor_right = 0.77; input_field.anchor_top = 0.15; input_field.anchor_bottom = 0.85
    input_field.text_submitted.connect(_on_send)
    var fs = StyleBoxFlat.new(); fs.bg_color = Color("#0a0a0a")
    fs.border_width_left = 2; fs.border_width_right = 2; fs.border_width_top = 2; fs.border_width_bottom = 2
    fs.border_color = Color("#444444")
    fs.corner_radius_top_left = 6; fs.corner_radius_top_right = 6
    fs.corner_radius_bottom_left = 6; fs.corner_radius_bottom_right = 6
    input_field.add_theme_stylebox_override("normal", fs)
    ib.add_child(input_field)

    var send_btn = Button.new(); send_btn.text = "发送"
    send_btn.add_theme_font_size_override("font_size", 16)
    send_btn.add_theme_color_override("font_color", COLOR_TEXT)
    send_btn.anchor_left = 0.81; send_btn.anchor_right = 0.97; send_btn.anchor_top = 0.15; send_btn.anchor_bottom = 0.85
    send_btn.pressed.connect(func(): _on_send(input_field.text))
    var bs = StyleBoxFlat.new(); bs.bg_color = Color("#333366"); bs.corner_radius_top_left = 6; bs.corner_radius_top_right = 6; bs.corner_radius_bottom_left = 6; bs.corner_radius_bottom_right = 6
    send_btn.add_theme_stylebox_override("normal", bs)
    ib.add_child(send_btn)

func _on_send(text: String = "") -> void:
    var msg = text if not text.is_empty() else input_field.text
    msg = msg.strip_edges()
    if msg.is_empty(): return
    ChatManager.send_message(msg)
    input_field.text = ""; input_field.grab_focus()

func _on_message_added(msg: Dictionary) -> void: _display_message(msg)

func _display_message(msg: Dictionary) -> void:
    var sender = msg.get("sender", ""); var text = msg.get("text", "")
    var is_system = msg.get("is_system", false); var time = msg.get("time", "")
    if is_system:
        message_list.append_text("[color=#f1c40f][%s] ⚡ %s[/color]\n" % [time, text])
    else:
        message_list.append_text("[color=#aaaaaa][%s][/color] [color=#66ccff][b]%s[/b][/color]: %s\n" % [time, sender, text])

func _load_history() -> void:
    for msg in ChatManager.get_recent(50): _display_message(msg)
