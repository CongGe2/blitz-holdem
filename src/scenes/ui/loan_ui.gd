## LoanUI.gd
## 借款界面 — 发起借款/查看债务/主动还款

extends Panel

const COLOR_BG = Color("#16213e")
const COLOR_TEXT = Color("#ffffff")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_DEBT = Color("#ff6666")
const COLOR_CREDIT = Color("#66cc66")
const COLOR_BUTTON = Color("#0f3460")

var tab_container: TabContainer = null

func _ready():
    anchor_right = 1
    anchor_bottom = 1
    
    var style = StyleBoxFlat.new()
    style.bg_color = COLOR_BG
    style.corner_radius_top_left = 15
    style.corner_radius_top_right = 15
    style.corner_radius_bottom_left = 15
    style.corner_radius_bottom_right = 15
    add_theme_stylebox_override("panel", style)
    
    _build_ui()

func _build_ui() -> void:
    # 标题
    var title = Label.new()
    title.text = "💰 借款中心"
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5
    title.anchor_right = 0.5
    title.anchor_top = 0.02
    title.offset_left = -80
    title.offset_right = 80
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)
    
    # Tab 容器
    tab_container = TabContainer.new()
    tab_container.anchor_left = 0.03
    tab_container.anchor_right = 0.97
    tab_container.anchor_top = 0.1
    tab_container.anchor_bottom = 0.88
    add_child(tab_container)
    
    # 借款 Tab
    var borrow_tab = _build_borrow_tab()
    tab_container.add_child(borrow_tab)
    tab_container.set_tab_title(0, "借款")
    
    # 还款 Tab
    var repay_tab = _build_repay_tab()
    tab_container.add_child(repay_tab)
    tab_container.set_tab_title(1, "还款")
    
    # 债务 Tab
    var debt_tab = _build_debt_tab()
    tab_container.add_child(debt_tab)
    tab_container.set_tab_title(2, "我的债务")
    
    # 关闭按钮
    var close_btn = Button.new()
    close_btn.text = "关闭"
    close_btn.add_theme_font_size_override("font_size", 14)
    close_btn.anchor_left = 0.5
    close_btn.anchor_right = 0.5
    close_btn.anchor_top = 0.9
    close_btn.offset_left = -50
    close_btn.offset_right = 50
    close_btn.offset_bottom = 35
    close_btn.pressed.connect(func(): queue_free())
    add_child(close_btn)

## 借款标签页
func _build_borrow_tab() -> Control:
    var tab = Control.new()
    
    var game = GameState.current_game
    if not game:
        return tab
    
    var my_player = GameState.get_my_player()
    if not my_player:
        return tab
    
    # 可借款对象列表
    var list_title = Label.new()
    list_title.text = "选择出借人："
    list_title.add_theme_font_size_override("font_size", 14)
    list_title.add_theme_color_override("font_color", COLOR_TEXT)
    list_title.anchor_left = 0.05
    list_title.anchor_right = 0.5
    list_title.anchor_top = 0.05
    add_child_with_parent(tab, list_title)
    
    var scroll = ScrollContainer.new()
    scroll.anchor_left = 0.05
    scroll.anchor_right = 0.95
    scroll.anchor_top = 0.12
    scroll.anchor_bottom = 0.65
    add_child_with_parent(tab, scroll)
    
    var vbox = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 8)
    scroll.add_child(vbox)
    
    var other_players = game.get_active_players()
    for player in other_players:
        if player.id == my_player.id:
            continue
        if player.is_eliminated():
            continue
        
        var row = HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        
        var info = Label.new()
        info.text = "%s (💰 %d)" % [player.name, player.chips]
        info.add_theme_font_size_override("font_size", 13)
        info.add_theme_color_override("font_color", COLOR_TEXT)
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(info)
        
        # 金额输入
        var amount_spin = SpinBox.new()
        amount_spin.min_value = 50
        amount_spin.max_value = mini(500, player.chips)
        amount_spin.step = 50
        amount_spin.value = 100
        amount_spin.custom_minimum_size = Vector2(80, 0)
        row.add_child(amount_spin)
        
        # 借款按钮
        var borrow_btn = Button.new()
        borrow_btn.text = "借"
        borrow_btn.add_theme_font_size_override("font_size", 12)
        borrow_btn.pressed.connect(func(): _request_loan(player.id, int(amount_spin.value)))
        row.add_child(borrow_btn)
        
        vbox.add_child(row)
    
    # 规则说明
    var rule_text = RichTextLabel.new()
    rule_text.anchor_left = 0.05
    rule_text.anchor_right = 0.95
    rule_text.anchor_top = 0.68
    rule_text.anchor_bottom = 0.98
    rule_text.add_theme_font_size_override("normal_font_size", 11)
    rule_text.add_theme_color_override("default_color", Color("#aaaaaa"))
    rule_text.bbcode_enabled = true
    rule_text.text = """[color=#f1c40f]借款规则：[/color]
• 借款金额：50-500（50的倍数）
• 利息：10%（借100需还110）
• 5回合后自动从筹码中扣除
• 到期筹码不足则立即破产淘汰！
• 可向多个玩家同时借款"""
    add_child_with_parent(tab, rule_text)
    
    return tab

