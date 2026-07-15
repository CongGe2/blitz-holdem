## PokerGame.gd
## 核心扑克游戏逻辑 — 管理完整的一局/多局游戏流程

class_name PokerGame
extends RefCounted

## 游戏阶段
enum Phase {
    WAITING,           # 等待玩家加入
    SELECT_VARIANT,    # 大盲注选择变体
    DEAL_HOLE,         # 发底牌
    SWAP_CARDS,        # 换牌权变体专用
    PRE_FLOP,          # 翻牌前下注
    FLOP,              # 发翻牌
    FLOP_BETTING,      # 翻牌圈下注
    TURN,              # 发转牌
    TURN_BETTING,      # 转牌圈下注
    RIVER,             # 发河牌
    RIVER_BETTING,     # 河牌圈下注
    SHOWDOWN,          # 比牌
    HAND_END,          # 一局结束
    GAME_OVER          # 整场结束
}

## 盲注结构
const BLIND_LEVELS = [
    {"small": 10, "big": 20},
    {"small": 20, "big": 40},
    {"small": 50, "big": 100},
    {"small": 100, "big": 200},
    {"small": 200, "big": 400}
]

## 常量
const STARTING_CHIPS = 2000
const BLIND_UPGRADE_INTERVAL = 120  # 2分钟 = 120秒
const DECISION_TIMEOUT = 20         # 每轮决策20秒
const VARIANT_SELECT_TIMEOUT = 5    # 变体选择5秒
const MIN_PLAYERS = 3
const MAX_PLAYERS = 4

## 信号（通过回调函数实现，非Godot信号）
var on_phase_changed: Callable
var on_player_action: Callable
var on_community_cards_dealt: Callable
var on_showdown: Callable
var on_hand_end: Callable
var on_blind_upgraded: Callable
var on_player_eliminated: Callable
var on_game_over: Callable
var on_variant_selected: Callable

## Multi-listener callback system
var _cb: Dictionary = {}
func on(ev: String, fn: Callable) -> void:
    if not _cb.has(ev): _cb[ev] = []
    _cb[ev].append(fn)
func _fire(ev: String, args: Array = []) -> void:
    if _cb.has(ev):
        for f in _cb[ev]: f.callv(args)

## 游戏状态
var phase: int = Phase.WAITING
var players: Array[PokerPlayer] = []
var community_cards: Array[Card] = []
var deck: Deck
var rule_variants: RuleVariants
var loan_system: LoanSystem
var hand_evaluator: HandEvaluator

## 盲注状态
var current_blind_level: int = 0
var blind_level_timer: float = 0.0
var dealer_index: int = 0  # 当前庄家座位索引

## 下注状态
var pot: int = 0
var current_bet: int = 0           # 当前最高下注额
var last_raise_amount: int = 0     # 上次加注额（最小加注限制）
var active_bettors: Array[int] = [] # 还需要行动的活跃玩家ID

## 同时决策
var pending_decisions: Dictionary = {}  # {player_id: {action, amount}}
var decision_timer: float = 0.0

## 变体选择
var variant_select_timer: float = 0.0

## 局数计数
var hand_count: int = 0

## 牌局历史（用于日志/回放）
var hand_history: Array[Dictionary] = []

func _init():
    deck = Deck.new()
    rule_variants = RuleVariants.new()
    loan_system = LoanSystem.new()
    hand_evaluator = HandEvaluator.new()

## 添加玩家
func add_player(id: int, name: String) -> PokerPlayer:
    for p in players:
        if p.id == id:
            return p
    
    var player = PokerPlayer.new(id, name)
    player.chips = STARTING_CHIPS
    player.seat_index = players.size()
    players.append(player)
    return player

## 移除玩家
func remove_player(id: int) -> void:
    for i in range(players.size()):
        if players[i].id == id:
            players.remove_at(i)
            return

## 获取玩家
func get_player(id: int) -> PokerPlayer:
    for p in players:
        if p.id == id:
            return p
    return null

## 获取活跃玩家（未淘汰）
func get_active_players() -> Array[PokerPlayer]:
    var result: Array[PokerPlayer] = []
    for p in players:
        if not p.is_eliminated():
            result.append(p)
    return result

