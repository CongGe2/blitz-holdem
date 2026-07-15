## AIController.gd — 精细化策略引擎 (integrated)
## Adapted from desktop AI spec. Uses game.on() callback system + Timer delays.
extends Node

# ============================================================
# 常量
# ============================================================

const DECISION_DELAY_MIN = 0.4
const DECISION_DELAY_MAX = 1.8

# ============================================================
# Preflop strength table (169 combos, Sklansky groups)
# ============================================================

const PREFLOP_TABLE = {
    "A_A_": 0.65, "K_K_": 0.63, "Q_Q_": 0.60, "A_K_s": 0.58, "J_J_": 0.57,
    "A_K_o": 0.56, "A_Q_s": 0.56, "K_Q_s": 0.55, "A_J_s": 0.55,
    "K_J_s": 0.54, "A_Q_o": 0.53, "A_T_s": 0.53, "K_Q_o": 0.52,
    "Q_J_s": 0.52, "K_T_s": 0.51, "A_J_o": 0.51, "Q_T_s": 0.50,
    "J_T_s": 0.50, "A_9_s": 0.49, "K_J_o": 0.49, "A_T_o": 0.48,
    "Q_J_o": 0.48, "K_9_s": 0.47, "J_T_o": 0.47, "A_8_s": 0.47,
    "Q_T_o": 0.46, "K_T_o": 0.46, "A_7_s": 0.46, "J_9_s": 0.45,
    "T_9_s": 0.45, "A_5_s": 0.45, "A_6_s": 0.45,
    "Q_9_s": 0.44, "K_8_s": 0.44, "A_9_o": 0.43, "J_T_s": 0.43,
    "A_4_s": 0.43, "T_8_s": 0.42, "K_7_s": 0.42, "A_8_o": 0.42,
    "Q_8_s": 0.41, "J_8_s": 0.41, "A_3_s": 0.41,
    "A_7_o": 0.40, "K_6_s": 0.40, "9_8_s": 0.40,
    "A_2_s": 0.39, "Q_7_s": 0.39, "K_5_s": 0.39, "J_7_s": 0.39,
    "T_7_s": 0.38, "K_4_s": 0.38, "Q_6_s": 0.38, "A_6_o": 0.38,
    "8_7_s": 0.37, "K_3_s": 0.37, "Q_5_s": 0.37, "J_6_s": 0.37,
    "T_6_s": 0.36, "K_8_o": 0.36, "A_5_o": 0.36, "7_6_s": 0.36,
    "Q_9_o": 0.35, "K_2_s": 0.35, "J_5_s": 0.35, "9_7_s": 0.35,
    "Q_4_s": 0.34, "T_5_s": 0.34, "8_6_s": 0.34, "K_7_o": 0.34,
    "J_4_s": 0.33, "Q_3_s": 0.33, "7_5_s": 0.33, "T_9_o": 0.33,
    "6_5_s": 0.32, "A_4_o": 0.32, "K_6_o": 0.32, "Q_8_o": 0.32,
    "J_3_s": 0.31, "9_6_s": 0.31, "5_4_s": 0.31, "T_4_s": 0.31,
    "8_5_s": 0.30, "J_2_s": 0.30, "K_5_o": 0.30, "A_3_o": 0.30,
    "Q_7_o": 0.30, "6_4_s": 0.29, "T_8_o": 0.29, "7_4_s": 0.29,
    "Q_2_s": 0.28, "9_5_s": 0.28, "5_3_s": 0.28, "K_4_o": 0.28,
    "J_8_o": 0.28, "8_4_s": 0.27, "T_3_s": 0.27, "A_2_o": 0.27,
    "6_3_s": 0.27, "Q_6_o": 0.27,
    "K_3_o": 0.26, "J_7_o": 0.26, "7_3_s": 0.26,
    "T_7_o": 0.25, "5_2_s": 0.25, "8_7_o": 0.25, "4_3_s": 0.25,
    "K_2_o": 0.24, "Q_5_o": 0.24, "J_6_o": 0.24,
    "Q_4_o": 0.22, "J_5_o": 0.22, "9_8_o": 0.22,
    "Q_3_o": 0.21, "T_5_o": 0.20, "9_7_o": 0.20, "7_6_o": 0.20,
}

# ============================================================
# Opponent stats data class
# ============================================================