func add_child_with_parent(parent: Node, child: Node) -> void:
    parent.add_child(child)

## 还款标签页
func _build_repay_tab() -> Control:
    var tab = Control.new()
    
    var scroll = ScrollContainer.new()
    scroll.anchor_left = 0.05
    scroll.anchor_right = 0.95
    scroll.anchor_top = 0.05
    scroll.anchor_bottom = 0.95
    tab.add_child(scroll)
    
    var vbox = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 10)
    scroll.add_child(vbox)
    
    var game = GameState.current_game
    if not game:
        return tab
    
    var my_id = GameState.my_player_id
    var my_loans = game.loan_system.get_borrower_loans(my_id)
    
    if my_loans.is_empty():
        var empty = Label.new()
        empty.text = "你目前没有待还借款"
        empty.add_theme_font_size_override("font_size", 14)
        empty.add_theme_color_override("font_color", Color("#888888"))
        vbox.add_child(empty)
    else:
        for loan in my_loans:
            var lender = game.get_player(loan.lender_id)
            var lender_name = lender.name if lender else "未知"
            
            var row = HBoxContainer.new()
            row.add_theme_constant_override("separation", 10)
            
            var info = RichTextLabel.new()
            info.custom_minimum_size = Vector2(200, 50)
            info.add_theme_font_size_override("normal_font_size", 12)
            info.bbcode_enabled = true
            info.text = "借款 #%d | 借%d 还%d\n出借人: %s | %d回合后到期" % [
                loan.id, loan.principal, loan.total_due, lender_name, loan.due_in_rounds
            ]
            info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            row.add_child(info)
            
            var repay_btn = Button.new()
            repay_btn.text = "还款"
            repay_btn.add_theme_font_size_override("font_size", 12)
            repay_btn.pressed.connect(func(): _repay_loan(loan.id))
            row.add_child(repay_btn)
            
            vbox.add_child(row)
    
    return tab