## 获取本局参与玩家
func get_hand_players() -> Array[PokerPlayer]:
    var result: Array[PokerPlayer] = []
    for p in players:
        if p.status == PokerPlayer.Status.ACTIVE or p.status == PokerPlayer.Status.ALL_IN:
            result.append(p)
    return result

## 是否可以开始游戏
func can_start() -> bool:
    var active = get_active_players()
    return active.size() >= MIN_PLAYERS

## 开始游戏
func start_game() -> void:
    if not can_start():
        return
    
    # 初始化
    var active = get_active_players()
    if active.size() > MAX_PLAYERS:
        # 只保留前 MAX_PLAYERS 个
        for i in range(MAX_PLAYERS, active.size()):
            active[i].status = PokerPlayer.Status.ELIMINATED
    
    dealer_index = 0
    current_blind_level = 0
    blind_level_timer = 0.0
    hand_count = 0
    pot = 0
    
    start_new_hand()

## 开始新一局
func start_new_hand() -> bool:
    var active = get_active_players()
    if active.size() < 2:
        change_phase(Phase.GAME_OVER)
        if on_game_over.is_valid():
            on_game_over.call()
            _fire('game_over', [])
        return false
    
    hand_count += 1
    loan_system.current_round = hand_count
    
    # 重置状态
    community_cards.clear()
    pot = 0
    current_bet = 0
    last_raise_amount = 0
    pending_decisions.clear()
    
    # 重置玩家状态
    for p in active:
        p.reset_for_new_hand()
    
    # 确定庄家和盲注
    _assign_blinds()
    
    # 重置牌堆
    deck.reset()
    
    # 进入变体选择阶段
    change_phase(Phase.SELECT_VARIANT)
    variant_select_timer = VARIANT_SELECT_TIMEOUT
    
    return true

## 分配庄家和盲注
func _assign_blinds() -> void:
    var active = get_active_players()
    var n = active.size()
    
    # 清除之前的标记
    for p in active:
        p.is_dealer = false
        p.is_small_blind = false
        p.is_big_blind = false
    
    # 庄家位置
    var dealer = active[dealer_index % n]
    dealer.is_dealer = true
    
    # 小盲注（庄家下家）
    var sb_idx = (dealer_index + 1) % n
    var sb = active[sb_idx]
    sb.is_small_blind = true
    
    # 大盲注（小盲注下家）
    var bb_idx = (dealer_index + 2) % n
    var bb = active[bb_idx]
    bb.is_big_blind = true
    
    # 收取盲注
    var blinds = BLIND_LEVELS[mini(current_blind_level, BLIND_LEVELS.size() - 1)]
    var sb_amount = mini(blinds["small"], sb.chips)
    var bb_amount = mini(blinds["big"], bb.chips)
    
    pot += sb.bet(sb_amount)
    pot += bb.bet(bb_amount)
    current_bet = bb_amount
    last_raise_amount = bb_amount

## 选择变体（由大盲注玩家调用）
func select_variant(use_random: bool) -> void:
    if use_random:
        rule_variants.pick_random()
    else:
        rule_variants.set_variant(RuleVariants.Variant.STANDARD)
    
    # 应用变体到牌堆
    rule_variants.modify_deck(deck)
    deck.shuffle()
    
    if on_variant_selected.is_valid():
        on_variant_selected.call(rule_variants.current_variant)
        _fire('variant_selected', [rule_variants.current_variant])
    
    # 发底牌
    _deal_hole_cards()

## 发底牌
func _deal_hole_cards() -> void:
    change_phase(Phase.DEAL_HOLE)
    
    var active = get_active_players()
    for p in active:
        rule_variants.deal_hole_cards(deck, p)
    
    # 检查是否需要换牌阶段
    if rule_variants.has_swap_phase():
        change_phase(Phase.SWAP_CARDS)
        decision_timer = DECISION_TIMEOUT
        _setup_all_decisions()
    else:
        # 直接进入翻牌前下注
        _start_betting_round(Phase.PRE_FLOP)