class OpponentStats extends RefCounted:
    var hands_observed: int = 0
    var vpip_count: int = 0; var pfr_count: int = 0
    var bet_count: int = 0; var raise_count: int = 0
    var call_count: int = 0; var fold_count: int = 0
    var cbet_faced: int = 0; var cbet_folded: int = 0
    var three_bet_count: int = 0; var three_bet_faced: int = 0

    func get_vpip() -> float:
        if hands_observed == 0: return 0.0
        return float(vpip_count) / hands_observed

    func get_pfr() -> float:
        if hands_observed == 0: return 0.0
        return float(pfr_count) / hands_observed

    func get_af() -> float:
        var aggressive = bet_count + raise_count
        if call_count == 0: return 99.0 if aggressive > 0 else 0.0
        return float(aggressive) / call_count

    func get_fold_to_cbet() -> float:
        if cbet_faced == 0: return 0.5
        return float(cbet_folded) / cbet_faced

# ============================================================
# Member variables
# ============================================================

var game: PokerGame = null
var game_table: Control = null
var rng: RandomNumberGenerator
var _initialized: bool = false
var _is_running: bool = false

## Timer-based sequential AI action
var _action_timer: Timer = null
var _pending_queue: Array = []

## Pre-flop raiser tracking (for C-bet logic)
var _preflop_raiser_id: int = -1

## Opponent stats
var _opponent_stats: Dictionary = {}
var _current_round_actions: Array = []

## Difficulty (0.0-1.0)
var _difficulty: float = 0.85

# ============================================================
# Lifecycle
# ============================================================

func _ready():
    rng = RandomNumberGenerator.new()
    rng.randomize()
    _action_timer = Timer.new()
    _action_timer.one_shot = true
    _action_timer.timeout.connect(_on_action_timer)
    add_child(_action_timer)

func setup(p_game: PokerGame, p_game_table: Control) -> void:
    game = p_game
    game_table = p_game_table
    if not _initialized:
        _initialized = true
        game.on("phase_changed", _on_phase_changed)
        game.on("player_action", _on_player_action)
    _is_running = true

func register_ai(_player_id: int) -> void:
    pass  # kept for backward compat; AI detection via GameState.ai_player_ids

func set_difficulty(d: float) -> void:
    _difficulty = clampf(d, 0.0, 1.0)

func rescan() -> void:
    _action_timer.stop()
    _pending_queue.clear()
    _action_timer.start(0.5)

# ============================================================
# Game phase callbacks
# ============================================================

func _on_phase_changed(new_phase: int, _phase_name: String) -> void:
    if not _is_running: return
    match new_phase:
        PokerGame.Phase.SELECT_VARIANT:
            _schedule_delayed(0.3, _handle_variant_selection)
        PokerGame.Phase.SWAP_CARDS:
            _current_round_actions.clear()
            _schedule_ai_actions(0.5)
        PokerGame.Phase.PRE_FLOP:
            _current_round_actions.clear()
            _preflop_raiser_id = -1
            _schedule_ai_actions(0.8)
        PokerGame.Phase.FLOP_BETTING, PokerGame.Phase.TURN_BETTING, PokerGame.Phase.RIVER_BETTING:
            _current_round_actions.clear()
            _schedule_ai_actions(0.6)
        PokerGame.Phase.HAND_END:
            pass

func _on_player_action(player_id: int, action: String, _amount: int) -> void:
    _current_round_actions.append({"player_id": player_id, "action": action})
    if game.phase == PokerGame.Phase.PRE_FLOP:
        if action == "raise" or action == "allin":
            _preflop_raiser_id = player_id
    if not (player_id in GameState.ai_player_ids):
        _record_opponent_action(player_id, action)

# ============================================================
# Scheduling
# ============================================================

func _schedule_delayed(delay: float, fn: Callable) -> void:
    _pending_queue.append(fn)
    if _action_timer.is_stopped():
        _action_timer.start(delay)

func _schedule_ai_actions(base_delay: float) -> void:
    var ids = _get_ais_needing_action()
    var d = base_delay
    for ai_id in ids:
        _pending_queue.append(_execute_ai_decision.bind(ai_id))
    if not _pending_queue.is_empty() and _action_timer.is_stopped():
        _action_timer.start(base_delay)

func _get_ais_needing_action() -> Array:
    var result = []
    for p in game.get_hand_players():
        if p.id in GameState.ai_player_ids:
            if p.status == PokerPlayer.Status.ACTIVE and not p.has_made_decision:
                result.append(p.id)
    return result

func _on_action_timer() -> void:
    if _pending_queue.is_empty(): return
    var fn = _pending_queue.pop_front()
    fn.call()
    if not _pending_queue.is_empty():
        _action_timer.start(rng.randf_range(0.3, 1.0))