## 债务标签页
func _build_debt_tab() -> Control:
    var tab = Control.new()
    
    var game = GameState.current_game
    if not game:
        return tab
    
    var my_id = GameState.my_player_id
    
    # 总债务
    var total_debt = game.loan_system.get_total_debt(my_id)
    var total_credit = game.loan_system.get_total_credit(my_id)
    var net = game.loan_system.get_net_position(my_id)
    
    var summary = RichTextLabel.new()
    summary.anchor_left = 0.05
    summary.anchor_right = 0.95
    summary.anchor_top = 0.05
    summary.anchor_bottom = 0.3
    summary.add_theme_font_size_override("normal_font_size", 14)
    summary.bbcode_enabled = true
    summary.text = "总债务: [color=#ff6666]%d[/color]  |  总债权: [color=#66cc66]%d[/color]  |  净额: %s" % [
        total_debt, total_credit,
        "[color=#66cc66]+%d[/color]" % net if net >= 0 else "[color=#ff6666]%d[/color]" % net
    ]
    tab.add_child(summary)
    
    # 借出记录
    var credit_label = Label.new()
    credit_label.text = "你借出的款项："
    credit_label.add_theme_font_size_override("font_size", 13)
    credit_label.add_theme_color_override("font_color", COLOR_TEXT)
    credit_label.anchor_left = 0.05
    credit_label.anchor_right = 0.5
    credit_label.anchor_top = 0.32
    tab.add_child(credit_label)
    
    var credit_scroll = ScrollContainer.new()
    credit_scroll.anchor_left = 0.05
    credit_scroll.anchor_right = 0.95
    credit_scroll.anchor_top = 0.38
    credit_scroll.anchor_bottom = 0.65
    tab.add_child(credit_scroll)
    
    var credit_vbox = VBoxContainer.new()
    credit_vbox.add_theme_constant_override("separation", 5)
    credit_scroll.add_child(credit_vbox)
    
    var credit_loans = game.loan_system.get_lender_loans(my_id)
    if credit_loans.is_empty():
        var empty = Label.new()
        empty.text = "无"
        empty.add_theme_font_size_override("font_size", 12)
        empty.add_theme_color_override("font_color", Color("#888888"))
        credit_vbox.add_child(empty)
    else:
        for loan in credit_loans:
            var borrower = game.get_player(loan.borrower_id)
            var label = Label.new()
            label.text = "#%d: %s 借 %d (+%d利息 = 应收%d) %d回合后到期" % [
                loan.id, borrower.name if borrower else "?",
                loan.principal, loan.interest, loan.total_due, loan.due_in_rounds
            ]
            label.add_theme_font_size_override("font_size", 11)
            label.add_theme_color_override("font_color", COLOR_CREDIT)
            credit_vbox.add_child(label)
    
    # 借入记录
    var debt_label2 = Label.new()
    debt_label2.text = "你借入的款项："
    debt_label2.add_theme_font_size_override("font_size", 13)
    debt_label2.add_theme_color_override("font_color", COLOR_TEXT)
    debt_label2.anchor_left = 0.05
    debt_label2.anchor_right = 0.5
    debt_label2.anchor_top = 0.67
    tab.add_child(debt_label2)
    
    var debt_scroll = ScrollContainer.new()
    debt_scroll.anchor_left = 0.05
    debt_scroll.anchor_right = 0.95
    debt_scroll.anchor_top = 0.73
    debt_scroll.anchor_bottom = 0.95
    tab.add_child(debt_scroll)
    
    var debt_vbox = VBoxContainer.new()
    debt_vbox.add_theme_constant_override("separation", 5)
    debt_scroll.add_child(debt_vbox)
    
    var debt_loans = game.loan_system.get_borrower_loans(my_id)
    if debt_loans.is_empty():
        var empty = Label.new()
        empty.text = "无"
        empty.add_theme_font_size_override("font_size", 12)
        empty.add_theme_color_override("font_color", Color("#888888"))
        debt_vbox.add_child(empty)
    else:
        for loan in debt_loans:
            var lender = game.get_player(loan.lender_id)
            var label = Label.new()
            label.text = "#%d: 向 %s 借 %d (+%d利息 = 应还%d) %d回合后到期" % [
                loan.id, lender.name if lender else "?",
                loan.principal, loan.interest, loan.total_due, loan.due_in_rounds
            ]
            label.add_theme_font_size_override("font_size", 11)
            label.add_theme_color_override("font_color", COLOR_DEBT)
            debt_vbox.add_child(label)
    
    return tab

## 请求借款
func _request_loan(lender_id: int, amount: int) -> void:
    var game = GameState.current_game
    if not game:
        return
    
    var result = game.loan_system.create_loan(lender_id, GameState.my_player_id, amount)
    
    if result.success:
        # 执行借款转账
        var my_player = GameState.get_my_player()
        var lender = game.get_player(lender_id)
        if my_player and lender:
            lender.remove_chips(amount)
            my_player.add_chips(amount)
        
        ChatManager.add_system_message(result.message)
        queue_free()  # 关闭界面
    else:
        ChatManager.add_system_message("[借款失败] " + result.message)

## 还款
func _repay_loan(loan_id: int) -> void:
    var game = GameState.current_game
    if not game:
        return
    
    var my_player = GameState.get_my_player()
    var result = game.loan_system.repay_loan(loan_id, my_player.chips)
    
    if result.success:
        # 执行还款转账
        var loan = null
        for h in game.loan_system.history:
            if h.id == loan_id:
                loan = h
                break
        
        if loan:
            my_player.remove_chips(loan.total_due)
            var lender = game.get_player(loan.lender_id)
            if lender:
                lender.add_chips(loan.total_due)
        
        ChatManager.add_system_message(result.message)
        queue_free()
    else:
        ChatManager.add_system_message("[还款失败] " + result.message)