## 执行换牌
func execute_swap(player_id: int, card_index: int) -> bool:
    var player = get_player(player_id)
    if not player:
        return false
    if phase != Phase.SWAP_CARDS:
        return false
    
    var new_card = rule_variants.execute_swap(deck, player, card_index)
    if new_card:
        player.has_made_decision = true
        pending_decisions[player_id] = {"action": "swap", "card_index": card_index}
        return true
    return false

## 跳过换牌
func skip_swap(player_id: int) -> void:
    var player = get_player(player_id)
    if not player:
        return
    player.has_made_decision = true
    pending_decisions[player_id] = {"action": "skip"}

## 开始下注轮
func _start_betting_round(new_phase: int) -> void:
    change_phase(new_phase)
    
    current_bet = 0
    last_raise_amount = BLIND_LEVELS[mini(current_blind_level, BLIND_LEVELS.size() - 1)]["big"]
    
    # 设置需要行动的玩家
    active_bettors.clear()
    var hand_players = get_hand_players()
    
    # 找到大盲注的下家作为第一个行动者
    var start_idx = 0
    for i in range(hand_players.size()):
        if hand_players[i].is_big_blind:
            start_idx = (i + 1) % hand_players.size()
            break
    
    # 按顺序添加需要行动的玩家
    for i in range(hand_players.size()):
        var idx = (start_idx + i) % hand_players.size()
        var p = hand_players[idx]
        if p.status == PokerPlayer.Status.ACTIVE:
            active_bettors.append(p.id)
            p.has_made_decision = false
            p.current_decision = PokerPlayer.Decision.NONE
    
    # 翻牌前：大盲注已经下了注，需要特殊处理
    if new_phase == Phase.PRE_FLOP:
        var bb_player = null
        for p in hand_players:
            if p.is_big_blind:
                bb_player = p
                break
        if bb_player:
            current_bet = bb_player.current_bet
            # 大盲注玩家如果不再加注，可以check
    
    # 开始同时决策
    pending_decisions.clear()
    decision_timer = DECISION_TIMEOUT

## 玩家做出决策
func make_decision(player_id: int, action: String, amount: int = 0) -> Dictionary:
    var player = get_player(player_id)
    if not player:
        return {"success": false, "message": "玩家不存在"}
    
    if not _can_player_decide(player_id):
        return {"success": false, "message": "当前不能决策"}
    
    if player.has_made_decision:
        return {"success": false, "message": "已经做出决策"}
    
    var result = _validate_and_apply_action(player, action, amount)
    if result.success:
        player.has_made_decision = true
        pending_decisions[player_id] = {
            "action": action,
            "amount": amount,
            "timestamp": Time.get_time_dict_from_system()
        }
        
        if on_player_action.is_valid():
            on_player_action.call(player_id, action, amount)
            _fire('player_action', [player_id, action, amount])
        
        # 检查是否所有人都已决策
        _check_all_decisions_made()
    
    return result

## 验证并应用操作
func _validate_and_apply_action(player: PokerPlayer, action: String, amount: int) -> Dictionary:
    var to_call = current_bet - player.current_bet
    
    match action.to_lower():
        "fold", "f":
            if player.current_bet >= current_bet:
                # 已跟注到最高，不能fold（应该check）
                return {"success": false, "message": "已跟注，请使用过牌"}
            player.status = PokerPlayer.Status.FOLDED
            player.current_decision = PokerPlayer.Decision.FOLD
            return {"success": true, "message": "%s 弃牌" % player.name}
        
        "check", "c" when to_call <= 0:
            player.current_decision = PokerPlayer.Decision.CHECK
            return {"success": true, "message": "%s 过牌" % player.name}
        
        "call", "ca":
            if to_call <= 0:
                return {"success": false, "message": "无需跟注，请过牌"}
            var call_amount = mini(to_call, player.chips)
            pot += player.bet(call_amount)
            player.current_decision = PokerPlayer.Decision.CALL
            return {"success": true, "message": "%s 跟注 %d" % [player.name, call_amount]}
        
        "raise", "r":
            if amount <= current_bet:
                return {"success": false, "message": "加注金额必须大于当前下注 %d" % current_bet}
            var min_raise = current_bet + last_raise_amount
            if amount < min_raise and player.chips > min_raise - player.current_bet:
                return {"success": false, "message": "加注至少到 %d" % min_raise}
            
            var to_raise = amount - player.current_bet
            to_raise = mini(to_raise, player.chips)
            
            last_raise_amount = amount - current_bet
            current_bet = amount
            pot += player.bet(to_raise)
            player.current_decision = PokerPlayer.Decision.RAISE
            
            # 加注后，其他已行动的玩家需要重新决策
            _reopen_betting(player.id)
            
            return {"success": true, "message": "%s 加注到 %d" % [player.name, amount]}
        
        "allin", "a":
            var all_in_amount = player.current_bet + player.chips
            pot += player.go_all_in()
            
            if all_in_amount > current_bet:
                last_raise_amount = all_in_amount - current_bet
                current_bet = all_in_amount
                _reopen_betting(player.id)
            
            player.current_decision = PokerPlayer.Decision.ALL_IN
            return {"success": true, "message": "%s 全押 %d" % [player.name, all_in_amount]}
        
        _:
            return {"success": false, "message": "未知操作: %s" % action}