# ============================================================
# Execute single AI decision
# ============================================================

func _execute_ai_decision(ai_id: int) -> void:
    if not game or not _is_running: return
    var player = game.get_player(ai_id)
    if not player or player.status != PokerPlayer.Status.ACTIVE: return
    if player.has_made_decision: return

    match game.phase:
        PokerGame.Phase.SWAP_CARDS: _handle_swap(player)
        _: _make_betting_decision(ai_id)

# ============================================================
# Variant selection
# ============================================================

func _handle_variant_selection() -> void:
    if not game: return
    var bb = game.get_big_blind_player()
    if not bb or not (bb.id in GameState.ai_player_ids): return
    var use_random = rng.randf() < (0.3 + _difficulty * 0.3)
    game.select_variant(use_random)

# ============================================================
# Swap (换牌权 variant)
# ============================================================

func _handle_swap(player: PokerPlayer) -> void:
    if player.hole_cards.size() < 2:
        game.skip_swap(player.id); return
    var worst_idx = 0; var worst_val = 999
    for i in range(player.hole_cards.size()):
        var c = player.hole_cards[i]
        var v = c.rank
        for j in range(player.hole_cards.size()):
            if i != j and player.hole_cards[j].rank == c.rank: v += 20
        if v < worst_val: worst_val = v; worst_idx = i
    if worst_val < 15: game.execute_swap(player.id, worst_idx)
    else: game.skip_swap(player.id)

# ============================================================
# Core betting decision
# ============================================================

func _make_betting_decision(player_id: int) -> void:
    var player = game.get_player(player_id)
    if not player: return

    var strength = _evaluate_hand(player)
    var to_call = game.current_bet - player.current_bet
    var pot_odds = _calc_pot_odds(to_call, game.pot)
    var opp = _get_opponent_profiles()
    var was_raiser = (player_id == _preflop_raiser_id)
    var has_pos = _has_position_advantage(player)
    var bb = game.get_current_blinds()["big"]
    var stack_bb = float(player.chips) / bb

    var action = "fold"; var amount = 0

    # Short stack push-fold
    if stack_bb <= 10.0 and game.phase == PokerGame.Phase.PRE_FLOP:
        var dec = _short_stack_push_fold(player, strength, stack_bb)
        _send_action(player_id, dec.action, dec.get("amount", 0)); return

    if to_call <= 0:
        var dec = _decision_free(strength, player, was_raiser, has_pos, opp)
        action = dec.action; amount = dec.get("amount", 0)
    else:
        var dec = _decision_call(strength, to_call, pot_odds, player, has_pos, opp)
        action = dec.action; amount = dec.get("amount", 0)

    # Execute with fallback
    var result = game.make_decision(player_id, action, amount)
    if not result.success:
        if to_call <= 0: game.make_decision(player_id, "check")
        else:
            var cr = game.make_decision(player_id, "call")
            if not cr.success: game.make_decision(player_id, "fold")

    # Log
    var pname = player.name
    match action:
        "fold": ChatManager.add_system_message("%s 弃牌 🚫" % pname)
        "check": pass
        "call": ChatManager.add_system_message("%s 跟注 %d" % [pname, to_call])
        "raise": ChatManager.add_system_message("%s 加注到 %d" % [pname, amount])
        "allin": ChatManager.add_system_message("%s 全押！🔥" % pname)

func _decision_free(strength: float, player: PokerPlayer, was_raiser: bool, has_pos: bool, opp: Dictionary) -> Dictionary:
    var pot = game.pot; var bb = game.get_current_blinds()["big"]

    if strength >= 0.80:
        if _is_dry_board() and has_pos and rng.randf() < 0.8: return {"action": "check"}
        return {"action": "raise", "amount": _bet_size(pot, strength, "value")}

    if strength >= 0.60:
        return {"action": "raise", "amount": _bet_size(pot, strength, "value")}

    if strength >= 0.40:
        if _is_wet_board() and not has_pos: return {"action": "check"}
        if has_pos and _is_opponent_weak(opp):
            return {"action": "raise", "amount": _bet_size(pot, strength, "probe")}
        return {"action": "check"}

    if was_raiser and strength >= 0.25 and _should_cbet(player, strength):
        return {"action": "raise", "amount": maxi(bb * 2, int(pot * 0.55))}

    if has_pos and _is_float_opportunity() and strength >= 0.20:
        return {"action": "raise", "amount": maxi(bb * 2, int(pot * 0.45))}

    if strength >= 0.12 and strength < 0.30:
        if rng.randf() < _calc_bluff_freq(opp):
            return {"action": "raise", "amount": _bet_size(pot, strength, "bluff")}

    return {"action": "check"}

func _decision_call(strength: float, to_call: int, pot_odds: float, player: PokerPlayer, has_pos: bool, opp: Dictionary) -> Dictionary:
    var pot = game.pot

    if strength >= 0.75 and not has_pos and rng.randf() < 0.4:
        return {"action": "raise", "amount": player.current_bet + maxi(to_call * 3, int(pot * 0.75))}

    if strength >= 0.65:
        return {"action": "raise", "amount": _bet_size(pot + to_call, strength, "value")}

    if strength >= 0.35:
        var implied = _calc_implied_odds(player, strength)
        if pot_odds <= strength + implied: return {"action": "call"}
        if strength >= 0.45 and rng.randf() < 0.3: return {"action": "call"}

    var outs = _count_outs(player)
    if outs >= 8:
        var draw_odds = float(outs) / 47.0
        if pot_odds <= draw_odds * 1.5: return {"action": "call"}

    if strength >= 0.25 and _is_opponent_very_weak(opp) and rng.randf() < 0.15:
        return {"action": "call"}

    return {"action": "fold"}

# ============================================================
# Short stack push-fold
# ============================================================

func _short_stack_push_fold(player: PokerPlayer, strength: float, stack_bb: float) -> Dictionary:
    var pf = _get_position_factor(player)
    var threshold: float
    if stack_bb <= 5.0: threshold = 0.22
    elif stack_bb <= 8.0: threshold = 0.30
    else: threshold = 0.38
    threshold -= pf * 0.06
    if _is_blind_pressure(player): threshold -= 0.05
    var icm = _calc_icm_pressure(player); threshold += icm * 0.08
    if strength >= threshold: return {"action": "allin"}
    return {"action": "fold"}

# ============================================================
# Hand evaluation
# ============================================================

func _evaluate_hand(player: PokerPlayer) -> float:
    if game.phase == PokerGame.Phase.PRE_FLOP:
        return _eval_preflop(player.hole_cards, player)
    var all_cards = player.hole_cards + game.community_cards
    var er = HandEvaluator.evaluate(all_cards)
    var base = _rank_to_strength(er.hand_rank, er.primary_value)
    base = maxf(base, _evaluate_draws(player, game.community_cards))
    base = lerpf(base, 1.0, _calc_nut_potential(player, game.community_cards) * 0.15)
    base += _get_texture_adjust(er.hand_rank, game.community_cards)
    return clampf(base, 0.0, 1.0)

func _rank_to_strength(rank: int, primary: int) -> float:
    match rank:
        HandEvaluator.HandRank.HIGH_CARD: return 0.05 + float(primary) / 300.0
        HandEvaluator.HandRank.ONE_PAIR: return 0.15 + float(primary - 2) / 120.0
        HandEvaluator.HandRank.TWO_PAIR: return 0.30 + float(primary - 2) / 120.0
        HandEvaluator.HandRank.THREE_OF_A_KIND: return 0.45 + float(primary - 2) / 240.0
        HandEvaluator.HandRank.STRAIGHT: return 0.52 + float(primary - 5) / 180.0
        HandEvaluator.HandRank.FLUSH: return 0.58 + float(primary - 2) / 300.0
        HandEvaluator.HandRank.FULL_HOUSE: return 0.65 + float(primary - 2) / 360.0
        HandEvaluator.HandRank.FOUR_OF_A_KIND: return 0.70 + float(primary - 2) / 360.0
        HandEvaluator.HandRank.STRAIGHT_FLUSH: return 0.80 + float(primary - 5) / 180.0
        HandEvaluator.HandRank.ROYAL_FLUSH: return 1.0
        HandEvaluator.HandRank.FIVE_OF_A_KIND: return 0.95
        _: return 0.05