## 重新开放下注（有人加注后）
func _reopen_betting(raiser_id: int) -> void:
    for p in get_hand_players():
        if p.id != raiser_id and p.status == PokerPlayer.Status.ACTIVE and p.has_made_decision:
            # 该玩家需要重新决策
            p.has_made_decision = false
            p.current_decision = PokerPlayer.Decision.NONE
            if not p.id in active_bettors:
                active_bettors.append(p.id)

## 检查玩家是否可以决策
func _can_player_decide(player_id: int) -> bool:
    var player = get_player(player_id)
    if not player:
        return false
    if player.status != PokerPlayer.Status.ACTIVE:
        return false
    
    match phase:
        Phase.SWAP_CARDS:
            return rule_variants.has_swap_phase()
        Phase.PRE_FLOP, Phase.FLOP_BETTING, Phase.TURN_BETTING, Phase.RIVER_BETTING:
            return true
        _:
            return false

## 检查是否所有人都已决策
func _check_all_decisions_made() -> void:
    var hand_players = get_hand_players()
    var all_done = true
    
    for p in hand_players:
        if p.status == PokerPlayer.Status.ACTIVE and not p.has_made_decision:
            all_done = false
            break
    
    if all_done:
        _resolve_betting_round()

## 结算下注轮
func _resolve_betting_round() -> void:
    # 检查是否只剩一个未弃牌玩家
    var active_in_hand = 0
    var last_active = null
    for p in get_hand_players():
        if p.status == PokerPlayer.Status.ACTIVE or p.status == PokerPlayer.Status.ALL_IN:
            active_in_hand += 1
            last_active = p
    
    if active_in_hand <= 1:
        # 直接 awarding pot
        _award_pot_to_last_player()
        return
    
    # 根据当前阶段进入下一阶段
    match phase:
        Phase.SWAP_CARDS:
            _start_betting_round(Phase.PRE_FLOP)
        Phase.PRE_FLOP:
            _deal_flop()
        Phase.FLOP_BETTING:
            _deal_turn()
        Phase.TURN_BETTING:
            _deal_river()
        Phase.RIVER_BETTING:
            _showdown()

## 发翻牌
func _deal_flop() -> void:
    var result = rule_variants.deal_community_cards(deck, community_cards)
    for card in result["flop"]:
        community_cards.append(card)
    
    if on_community_cards_dealt.is_valid():
        on_community_cards_dealt.call("flop", result["flop"])
        _fire('community_cards', ['flop', result['flop']])
    
    _start_betting_round(Phase.FLOP_BETTING)

## 发转牌
func _deal_turn() -> void:
    var result = rule_variants.deal_community_cards(deck, community_cards)
    for card in result["turn"]:
        community_cards.append(card)
    
    if on_community_cards_dealt.is_valid():
        on_community_cards_dealt.call("turn", result["turn"])
        _fire('community_cards', ['turn', result['turn']])
    
    _start_betting_round(Phase.TURN_BETTING)

## 发河牌
func _deal_river() -> void:
    var result = rule_variants.deal_community_cards(deck, community_cards)
    for card in result["river"]:
        community_cards.append(card)
    
    if on_community_cards_dealt.is_valid():
        on_community_cards_dealt.call("river", result["river"])
        _fire('community_cards', ['river', result['river']])
    
    _start_betting_round(Phase.RIVER_BETTING)