func _eval_preflop(hole: Array[Card], player: PokerPlayer) -> float:
    if hole.size() < 2: return 0.0
    var jokers = 0; var normal: Array[Card] = []
    for c in hole:
        if c.is_joker(): jokers += 1
        else: normal.append(c)

    if jokers > 0:
        if jokers >= 2: return 0.68
        var s = 0.45
        if normal.size() > 0: s += float(normal[0].rank) / 30.0
        return clampf(s + _get_position_factor(player) * 0.04, 0.0, 0.70)

    var r1 = normal[0].rank; var r2 = normal[1].rank
    var suited = normal[0].suit == normal[1].suit
    if r2 > r1: var t = r1; r1 = r2; r2 = t
    var key = "%s_%s_%s" % [_rank_char(r1), _rank_char(r2), "s" if suited else ("o" if r1 != r2 else "")]
    var base = PREFLOP_TABLE.get(key, 0.15)

    base += _get_position_factor(player) * 0.05
    var bb = game.get_current_blinds()["big"]
    var stack_bb = float(player.chips) / bb
    if stack_bb > 40 and suited and absi(r1 - r2) <= 2 and r1 >= 10: base += 0.03
    elif stack_bb < 15:
        if r1 < 10: base -= 0.05
        if r1 >= 13: base += 0.04

    var n = game.get_hand_players().size()
    if n <= 2: base += 0.04
    elif n >= 4: base -= 0.03
    if _is_blind_pressure(player): base += 0.05
    if game.current_bet > bb: base -= 0.08

    return clampf(base, 0.0, 0.72)

# ============================================================
# Draws & outs
# ============================================================

func _evaluate_draws(player: PokerPlayer, community: Array[Card]) -> float:
    if community.size() < 3: return 0.0
    var outs = _count_outs(player)
    if outs >= 15: return 0.55
    elif outs >= 12: return 0.50
    elif outs >= 9: return 0.45
    elif outs >= 8: return 0.40
    elif outs >= 5: return 0.28
    elif outs >= 4: return 0.20
    return 0.0

func _count_outs(player: PokerPlayer) -> int:
    if game.community_cards.size() < 3: return 0
    var all = player.hole_cards + game.community_cards
    var outs = 0; var suits = {0: 0, 1: 0, 2: 0, 3: 0}; var ranks = {}
    for c in all:
        if not c.is_joker():
            suits[c.suit] = suits.get(c.suit, 0) + 1
            ranks[c.rank] = ranks.get(c.rank, 0) + 1
    for s in range(4):
        if suits.get(s, 0) == 4: outs += 9
    var ur = ranks.keys(); ur.sort()
    for i in range(ur.size()):
        var cons = 1
        for j in range(i + 1, ur.size()):
            if ur[j] == ur[i] + cons: cons += 1
            elif ur[j] > ur[i] + cons: break
        if cons >= 4: outs += 8; break
    return outs

# ============================================================
# Nut potential
# ============================================================

func _calc_nut_potential(player: PokerPlayer, community: Array[Card]) -> float:
    if community.size() < 3: return 0.0
    var pot = 0.0; var all = player.hole_cards + community
    var suits = {}
    for c in all:
        if not c.is_joker() and c.suit < 4: suits[c.suit] = suits.get(c.suit, 0) + 1
    for cnt in suits.values():
        if cnt >= 4: pot = maxf(pot, 0.4)
    var rks = []; for c in all: if not c.is_joker(): rks.append(c.rank); rks.sort()
    var uniq = []; for r in rks: if uniq.is_empty() or uniq[-1] != r: uniq.append(r)
    for i in range(uniq.size() - 3):
        if uniq[i + 3] - uniq[i] <= 4: pot = maxf(pot, 0.35); break
    return pot

# ============================================================
# Board texture
# ============================================================

func _is_dry_board() -> bool:
    if game.community_cards.size() < 3: return true
    var suits = {}; var ranks = []
    for c in game.community_cards:
        if not c.is_joker(): suits[c.suit] = suits.get(c.suit, 0) + 1; ranks.append(c.rank)
    for cnt in suits.values():
        if cnt >= 2: return false
    ranks.sort()
    for i in range(ranks.size() - 1):
        if ranks[i + 1] - ranks[i] <= 2: return false
    return true

func _is_wet_board() -> bool: return not _is_dry_board()

func _get_texture_adjust(hand_rank: int, _community: Array[Card]) -> float:
    if _is_wet_board():
        if hand_rank <= HandEvaluator.HandRank.ONE_PAIR: return -0.05
        elif hand_rank == HandEvaluator.HandRank.TWO_PAIR: return -0.02
    else:
        if hand_rank >= HandEvaluator.HandRank.ONE_PAIR: return 0.03
    return 0.0

# ============================================================
# Bet sizing
# ============================================================