## 比牌
func _showdown() -> void:
    change_phase(Phase.SHOWDOWN)
    
    # 强制亮牌变体
    if rule_variants.force_showdown():
        for p in get_hand_players():
            for card in p.hole_cards:
                card.is_face_up = true
    
    # 评估每个玩家的牌
    var player_hands = {}
    for p in get_hand_players():
        if p.status == PokerPlayer.Status.FOLDED:
            continue
        var all_cards = p.hole_cards + community_cards
        player_hands[p.id] = all_cards
    
    # 找出赢家
    var winners = HandEvaluator.find_winners(player_hands)
    
    # 分配底池
    _award_pot(winners, player_hands)
    
    if on_showdown.is_valid():
        on_showdown.call(winners, player_hands)
        _fire('showdown', [winners, player_hands])
    
    # 延迟后结束本局
    _end_hand()

## 分配底池给赢家
func _award_pot(winners: Array[int], player_hands: Dictionary) -> void:
    if winners.is_empty():
        return
    
    var share = pot / winners.size()
    var remainder = pot % winners.size()
    
    for i in range(winners.size()):
        var player = get_player(winners[i])
        var amount = share
        if i < remainder:
            amount += 1
        player.add_chips(amount)
    
    pot = 0

## 只剩一个玩家时直接 award
func _award_pot_to_last_player() -> void:
    for p in get_hand_players():
        if p.status == PokerPlayer.Status.ACTIVE or p.status == PokerPlayer.Status.ALL_IN:
            p.add_chips(pot)
            pot = 0
            _end_hand()
            return

## 结束一局
func _end_hand() -> void:
    change_phase(Phase.HAND_END)
    
    # 处理到期借款
    var loan_results = loan_system.process_end_of_round()
    for result in loan_results:
        if result["repaid"]:
            var borrower = get_player(result["borrower_id"])
            var lender = get_player(result["lender_id"])
            if borrower and lender:
                if borrower.chips >= result["amount"]:
                    borrower.remove_chips(result["amount"])
                    lender.add_chips(result["amount"])
                else:
                    # 破产！
                    var actual = borrower.chips
                    borrower.chips = 0
                    lender.add_chips(actual)
                    borrower.status = PokerPlayer.Status.ELIMINATED
                    if on_player_eliminated.is_valid():
                        on_player_eliminated.call(borrower.id, "破产")
                        _fire('player_eliminated', [borrower.id, '破产'])
    
    # 检查淘汰
    for p in players:
        if p.chips <= 0 and not p.is_eliminated():
            p.status = PokerPlayer.Status.ELIMINATED
            if on_player_eliminated.is_valid():
                on_player_eliminated.call(p.id, "筹码耗尽")
                _fire('player_eliminated', [p.id, '筹码耗尽'])
    
    # 记录历史
    hand_history.append({
        "hand_number": hand_count,
        "variant": rule_variants.current_variant,
        "pot": pot,
        "community_cards": _cards_to_strings(community_cards)
    })
    
    if on_hand_end.is_valid():
        on_hand_end.call()
        _fire('hand_end', [])
    
    # 检查游戏是否结束
    var remaining = get_active_players()
    if remaining.size() <= 1:
        change_phase(Phase.GAME_OVER)
        if on_game_over.is_valid():
            on_game_over.call(remaining[0] if remaining.size() > 0 else null)
            _fire('game_over', [remaining[0] if remaining.size() > 0 else null])
    else:
        # 移动庄家位置
        dealer_index = (dealer_index + 1) % get_active_players().size()
        
        if on_hand_end.is_valid():
            # 延迟后自动开始下一局
            pass

## 处理超时（倒计时结束）
func process_timeout() -> void:
    match phase:
        Phase.SELECT_VARIANT:
            # 超时选择标准版
            select_variant(false)
        
        Phase.SWAP_CARDS, Phase.PRE_FLOP, Phase.FLOP_BETTING, Phase.TURN_BETTING, Phase.RIVER_BETTING:
            # 未决策的玩家自动弃牌
            for p in get_hand_players():
                if p.status == PokerPlayer.Status.ACTIVE and not p.has_made_decision:
                    if p.id in active_bettors:
                        make_decision(p.id, "fold")
            _resolve_betting_round()

## 更新（每帧调用，处理倒计时）
func update(delta: float) -> void:
    match phase:
        Phase.SELECT_VARIANT:
            variant_select_timer -= delta
            if variant_select_timer <= 0:
                process_timeout()
        
        Phase.SWAP_CARDS, Phase.PRE_FLOP, Phase.FLOP_BETTING, Phase.TURN_BETTING, Phase.RIVER_BETTING:
            decision_timer -= delta
            if decision_timer <= 0:
                process_timeout()

## 升级盲注
func upgrade_blinds() -> void:
    if current_blind_level < BLIND_LEVELS.size() - 1:
        current_blind_level += 1
        if on_blind_upgraded.is_valid():
            on_blind_upgraded.call(current_blind_level)
            _fire('blind_upgraded', [current_blind_level])

## 获取当前盲注
func get_current_blinds() -> Dictionary:
    return BLIND_LEVELS[mini(current_blind_level, BLIND_LEVELS.size() - 1)]

## 获取大盲注玩家
func get_big_blind_player() -> PokerPlayer:
    for p in get_active_players():
        if p.is_big_blind:
            return p
    return null

## 获取小盲注玩家
func get_small_blind_player() -> PokerPlayer:
    for p in get_active_players():
        if p.is_small_blind:
            return p
    return null

## 获取庄家玩家
func get_dealer_player() -> PokerPlayer:
    for p in get_active_players():
        if p.is_dealer:
            return p
    return null

## 获取当前阶段名称
func get_phase_name() -> String:
    match phase:
        Phase.WAITING: return "等待中"
        Phase.SELECT_VARIANT: return "选择变体"
        Phase.DEAL_HOLE: return "发底牌"
        Phase.SWAP_CARDS: return "换牌"
        Phase.PRE_FLOP: return "翻牌前下注"
        Phase.FLOP: return "发翻牌"
        Phase.FLOP_BETTING: return "翻牌圈下注"
        Phase.TURN: return "发转牌"
        Phase.TURN_BETTING: return "转牌圈下注"
        Phase.RIVER: return "发河牌"
        Phase.RIVER_BETTING: return "河牌圈下注"
        Phase.SHOWDOWN: return "比牌"
        Phase.HAND_END: return "局结束"
        Phase.GAME_OVER: return "游戏结束"
        _: return "未知"

## 获取倒计时剩余时间
func get_remaining_time() -> float:
    match phase:
        Phase.SELECT_VARIANT:
            return maxf(0, variant_select_timer)
        Phase.SWAP_CARDS, Phase.PRE_FLOP, Phase.FLOP_BETTING, Phase.TURN_BETTING, Phase.RIVER_BETTING:
            return maxf(0, decision_timer)
        _:
            return 0

## 设置所有玩家需要决策
func _setup_all_decisions() -> void:
    pending_decisions.clear()
    for p in get_hand_players():
        p.has_made_decision = false

## 改变阶段
func change_phase(new_phase: int) -> void:
    phase = new_phase
    if on_phase_changed.is_valid():
        on_phase_changed.call(new_phase, get_phase_name())
        _fire('phase_changed', [new_phase, get_phase_name()])

## 工具函数
func _cards_to_strings(cards: Array[Card]) -> Array[String]:
    var result: Array[String] = []
    for card in cards:
        result.append(str(card))
    return result

## 序列化完整状态
func to_dict() -> Dictionary:
    var player_dicts = []
    for p in players:
        player_dicts.append(p.to_dict())
    
    var cc_dicts = []
    for card in community_cards:
        cc_dicts.append(card.to_dict())
    
    return {
        "phase": phase,
        "phase_name": get_phase_name(),
        "players": player_dicts,
        "community_cards": cc_dicts,
        "pot": pot,
        "current_bet": current_bet,
        "blind_level": current_blind_level,
        "dealer_index": dealer_index,
        "hand_count": hand_count,
        "variant": rule_variants.to_dict(),
        "loan_system": loan_system.to_dict(),
        "remaining_time": get_remaining_time()
    }