func _bet_size(pot: int, strength: float, btype: String = "value") -> int:
    var bb = game.get_current_blinds()["big"]
    var mult: float
    match btype:
        "value": mult = 0.50 + strength * 0.40
        "bluff": mult = 0.35 + rng.randf() * 0.15
        "probe": mult = 0.45
        "cbet": mult = 0.55
        _: mult = 0.50
    var sz = maxi(bb * 2, int(pot * mult))
    return (sz / bb) * bb

func _should_cbet(player: PokerPlayer, _strength: float) -> bool:
    if player.id != _preflop_raiser_id: return false
    if _is_dry_board(): return rng.randf() < 0.75
    if _has_ace_on_board(): return rng.randf() < 0.70
    if _is_wet_board(): return rng.randf() < 0.40
    return rng.randf() < 0.60

func _is_float_opportunity() -> bool:
    return false  # simplified for now

# ============================================================
# Pot odds & implied odds
# ============================================================

func _calc_pot_odds(to_call: int, pot: int) -> float:
    if to_call <= 0: return 1.0
    return float(to_call) / float(pot + to_call)

func _calc_implied_odds(player: PokerPlayer, _strength: float) -> float:
    var max_stack = 0
    for p in game.get_hand_players():
        if p.id != player.id and p.chips > max_stack: max_stack = p.chips
    return _calc_nut_potential(player, game.community_cards) * 0.15

# ============================================================
# Position
# ============================================================

func _has_position_advantage(player: PokerPlayer) -> bool:
    if player.is_dealer: return true
    return not player.is_small_blind and not player.is_big_blind

func _get_position_factor(player: PokerPlayer) -> float:
    if player.is_dealer: return 1.0
    elif not player.is_small_blind and not player.is_big_blind: return 0.5
    elif player.is_small_blind: return -0.5
    return -1.0

# ============================================================
# ICM / Tournament
# ============================================================

func _is_blind_pressure(player: PokerPlayer) -> bool:
    var bb = game.get_current_blinds()["big"]
    var stack_bb = float(player.chips) / bb
    if player.is_big_blind and player.chips < bb * 3: return true
    if stack_bb < 8: return true
    return false

func _calc_icm_pressure(player: PokerPlayer) -> float:
    var act = game.get_active_players(); var total = 0
    for p in act: total += p.chips
    var avg = float(total) / act.size()
    var ratio = float(player.chips) / avg
    if ratio < 0.5: return -0.6
    elif ratio < 0.8: return -0.3
    elif ratio > 2.0: return 0.3
    elif ratio > 3.0: return 0.5
    return 0.0

# ============================================================
# Opponent modeling
# ============================================================

func _record_opponent_action(pid: int, action: String) -> void:
    if not _opponent_stats.has(pid): _opponent_stats[pid] = OpponentStats.new()
    var s = _opponent_stats[pid]; s.hands_observed += 1
    match action:
        "fold": s.fold_count += 1
        "call": s.call_count += 1
        "raise", "allin": s.raise_count += 1; s.bet_count += 1

func _get_opponent_profiles() -> Dictionary:
    var pp = {}
    for p in game.get_hand_players():
        if not (p.id in GameState.ai_player_ids) and _opponent_stats.has(p.id):
            pp[p.id] = _opponent_stats[p.id]
    return pp

func _is_opponent_weak(opp: Dictionary) -> bool:
    for s in opp.values():
        if s.get_vpip() > 0.40 or s.get_af() < 1.0: return true
    return false

func _is_opponent_very_weak(opp: Dictionary) -> bool:
    for s in opp.values():
        if s.get_vpip() > 0.45 and s.get_af() < 0.8: return true
    return false

func _calc_bluff_freq(opp: Dictionary) -> float:
    var f = 0.12
    for s in opp.values():
        if s.get_fold_to_cbet() > 0.6: f += 0.08
        elif s.get_vpip() > 0.40: f -= 0.05
        if s.get_af() > 3.0: f -= 0.03
    return clampf(f, 0.05, 0.25)

# ============================================================
# Helpers
# ============================================================

func _rank_char(rank: int) -> String:
    if rank == 14: return "A"
    elif rank == 13: return "K"
    elif rank == 12: return "Q"
    elif rank == 11: return "J"
    elif rank == 10: return "T"
    return str(rank)

func _has_ace_on_board() -> bool:
    for c in game.community_cards:
        if not c.is_joker() and c.rank == 14: return true
    return false

func _send_action(player_id: int, action: String, amount: int = 0) -> void:
    # Always call game.make_decision directly in single-player or as host
    game.make_decision(player_id, action, amount)
