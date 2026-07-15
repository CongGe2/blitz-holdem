# Blitz Hold'em — 完整源代码汇编

> 文件数: 21 | 引擎: Godot 4.6 / Summer Engine

---

## 📄 scripts/card.gd (107行)

```gd
## Card.gd
## 卡牌数据类 — 纯数据容器，不包含渲染逻辑

class_name Card
extends RefCounted

enum Suit { SPADES, HEARTS, DIAMONDS, CLUBS, JOKER }
enum Rank {
    TWO = 2, THREE = 3, FOUR = 4, FIVE = 5,
    SIX = 6, SEVEN = 7, EIGHT = 8, NINE = 9,
    TEN = 10, JACK = 11, QUEEN = 12, KING = 13, ACE = 14,
    JOKER = 99
}

const SUIT_SYMBOLS = {
    Suit.SPADES: "♠",
    Suit.HEARTS: "♥",
    Suit.DIAMONDS: "♦",
    Suit.CLUBS: "♣",
    Suit.JOKER: "🃏"
}

const RANK_SYMBOLS = {
    Rank.TWO: "2", Rank.THREE: "3", Rank.FOUR: "4", Rank.FIVE: "5",
    Rank.SIX: "6", Rank.SEVEN: "7", Rank.EIGHT: "8", Rank.NINE: "9",
    Rank.TEN: "10", Rank.JACK: "J", Rank.QUEEN: "Q", Rank.KING: "K", Rank.ACE: "A",
    Rank.JOKER: "★"
}

const SUIT_COLORS = {
    Suit.SPADES: Color.BLACK,
    Suit.HEARTS: Color.CRIMSON,
    Suit.DIAMONDS: Color.CRIMSON,
    Suit.CLUBS: Color.BLACK,
    Suit.JOKER: Color.GOLD
}

var suit: int
var rank: int
var is_face_up: bool = false

func _init(s: int = Suit.SPADES, r: int = Rank.TWO):
    suit = s
    rank = r

## 获取花色符号
func get_suit_symbol() -> String:
    return SUIT_SYMBOLS.get(suit, "?")

## 获取点数符号
func get_rank_symbol() -> String:
    return RANK_SYMBOLS.get(rank, "?")

## 获取完整显示文本（如 "♠A"）
func get_display_text() -> String:
    if suit == Suit.JOKER:
        return "🃏"
    return get_suit_symbol() + get_rank_symbol()

## 获取花色颜色（用于UI渲染）
func get_color() -> Color:
    return SUIT_COLORS.get(suit, Color.WHITE)

## 是否为红色花色
func is_red() -> bool:
    return suit == Suit.HEARTS or suit == Suit.DIAMONDS

## 是否为黑色花色
func is_black() -> bool:
    return suit == Suit.SPADES or suit == Suit.CLUBS

## 王牌可以当任意牌
func is_joker() -> bool:
    return suit == Suit.JOKER

## 获取数值化的等级（用于排序和比较）
func get_value() -> int:
    return rank

## 复制卡牌
func duplicate() -> Card:
    var c = Card.new(suit, rank)
    c.is_face_up = is_face_up
    return c

## 序列化为字典（用于网络传输）
func to_dict() -> Dictionary:
    return {"suit": suit, "rank": rank, "face_up": is_face_up}

## 从字典反序列化
static func from_dict(d: Dictionary) -> Card:
    var c = Card.new(d.get("suit", 0), d.get("rank", 2))
    c.is_face_up = d.get("face_up", false)
    return c

## 字符串表示
func _to_string() -> String:
    if not is_face_up:
        return "🂠"
    return get_display_text()

## 比较函数（用于排序，从大到小）
static func compare_desc(a: Card, b: Card) -> bool:
    if a.rank != b.rank:
        return a.rank > b.rank
    return a.suit > b.suit

```

---

## 📄 scripts/deck.gd (126行)

```gd
## Deck.gd
## 牌堆管理 — 发牌、洗牌、重置

class_name Deck
extends RefCounted

var cards: Array[Card] = []
var discard_pile: Array[Card] = []
var rng: RandomNumberGenerator

## 是否包含王牌（万能牌变体用）
var include_jokers: bool = false
var joker_count: int = 0

func _init():
    rng = RandomNumberGenerator.new()
    rng.randomize()
    reset()

## 重置牌堆（标准 52 张）
func reset() -> void:
    cards.clear()
    discard_pile.clear()
    
    # 生成 52 张标准牌
    for s in range(0, 4):  # SPADES, HEARTS, DIAMONDS, CLUBS
        for r in range(2, 15):  # TWO 到 ACE
            cards.append(Card.new(s, r))
    
    # 如果启用了王牌，添加王牌
    if include_jokers and joker_count > 0:
        for i in range(joker_count):
            cards.append(Card.new(Card.Suit.JOKER, Card.Rank.JOKER))

## 洗牌
func shuffle() -> void:
    # Fisher-Yates 洗牌算法
    for i in range(cards.size() - 1, 0, -1):
        var j = rng.randi_range(0, i)
        var temp = cards[i]
        cards[i] = cards[j]
        cards[j] = temp

## 发一张牌（face_up 参数控制是否翻开）
func draw(face_up: bool = false) -> Card:
    if cards.is_empty():
        # 牌堆空了，回收弃牌重新洗牌
        cards = discard_pile.duplicate()
        discard_pile.clear()
        shuffle()
    
    if cards.is_empty():
        push_error("牌堆已空，无法发牌！")
        return null
    
    var card = cards.pop_back()
    card.is_face_up = face_up
    return card

## 发多张牌
func draw_multiple(count: int, face_up: bool = false) -> Array[Card]:
    var result: Array[Card] = []
    for i in range(count):
        var card = draw(face_up)
        if card:
            result.append(card)
    return result

## 弃掉一张牌
func discard(card: Card) -> void:
    card.is_face_up = false
    discard_pile.append(card)

## 弃掉多张牌
func discard_multiple(cards_to_discard: Array[Card]) -> void:
    for card in cards_to_discard:
        discard(card)

## 剩余牌数
func remaining() -> int:
    return cards.size()

## 添加王牌（用于王牌入侵变体）
func add_jokers(count: int = 2) -> void:
    include_jokers = true
    joker_count = count
    reset()
    shuffle()

## 移除王牌
func remove_jokers() -> void:
    include_jokers = false
    joker_count = 0
    # 过滤掉现有的王牌
    var filtered: Array[Card] = []
    for card in cards:
        if not card.is_joker():
            filtered.append(card)
    cards = filtered
    
    filtered = []
    for card in discard_pile:
        if not card.is_joker():
            filtered.append(card)
    discard_pile = filtered

## 从牌堆中移除指定卡牌
func remove_card(card: Card) -> bool:
    for i in range(cards.size()):
        if cards[i].suit == card.suit and cards[i].rank == card.rank:
            cards.remove_at(i)
            return true
    return false

## 序列化（用于网络同步）
func to_dict() -> Dictionary:
    return {
        "remaining": cards.size(),
        "include_jokers": include_jokers,
        "joker_count": joker_count
    }

## 字符串表示
func _to_string() -> String:
    return "Deck[%d cards remaining]" % cards.size()

```

---

## 📄 scripts/player.gd (145行)

```gd
## Player.gd
## 玩家数据类 — 包含玩家状态、手牌、操作等

class_name PokerPlayer
extends RefCounted

## 玩家状态
enum Status {
    WAITING,      # 等待中（未参与当前局）
    ACTIVE,       # 活跃（参与当前局）
    FOLDED,       # 已弃牌
    ALL_IN,       # 已全押
    ELIMINATED    # 已淘汰
}

## 玩家决策
enum Decision {
    NONE,         # 尚未决策
    FOLD,         # 弃牌
    CHECK,        # 过牌
    CALL,         # 跟注
    RAISE,        # 加注
    ALL_IN        # 全押
}

var id: int                    # 唯一ID（网络peer_id或本地ID）
var name: String               # 玩家名字
var chips: int = 2000          # 当前筹码（起始2000）
var hole_cards: Array[Card] = []   # 底牌
var status: int = Status.ACTIVE
var current_decision: int = Decision.NONE
var current_bet: int = 0       # 当前轮次已下注金额
var total_bet: int = 0         # 本局总下注金额

## 座位位置（0-3，用于UI定位）
var seat_index: int = 0

## 是否为庄家/大小盲注
var is_dealer: bool = false
var is_small_blind: bool = false
var is_big_blind: bool = false

## 是否已做出决策（用于同时决策机制）
var has_made_decision: bool = false

## 换牌权变体：是否已使用换牌
var has_used_swap: bool = false

## 一明一暗变体：明牌索引
var exposed_card_index: int = 0  # 0 表示第一张为明牌

func _init(p_id: int, p_name: String):
    id = p_id
    name = p_name

## 重置每局状态
func reset_for_new_hand() -> void:
    hole_cards.clear()
    status = Status.ACTIVE
    current_decision = Decision.NONE
    current_bet = 0
    total_bet = 0
    has_made_decision = false
    has_used_swap = false
    is_dealer = false
    is_small_blind = false
    is_big_blind = false

## 是否可以行动
func can_act() -> bool:
    return status == Status.ACTIVE and not has_made_decision

## 是否还可以下注（未弃牌且未全押）
func is_in_hand() -> bool:
    return status == Status.ACTIVE or status == Status.ALL_IN

## 下注（返回实际下注金额）
func bet(amount: int) -> int:
    amount = mini(amount, chips)
    chips -= amount
    current_bet += amount
    total_bet += amount
    
    if chips == 0:
        status = Status.ALL_IN
    
    return amount

## 全押
func go_all_in() -> int:
    var amount = chips
    return bet(amount)

## 获得筹码（赢牌或借款）
func add_chips(amount: int) -> void:
    chips += amount

## 扣除筹码（还债等）
func remove_chips(amount: int) -> bool:
    if chips < amount:
        return false
    chips -= amount
    return true

## 是否已淘汰
func is_eliminated() -> bool:
    return status == Status.ELIMINATED or chips <= 0

## 获取明牌（一明一暗变体用）
func get_exposed_card() -> Card:
    if hole_cards.is_empty():
        return null
    return hole_cards[exposed_card_index]

## 获取暗牌（一明一暗变体用）
func get_hidden_card() -> Card:
    if hole_cards.size() < 2:
        return null
    var hidden_idx = 1 - exposed_card_index
    return hole_cards[hidden_idx]

## 序列化
func to_dict() -> Dictionary:
    var hole_dicts = []
    for card in hole_cards:
        hole_dicts.append(card.to_dict())
    
    return {
        "id": id,
        "name": name,
        "chips": chips,
        "hole_cards": hole_dicts,
        "status": status,
        "current_bet": current_bet,
        "total_bet": total_bet,
        "seat_index": seat_index,
        "is_dealer": is_dealer,
        "is_small_blind": is_small_blind,
        "is_big_blind": is_big_blind
    }

## 字符串表示
func _to_string() -> String:
    return "%s[%d chips, %s]" % [name, chips, Status.keys()[status]]

```

---

## 📄 scripts/hand_evaluator.gd (657行)

```gd
## HandEvaluator.gd
## 牌型评估器 — 从7张牌中选出最佳5张组合并评级
## 支持标准牌型和王牌（万能牌）变体

class_name HandEvaluator
extends RefCounted

## 牌型等级（越大越好）
enum HandRank {
    HIGH_CARD = 1,
    ONE_PAIR = 2,
    TWO_PAIR = 3,
    THREE_OF_A_KIND = 4,
    STRAIGHT = 5,
    FLUSH = 6,
    FULL_HOUSE = 7,
    FOUR_OF_A_KIND = 8,
    STRAIGHT_FLUSH = 9,
    ROYAL_FLUSH = 10,
    FIVE_OF_A_KIND = 11  # 王牌变体中可能出现五条
}

## 评估结果
class EvalResult extends RefCounted:
    var hand_rank: int = 0
    var primary_value: int = 0    # 主要比较值（如对子的点数）
    var kickers: Array[int] = []  # 踢脚牌（从大到小排序）
    var best_hand: Array[Card] = []  # 构成牌型的5张牌
    
    ## 比较两个结果
    ## @return: 1 if self > other, -1 if self < other, 0 if equal
    func compare_to(other: EvalResult) -> int:
        if hand_rank != other.hand_rank:
            return 1 if hand_rank > other.hand_rank else -1
        if primary_value != other.primary_value:
            return 1 if primary_value > other.primary_value else -1
        # 比较踢脚牌
        for i in range(min(kickers.size(), other.kickers.size())):
            if kickers[i] != other.kickers[i]:
                return 1 if kickers[i] > other.kickers[i] else -1
        return 0
    
    ## 获取牌型名称
    func get_rank_name() -> String:
        match hand_rank:
            HandRank.HIGH_CARD: return "高牌"
            HandRank.ONE_PAIR: return "一对"
            HandRank.TWO_PAIR: return "两对"
            HandRank.THREE_OF_A_KIND: return "三条"
            HandRank.STRAIGHT: return "顺子"
            HandRank.FLUSH: return "同花"
            HandRank.FULL_HOUSE: return "葫芦"
            HandRank.FOUR_OF_A_KIND: return "四条"
            HandRank.STRAIGHT_FLUSH: return "同花顺"
            HandRank.ROYAL_FLUSH: return "皇家同花顺"
            HandRank.FIVE_OF_A_KIND: return "五条"
            _: return "未知"
    
    ## 获取完整描述
    func get_description() -> String:
        var name = get_rank_name()
        if hand_rank == HandRank.ONE_PAIR:
            name += " (%s)" % _rank_to_string(primary_value)
        elif hand_rank == HandRank.TWO_PAIR:
            name += " (%s和%s)" % [_rank_to_string(primary_value), _rank_to_string(kickers[0] if kickers.size() > 0 else 0)]
        elif hand_rank == HandRank.THREE_OF_A_KIND:
            name += " (%s)" % _rank_to_string(primary_value)
        elif hand_rank == HandRank.STRAIGHT or hand_rank == HandRank.STRAIGHT_FLUSH:
            name += " (%s高)" % _rank_to_string(primary_value)
        elif hand_rank == HandRank.FLUSH:
            name += " (%s高)" % _rank_to_string(primary_value)
        elif hand_rank == HandRank.FULL_HOUSE:
            var pair_rank = kickers[0] if kickers.size() > 0 else 0
            name += " (%s带%s)" % [_rank_to_string(primary_value), _rank_to_string(pair_rank)]
        elif hand_rank == HandRank.FOUR_OF_A_KIND:
            name += " (%s)" % _rank_to_string(primary_value)
        elif hand_rank == HandRank.FIVE_OF_A_KIND:
            name += " (%s)" % _rank_to_string(primary_value)
        return name
    
    func _rank_to_string(r: int) -> String:
        if r >= 2 and r <= 10:
            return str(r)
        match r:
            11: return "J"
            12: return "Q"
            13: return "K"
            14: return "A"
            _: return "?"
    
    func to_dict() -> Dictionary:
        return {
            "hand_rank": hand_rank,
            "rank_name": get_rank_name(),
            "primary_value": primary_value,
            "kickers": kickers.duplicate(),
            "description": get_description()
        }

## 主要评估函数：从所有牌中找出最佳5张组合
static func evaluate(cards: Array[Card], hole_cards_to_use: int = 2) -> EvalResult:
    if cards.size() < 5:
        return EvalResult.new()
    
    # 分离王牌和普通牌
    var jokers: Array[Card] = []
    var normal_cards: Array[Card] = []
    for card in cards:
        if card.is_joker():
            jokers.append(card)
        else:
            normal_cards.append(card)
    
    var joker_count = jokers.size()
    
    # 如果没有王牌，使用标准评估
    if joker_count == 0:
        return _evaluate_normal(cards)
    
    # 有王牌：尝试所有可能的王牌赋值，取最佳结果
    return _evaluate_with_jokers(normal_cards, joker_count)

## 标准评估（无王牌）
static func _evaluate_normal(cards: Array[Card]) -> EvalResult:
    var best = EvalResult.new()
    best.hand_rank = 0
    
    # 如果牌数正好是5张，直接评估
    if cards.size() == 5:
        return _evaluate_five_cards(cards)
    
    # 从所有牌中选5张的所有组合
    var indices = range(cards.size())
    var combinations = _get_combinations(indices, 5)
    
    for combo in combinations:
        var five_cards: Array[Card] = []
        for i in combo:
            five_cards.append(cards[i])
        
        var result = _evaluate_five_cards(five_cards)
        if result.compare_to(best) > 0:
            best = result
    
    return best

## 带王牌的评估
static func _evaluate_with_jokers(normal_cards: Array[Card], joker_count: int) -> EvalResult:
    var best = EvalResult.new()
    best.hand_rank = 0
    
    # 王牌可以变成任意牌，尝试所有可能性不现实
    # 优化策略：尝试让王牌变成能组成最好牌型的牌
    
    # 如果普通牌 + 王牌 >= 5张
    var total = normal_cards.size() + joker_count
    if total < 5:
        return best
    
    # 从普通牌中选 (5 - joker_count) 到 5 张的所有组合
    var normal_count = normal_cards.size()
    var min_normal = maxi(0, 5 - joker_count)
    var max_normal = mini(5, normal_count)
    
    for n in range(max_normal, min_normal - 1, -1):
        if n == 0:
            # 全是王牌（5条）
            var five_jokers: Array[Card] = []
            for i in range(5):
                var j = Card.new(Card.Suit.JOKER, Card.Rank.JOKER)
                j.is_face_up = true
                five_jokers.append(j)
            var result = _evaluate_five_cards(five_jokers)
            if result.compare_to(best) > 0:
                best = result
            continue
        
        var combinations = _get_combinations(range(normal_count), n)
        for combo in combinations:
            var selected: Array[Card] = []
            for i in combo:
                selected.append(normal_cards[i])
            
            # 尝试让王牌变成最优的牌
            var result = _find_best_joker_assignment(selected, joker_count)
            if result.compare_to(best) > 0:
                best = result
    
    return best

## 找到王牌的最佳赋值
static func _find_best_joker_assignment(selected_cards: Array[Card], joker_count: int) -> EvalResult:
    var best = EvalResult.new()
    best.hand_rank = 0
    
    # 尝试让王牌变成各种牌
    # 策略：按优先级尝试
    
    # 1. 尝试组成同花顺（让王牌填补同花顺缺口）
    var suits = [Card.Suit.SPADES, Card.Suit.HEARTS, Card.Suit.DIAMONDS, Card.Suit.CLUBS]
    for suit in suits:
        for high in range(14, 4, -1):  # 从A高到低
            var needed = _get_straight_missing_cards(selected_cards, high, suit, joker_count)
            if needed.size() <= joker_count:
                var test_cards = selected_cards.duplicate()
                for i in range(needed.size()):
                    var fake = Card.new(suit, needed[i])
                    fake.is_face_up = true
                    test_cards.append(fake)
                # 添加剩余的王牌（变成最大可能值）
                var remaining = joker_count - needed.size()
                for i in range(remaining):
                    var fake = Card.new(suit, 14)
                    fake.is_face_up = true
                    test_cards.append(fake)
                if test_cards.size() == 5:
                    var result = _evaluate_five_cards(test_cards)
                    if result.compare_to(best) > 0:
                        best = result
    
    # 2. 尝试组成四条/葫芦
    var rank_counts = _count_ranks(selected_cards)
    for rank in range(14, 1, -1):
        var count = rank_counts.get(rank, 0)
        if count + joker_count >= 4:
            # 可以尝试四条
            var test_cards = selected_cards.duplicate()
            var needed = 4 - count
            for i in range(needed):
                var fake = Card.new(Card.Suit.SPADES, rank)
                fake.is_face_up = true
                test_cards.append(fake)
            # 剩余王牌当踢脚
            var remaining = joker_count - needed
            for i in range(remaining):
                var fake = Card.new(Card.Suit.SPADES, 14 - i)
                fake.is_face_up = true
                test_cards.append(fake)
            if test_cards.size() == 5:
                var result = _evaluate_five_cards(test_cards)
                if result.compare_to(best) > 0:
                    best = result
    
    # 3. 尝试组成同花
    for suit in suits:
        var suited = _get_suited_cards(selected_cards, suit)
        if suited.size() + joker_count >= 5:
            var test_cards = suited.duplicate()
            var needed = 5 - suited.size()
            # 王牌变成该花色的最大牌
            for i in range(needed):
                var fake = Card.new(suit, 14 - i)
                fake.is_face_up = true
                test_cards.append(fake)
            if test_cards.size() == 5:
                var result = _evaluate_five_cards(test_cards)
                if result.compare_to(best) > 0:
                    best = result
    
    # 4. 尝试组成顺子
    for high in range(14, 4, -1):
        var needed_ranks = _get_straight_ranks(high)
        var have_count = 0
        for card in selected_cards:
            if card.rank in needed_ranks:
                have_count += 1
        if have_count + joker_count >= 5:
            var test_cards = []
            var used_ranks = []
            for card in selected_cards:
                if card.rank in needed_ranks and not card.rank in used_ranks:
                    test_cards.append(card)
                    used_ranks.append(card.rank)
            var needed = 5 - test_cards.size()
            for i in range(needed):
                for r in needed_ranks:
                    if not r in used_ranks:
                        var fake = Card.new(Card.Suit.SPADES, r)
                        fake.is_face_up = true
                        test_cards.append(fake)
                        used_ranks.append(r)
                        break
            if test_cards.size() == 5:
                var result = _evaluate_five_cards(test_cards)
                if result.compare_to(best) > 0:
                    best = result
    
    # 5. 退而求其次：让王牌变成最大牌增加高牌值
    if best.hand_rank == 0:
        var test_cards = selected_cards.duplicate()
        for i in range(joker_count):
            var fake = Card.new(Card.Suit.SPADES, 14)
            fake.is_face_up = true
            test_cards.append(fake)
        if test_cards.size() == 5:
            best = _evaluate_five_cards(test_cards)
    
    return best

## 获取组成同花顺还缺的牌
static func _get_straight_missing_cards(cards: Array[Card], high: int, suit: int, max_jokers: int) -> Array[int]:
    var straight_ranks = _get_straight_ranks(high)
    var have_ranks = []
    for card in cards:
        if card.suit == suit and card.rank in straight_ranks:
            have_ranks.append(card.rank)
    
    var missing = []
    for r in straight_ranks:
        if not r in have_ranks:
            missing.append(r)
            if missing.size() > max_jokers:
                return []
    return missing

## 获取同花色的牌
static func _get_suited_cards(cards: Array[Card], suit: int) -> Array[Card]:
    var result: Array[Card] = []
    for card in cards:
        if card.suit == suit:
            result.append(card)
    return result

## 获取顺子需要的点数（从 high 往下的连续5张）
static func _get_straight_ranks(high: int) -> Array[int]:
    if high == 5:
        # A-2-3-4-5 特殊顺子
        return [14, 2, 3, 4, 5]
    var result = []
    for i in range(high, high - 5, -1):
        result.append(i)
    return result

## 统计各点数数量
static func _count_ranks(cards: Array[Card]) -> Dictionary:
    var counts = {}
    for card in cards:
        counts[card.rank] = counts.get(card.rank, 0) + 1
    return counts

## 评估5张牌（核心函数）
static func _evaluate_five_cards(cards: Array[Card]) -> EvalResult:
    var result = EvalResult.new()
    result.best_hand = cards.duplicate()
    
    var ranks = []
    var suits = []
    var joker_count = 0
    
    for card in cards:
        if card.is_joker():
            joker_count += 1
        else:
            ranks.append(card.rank)
            suits.append(card.suit)
    
    # 排序（从大到小）
    ranks.sort()
    ranks.reverse()
    
    var rank_counts = _count_ranks(cards)
    
    # 检查五条（仅王牌变体）
    if joker_count > 0:
        var max_count = 0
        for count in rank_counts.values():
            if count > max_count:
                max_count = count
        if max_count + joker_count == 5:
            result.hand_rank = HandRank.FIVE_OF_A_KIND
            result.primary_value = ranks[0] if ranks.size() > 0 else 14
            result.kickers = []
            return result
    
    # 检查同花顺
    var is_flush = _is_flush(cards)
    var is_straight = _is_straight(cards)
    
    if is_flush and is_straight:
        var straight_high = _get_straight_high(cards)
        if straight_high == 14:
            result.hand_rank = HandRank.ROYAL_FLUSH
        else:
            result.hand_rank = HandRank.STRAIGHT_FLUSH
        result.primary_value = straight_high
        return result
    
    # 检查四条
    var four_rank = _get_n_of_a_kind_rank(rank_counts, 4, joker_count)
    if four_rank > 0:
        result.hand_rank = HandRank.FOUR_OF_A_KIND
        result.primary_value = four_rank
        result.kickers = _get_kickers(ranks, [four_rank], 1)
        return result
    
    # 检查葫芦
    var full_house = _get_full_house(rank_counts, joker_count)
    if full_house.size() == 2:
        result.hand_rank = HandRank.FULL_HOUSE
        result.primary_value = full_house[0]  # 三条的点数
        result.kickers = [full_house[1]]       # 对子的点数
        return result
    
    # 检查同花
    if is_flush:
        result.hand_rank = HandRank.FLUSH
        result.primary_value = ranks[0] if ranks.size() > 0 else 14
        result.kickers = ranks.duplicate()
        return result
    
    # 检查顺子
    if is_straight:
        result.hand_rank = HandRank.STRAIGHT
        result.primary_value = _get_straight_high(cards)
        return result
    
    # 检查三条
    var three_rank = _get_n_of_a_kind_rank(rank_counts, 3, joker_count)
    if three_rank > 0:
        result.hand_rank = HandRank.THREE_OF_A_KIND
        result.primary_value = three_rank
        result.kickers = _get_kickers(ranks, [three_rank], 2)
        return result
    
    # 检查两对
    var pairs = _get_pairs(rank_counts, joker_count)
    if pairs.size() >= 2:
        result.hand_rank = HandRank.TWO_PAIR
        result.primary_value = pairs[0]  # 大对子
        result.kickers = [pairs[1]]      # 小对子 + 踢脚
        var remaining_kickers = _get_kickers(ranks, pairs, 1)
        result.kickers.append_array(remaining_kickers)
        return result
    
    # 检查一对
    if pairs.size() == 1:
        result.hand_rank = HandRank.ONE_PAIR
        result.primary_value = pairs[0]
        result.kickers = _get_kickers(ranks, pairs, 3)
        return result
    
    # 高牌
    result.hand_rank = HandRank.HIGH_CARD
    result.primary_value = ranks[0] if ranks.size() > 0 else 14
    result.kickers = ranks.duplicate()
    return result

## 是否为同花
static func _is_flush(cards: Array[Card]) -> bool:
    var suit_counts = {}
    for card in cards:
        if not card.is_joker():
            suit_counts[card.suit] = suit_counts.get(card.suit, 0) + 1
    
    # 王牌可以补任何花色
    var joker_count = 0
    for card in cards:
        if card.is_joker():
            joker_count += 1
    
    for count in suit_counts.values():
        if count + joker_count >= 5:
            return true
    return false

## 是否为顺子
static func _is_straight(cards: Array[Card]) -> bool:
    var ranks = []
    var joker_count = 0
    for card in cards:
        if card.is_joker():
            joker_count += 1
        else:
            ranks.append(card.rank)
    
    if ranks.size() + joker_count < 5:
        return false
    
    # 去重并排序
    var unique_ranks = []
    for r in ranks:
        if not r in unique_ranks:
            unique_ranks.append(r)
    unique_ranks.sort()
    
    # 检查连续序列
    for i in range(unique_ranks.size() - 1, 3, -1):
        var gaps = 0
        for j in range(i, i - 4, -1):
            if j > 0:
                gaps += unique_ranks[j] - unique_ranks[j - 1] - 1
        if gaps <= joker_count:
            return true
    
    # 特殊顺子：A-2-3-4-5
    if unique_ranks.has(14) and unique_ranks.has(2) and unique_ranks.has(3) and unique_ranks.has(4):
        var low_cards = 0
        for r in [14, 2, 3, 4]:
            if r in unique_ranks:
                low_cards += 1
        if unique_ranks.has(5):
            return true
        if low_cards + joker_count >= 5:
            return true
    
    return false

## 获取顺子的最高点数
static func _get_straight_high(cards: Array[Card]) -> int:
    var ranks = []
    var joker_count = 0
    for card in cards:
        if card.is_joker():
            joker_count += 1
        else:
            ranks.append(card.rank)
    
    var unique_ranks = []
    for r in ranks:
        if not r in unique_ranks:
            unique_ranks.append(r)
    unique_ranks.sort()
    unique_ranks.reverse()
    
    # 检查连续序列
    for i in range(unique_ranks.size()):
        if i + 4 - joker_count >= unique_ranks.size():
            break
        var high = unique_ranks[i]
        var consecutive = 1
        for j in range(i + 1, unique_ranks.size()):
            if unique_ranks[j] == high - consecutive + joker_count:
                consecutive += 1
            if consecutive >= 5:
                return high
    
    # A-2-3-4-5 顺子
    if unique_ranks.has(14) and unique_ranks.has(2) and unique_ranks.has(3) and unique_ranks.has(4):
        if unique_ranks.has(5) or joker_count > 0:
            return 5
    
    return unique_ranks[0] if unique_ranks.size() > 0 else 14

## 获取N条（如对子、三条、四条）的点数
static func _get_n_of_a_kind_rank(rank_counts: Dictionary, n: int, jokers: int) -> int:
    # 从高到低检查
    for rank in range(14, 1, -1):
        var count = rank_counts.get(rank, 0)
        if count + jokers >= n:
            return rank
    return 0

## 获取葫芦（三条+对子）
static func _get_full_house(rank_counts: Dictionary, jokers: int) -> Array[int]:
    var three_rank = 0
    var pair_rank = 0
    
    # 找三条
    for rank in range(14, 1, -1):
        var count = rank_counts.get(rank, 0)
        if count + jokers >= 3:
            three_rank = rank
            var used_jokers = maxi(0, 3 - count)
            # 找对子（用剩余王牌）
            for r2 in range(14, 1, -1):
                if r2 == rank:
                    continue
                var c2 = rank_counts.get(r2, 0)
                if c2 + (jokers - used_jokers) >= 2:
                    pair_rank = r2
                    return [three_rank, pair_rank]
            # 用王牌做对子
            if jokers - used_jokers >= 2:
                pair_rank = 14  # 王牌做对子当A
                return [three_rank, pair_rank]
    
    return []

## 获取所有对子
static func _get_pairs(rank_counts: Dictionary, jokers: int) -> Array[int]:
    var pairs = []
    for rank in range(14, 1, -1):
        var count = rank_counts.get(rank, 0)
        if count >= 2:
            pairs.append(rank)
        elif count == 1 and jokers > 0:
            pairs.append(rank)
            jokers -= 1
    return pairs

## 获取踢脚牌
static func _get_kickers(all_ranks: Array[int], used_ranks: Array[int], count: int) -> Array[int]:
    var kickers = []
    for r in all_ranks:
        if not r in used_ranks:
            kickers.append(r)
            if kickers.size() >= count:
                break
    return kickers

## 从n个元素中选k个的所有组合
static func _get_combinations(items: Array, k: int) -> Array:
    var result = []
    if k == 0:
        return [[]]
    if items.size() < k:
        return []
    if k == 1:
        for item in items:
            result.append([item])
        return result
    if k == items.size():
        return [items.duplicate()]
    
    # 使用递归生成组合
    _combine_recursive(items, k, 0, [], result)
    return result

static func _combine_recursive(items: Array, k: int, start: int, current: Array, result: Array) -> void:
    if current.size() == k:
        result.append(current.duplicate())
        return
    
    for i in range(start, items.size()):
        current.append(items[i])
        _combine_recursive(items, k, i + 1, current, result)
        current.pop_back()

## 比较两手牌（用于比大小）
## @return: 1 if hand1 wins, -1 if hand2 wins, 0 if tie
static func compare_hands(hand1_cards: Array[Card], hand2_cards: Array[Card]) -> int:
    var eval1 = evaluate(hand1_cards)
    var eval2 = evaluate(hand2_cards)
    return eval1.compare_to(eval2)

## 从多个玩家的牌中找出赢家
## @param player_hands: Dictionary {player_id: Array[Card]}
## @return: Array[int] — 赢家ID列表（可能有多个平手）
static func find_winners(player_hands: Dictionary) -> Array[int]:
    if player_hands.is_empty():
        return []
    
    var best_result = null
    var winners = []
    
    for player_id in player_hands.keys():
        var cards = player_hands[player_id]
        var result = evaluate(cards)
        
        if best_result == null or result.compare_to(best_result) > 0:
            best_result = result
            winners = [player_id]
        elif result.compare_to(best_result) == 0:
            winners.append(player_id)
    
    return winners

```

---

## 📄 scripts/rule_variants.gd (238行)

```gd
## RuleVariants.gd
## 规则变体系统 — 定义和管理所有游戏变体

class_name RuleVariants
extends RefCounted

## 变体枚举
enum Variant {
    STANDARD,        # 标准版
    SIX_CARDS,       # 六张底牌
    ONE_EXPOSED,     # 一明一暗
    CARD_SWAP,       # 换牌权
    DOUBLE_RIVER,    # 最后多翻一张
    JOKER_WILD,      # 王牌入侵
    SHOWDOWN_FORCE   # 强制亮牌
}

## 变体信息
const VARIANT_INFO = {
    Variant.STANDARD: {
        "name": "标准版",
        "icon": "🃏",
        "description": "标准德州扑克。2张底牌，5张公共牌。"
    },
    Variant.SIX_CARDS: {
        "name": "六张底牌",
        "icon": "🎴",
        "description": "每人发6张底牌，从中选2张使用。"
    },
    Variant.ONE_EXPOSED: {
        "name": "一明一暗",
        "icon": "👁️",
        "description": "每人2张底牌，第1张所有人可见。"
    },
    Variant.CARD_SWAP: {
        "name": "换牌权",
        "icon": "🔄",
        "description": "发完底牌后，每人可弃1张换1张新牌。"
    },
    Variant.DOUBLE_RIVER: {
        "name": "最后多翻一张",
        "icon": "🌊",
        "description": "河牌发2张，公共牌共6张选5张。"
    },
    Variant.JOKER_WILD: {
        "name": "王牌入侵",
        "icon": "🃤",
        "description": "牌堆混入2张万能牌，可当任意牌。"
    },
    Variant.SHOWDOWN_FORCE: {
        "name": "强制亮牌",
        "icon": "🎭",
        "description": "最后所有人底牌强制公开亮出。"
    }
}

## 随机变体池（排除标准版）
const RANDOM_VARIANT_POOL = [
    Variant.SIX_CARDS,
    Variant.ONE_EXPOSED,
    Variant.CARD_SWAP,
    Variant.DOUBLE_RIVER,
    Variant.JOKER_WILD,
    Variant.SHOWDOWN_FORCE
]

## 当前局使用的变体
var current_variant: int = Variant.STANDARD

## 随机数生成器
var rng: RandomNumberGenerator

func _init():
    rng = RandomNumberGenerator.new()
    rng.randomize()

## 获取变体名称
static func get_variant_name(variant: int) -> String:
    var info = VARIANT_INFO.get(variant, {})
    return info.get("name", "未知")

## 获取变体图标
static func get_variant_icon(variant: int) -> String:
    var info = VARIANT_INFO.get(variant, {})
    return info.get("icon", "❓")

## 获取变体描述
static func get_variant_description(variant: int) -> String:
    var info = VARIANT_INFO.get(variant, {})
    return info.get("description", "")

## 获取完整显示文本
static func get_variant_display(variant: int) -> String:
    return "%s %s" % [get_variant_icon(variant), get_variant_name(variant)]

## 随机选择一个变体
func pick_random() -> int:
    var idx = rng.randi_range(0, RANDOM_VARIANT_POOL.size() - 1)
    current_variant = RANDOM_VARIANT_POOL[idx]
    return current_variant

## 设置变体
func set_variant(variant: int) -> void:
    current_variant = variant

## 是否为标准版
func is_standard() -> bool:
    return current_variant == Variant.STANDARD

## 根据当前变体修改牌堆
func modify_deck(deck: Deck) -> void:
    match current_variant:
        Variant.JOKER_WILD:
            deck.add_jokers(2)
        _:
            deck.remove_jokers()

## 根据当前变体发底牌
func deal_hole_cards(deck: Deck, player: PokerPlayer) -> void:
    match current_variant:
        Variant.SIX_CARDS:
            # 发6张底牌
            player.hole_cards = deck.draw_multiple(6, true)
            player.status = PokerPlayer.Status.ACTIVE
        Variant.ONE_EXPOSED:
            # 发2张，第1张翻开（明牌）
            var cards = deck.draw_multiple(2)
            if cards.size() >= 1:
                cards[0].is_face_up = true  # 明牌
            if cards.size() >= 2:
                cards[1].is_face_up = false  # 暗牌
            player.hole_cards = cards
        _:
            # 标准2张，都暗置
            player.hole_cards = deck.draw_multiple(2)

## 是否启用换牌阶段
func has_swap_phase() -> bool:
    return current_variant == Variant.CARD_SWAP

## 换牌（换牌权变体）
func execute_swap(deck: Deck, player: PokerPlayer, card_index: int) -> Card:
    if current_variant != Variant.CARD_SWAP:
        return null
    if player.has_used_swap:
        return null
    if card_index < 0 or card_index >= player.hole_cards.size():
        return null
    
    # 弃掉选中的牌
    var old_card = player.hole_cards[card_index]
    deck.discard(old_card)
    
    # 抽新牌
    var new_card = deck.draw(true)
    player.hole_cards[card_index] = new_card
    player.has_used_swap = true
    
    return new_card

## 获取公共牌数量（正常5张，双河牌变体6张）
func get_community_card_count() -> int:
    match current_variant:
        Variant.DOUBLE_RIVER:
            return 6
        _:
            return 5

## 发公共牌
func deal_community_cards(deck: Deck, existing: Array[Card]) -> Dictionary:
    # 返回需要发出的各轮公共牌
    var to_deal = get_community_card_count()
    var remaining = to_deal - existing.size()
    
    var result = {
        "flop": [],
        "turn": [],
        "river": []
    }
    
    if existing.size() == 0 and remaining >= 3:
        # 发翻牌（3张）
        result["flop"] = deck.draw_multiple(3, true)
        remaining -= 3
    
    if existing.size() <= 3 and remaining >= 1:
        # 发转牌（1张）
        result["turn"] = deck.draw_multiple(1, true)
        remaining -= 1
    
    if remaining >= 1:
        # 发河牌（1张或2张）
        var river_count = 1
        if current_variant == Variant.DOUBLE_RIVER:
            river_count = 2
        river_count = mini(river_count, remaining)
        result["river"] = deck.draw_multiple(river_count, true)
    
    return result

## 是否强制亮牌
func force_showdown() -> bool:
    return current_variant == Variant.SHOWDOWN_FORCE

## 参与比牌的底牌数量（六张底牌变体需要从6张中选2张）
func get_hole_card_count_for_showdown() -> int:
    match current_variant:
        Variant.SIX_CARDS:
            return 6
        _:
            return 2

## 获取所有可用变体的信息列表（用于UI显示）
static func get_all_variants_info() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for v in VARIANT_INFO.keys():
        var info = VARIANT_INFO[v].duplicate()
        info["id"] = v
        result.append(info)
    return result

## 获取随机变体池的信息列表
static func get_random_pool_info() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for v in RANDOM_VARIANT_POOL:
        var info = VARIANT_INFO[v].duplicate()
        info["id"] = v
        result.append(info)
    return result

## 序列化
func to_dict() -> Dictionary:
    return {"current_variant": current_variant}

## 反序列化
func from_dict(d: Dictionary) -> void:
    current_variant = d.get("current_variant", Variant.STANDARD)

```

---

## 📄 scripts/loan_system.gd (224行)

```gd
## LoanSystem.gd
## 借款系统 — 管理玩家之间的债务

class_name LoanSystem
extends RefCounted

## 单笔借款记录
class Loan extends RefCounted:
    var id: int                     # 唯一ID
    var lender_id: int              # 出借人ID
    var borrower_id: int            # 借款人ID
    var principal: int              # 本金
    var interest: int               # 利息
    var total_due: int              # 应还总额
    var due_in_rounds: int          # 剩余回合数
    var original_due_rounds: int    # 原始期限（用于显示）
    var is_repaid: bool = false
    var created_at_round: int       # 第几局创建的
    
    func _init(p_id: int, p_lender: int, p_borrower: int, p_amount: int, p_round: int):
        id = p_id
        lender_id = p_lender
        borrower_id = p_borrower
        principal = p_amount
        interest = int(p_amount * 0.1)  # 10% 利息
        total_due = principal + interest
        due_in_rounds = 5
        original_due_rounds = 5
        created_at_round = p_round
    
    func get_display_text() -> String:
        return "借款 #%d: %d → %d | 应还: %d | %d回合后到期" % [
            id, principal, total_due, due_in_rounds
        ]
    
    func to_dict() -> Dictionary:
        return {
            "id": id,
            "lender_id": lender_id,
            "borrower_id": borrower_id,
            "principal": principal,
            "interest": interest,
            "total_due": total_due,
            "due_in_rounds": due_in_rounds,
            "is_repaid": is_repaid,
            "created_at_round": created_at_round
        }
    
    static func from_dict(d: Dictionary) -> Loan:
        var loan = Loan.new(
            d.get("id", 0),
            d.get("lender_id", 0),
            d.get("borrower_id", 0),
            d.get("principal", 0),
            d.get("created_at_round", 0)
        )
        loan.interest = d.get("interest", 0)
        loan.total_due = d.get("total_due", 0)
        loan.due_in_rounds = d.get("due_in_rounds", 5)
        loan.is_repaid = d.get("is_repaid", false)
        return loan

## 所有活跃借款
var active_loans: Array[Loan] = []

## 历史记录（已还清或违约）
var history: Array[Loan] = []

## 自增ID
var next_loan_id: int = 1

## 当前局数（用于计算到期）
var current_round: int = 0

## 创建借款
## @return: Dictionary {success: bool, message: String, loan: Loan}
func create_loan(lender_id: int, borrower_id: int, amount: int) -> Dictionary:
    # 验证金额
    if amount < 50:
        return {"success": false, "message": "最低借款金额为 50", "loan": null}
    if amount > 500:
        return {"success": false, "message": "最高借款金额为 500", "loan": null}
    if amount % 50 != 0:
        return {"success": false, "message": "借款金额必须是 50 的倍数", "loan": null}
    if lender_id == borrower_id:
        return {"success": false, "message": "不能向自己借款", "loan": null}
    
    var loan = Loan.new(next_loan_id, lender_id, borrower_id, amount, current_round)
    next_loan_id += 1
    active_loans.append(loan)
    
    return {
        "success": true,
        "message": "借款 #%d 成立: %d (+%d 利息 = %d 应还)" % [loan.id, loan.principal, loan.interest, loan.total_due],
        "loan": loan
    }

## 手动还款（玩家主动提前还款）
## @return: Dictionary {success: bool, message: String}
func repay_loan(loan_id: int, borrower_chips: int) -> Dictionary:
    var loan = get_loan(loan_id)
    if not loan:
        return {"success": false, "message": "借款不存在"}
    if loan.is_repaid:
        return {"success": false, "message": "借款已还清"}
    
    if borrower_chips < loan.total_due:
        return {"success": false, "message": "筹码不足，需要 %d" % loan.total_due}
    
    loan.is_repaid = true
    active_loans.erase(loan)
    history.append(loan)
    
    return {
        "success": true,
        "message": "借款 #%d 已还清，偿还 %d" % [loan.id, loan.total_due]
    }

## 一局结束，处理到期借款
## @return: Array[Dictionary] — 每笔到期借款的处理结果
func process_end_of_round() -> Array[Dictionary]:
    current_round += 1
    var results: Array[Dictionary] = []
    var loans_to_process = active_loans.duplicate()
    
    for loan in loans_to_process:
        loan.due_in_rounds -= 1
        
        if loan.due_in_rounds <= 0:
            # 到期，强制扣款
            var result = {
                "loan_id": loan.id,
                "borrower_id": loan.borrower_id,
                "lender_id": loan.lender_id,
                "amount": loan.total_due,
                "repaid": false,
                "bankrupt": false,
                "message": ""
            }
            
            loan.is_repaid = true
            active_loans.erase(loan)
            history.append(loan)
            
            result["repaid"] = true
            result["message"] = "借款 #%d 到期，自动扣除 %d" % [loan.id, loan.total_due]
            results.append(result)
    
    return results

## 获取指定ID的借款
func get_loan(loan_id: int) -> Loan:
    for loan in active_loans:
        if loan.id == loan_id:
            return loan
    return null

## 获取某人的所有借款（作为借款人）
func get_borrower_loans(player_id: int) -> Array[Loan]:
    var result: Array[Loan] = []
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            result.append(loan)
    return result

## 获取某人的所有出借（作为出借人）
func get_lender_loans(player_id: int) -> Array[Loan]:
    var result: Array[Loan] = []
    for loan in active_loans:
        if loan.lender_id == player_id and not loan.is_repaid:
            result.append(loan)
    return result

## 计算某人当前总债务
func get_total_debt(player_id: int) -> int:
    var total = 0
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            total += loan.total_due
    return total

## 计算某人当前总债权
func get_total_credit(player_id: int) -> int:
    var total = 0
    for loan in active_loans:
        if loan.lender_id == player_id and not loan.is_repaid:
            total += loan.total_due
    return total

## 获取某人净额（债权 - 债务）
func get_net_position(player_id: int) -> int:
    return get_total_credit(player_id) - get_total_debt(player_id)

## 某人是否即将破产（有到期债务且筹码不足）
func is_about_to_bankrupt(player_id: int, chips: int) -> bool:
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            if loan.due_in_rounds <= 1 and chips < loan.total_due:
                return true
    return false

## 序列化
func to_dict() -> Dictionary:
    var active_dicts = []
    for loan in active_loans:
        active_dicts.append(loan.to_dict())
    var history_dicts = []
    for loan in history:
        history_dicts.append(loan.to_dict())
    
    return {
        "active_loans": active_dicts,
        "history": history_dicts,
        "next_loan_id": next_loan_id,
        "current_round": current_round
    }

## 重置
func reset() -> void:
    active_loans.clear()
    history.clear()
    next_loan_id = 1
    current_round = 0

```

---

## 📄 scripts/poker_game.gd (782行)

```gd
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

```

---

## 📄 scripts/ai_controller.gd (631行)

```gd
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

```

---

## 📄 autoload/GameState.gd (91行)

```gd
## GameState.gd
## 全局游戏状态管理 — AutoLoad

extends Node

## 当前游戏实例
var current_game: PokerGame = null

## 玩家信息
var my_player_id: int = -1
var my_player_name: String = ""
var is_host: bool = false

## 房间信息
var room_code: String = ""
var max_players: int = 4

## 游戏设置
var sound_enabled: bool = true
var music_enabled: bool = true

## 单人模式
var is_single_player: bool = false
var ai_player_ids: Array[int] = []

## 主题设置
var bg_theme: int = 0      # 0=经典绿 1=深色 2=赌场
var card_theme: int = 0     # 0=蓝 1=红 2=金
var chip_theme: int = 0     # 0=经典 1=现代

## 回调
var on_game_created: Callable
var on_player_joined: Callable
var on_player_left: Callable

func _ready():
    pass

## 创建新游戏
func create_game(player_name: String) -> PokerGame:
    is_host = true
    my_player_name = player_name
    my_player_id = 1  # 主机是1号
    
    current_game = PokerGame.new()
    current_game.add_player(my_player_id, my_player_name)
    
    # 生成房间码
    room_code = _generate_room_code()
    
    if on_game_created.is_valid():
        on_game_created.call()
    
    return current_game

## 加入游戏
func join_game(p_name: String, code: String) -> PokerGame:
    is_host = false
    my_player_name = p_name
    room_code = code
    
    current_game = PokerGame.new()
    # 玩家ID由主机分配，这里先用临时ID
    my_player_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 2
    
    return current_game

## 获取本地玩家
func get_my_player() -> PokerPlayer:
    if current_game:
        return current_game.get_player(my_player_id)
    return null

## 生成6位房间码
func _generate_room_code() -> String:
    var chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    var code = ""
    for i in range(6):
        code += chars[randi() % chars.length()]
    return code

## 重置
func reset() -> void:
    current_game = null
    my_player_id = -1
    my_player_name = ""
    is_host = false
    room_code = ""
    is_single_player = false
    ai_player_ids.clear()

```

---

## 📄 autoload/NetworkManager.gd (241行)

```gd
## NetworkManager.gd
## 网络管理器 — AutoLoad，管理多人联机

extends Node

const DEFAULT_PORT = 7777
const MAX_CLIENTS = 3  # 主机 + 3客户端 = 4人

enum ConnectionState {
    DISCONNECTED,
    HOSTING,
    CONNECTING,
    CONNECTED
}

var state: int = ConnectionState.DISCONNECTED
var peer: ENetMultiplayerPeer = null

## 信号
signal player_connected(id: int)
signal player_disconnected(id: int)
signal connection_failed
signal connection_succeeded
signal server_disconnected

## RPC 消息类型
enum MsgType {
    JOIN_REQUEST,
    JOIN_ACCEPTED,
    GAME_STATE,
    PLAYER_ACTION,
    CHAT_MESSAGE,
    LOAN_REQUEST,
    LOAN_RESPONSE,
    VARIANT_SELECT,
    DECISION_MADE,
    START_GAME,
    PLAYER_READY
}

func _ready():
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

## 创建主机
func create_host(port: int = DEFAULT_PORT) -> bool:
    peer = ENetMultiplayerPeer.new()
    var err = peer.create_server(port, MAX_CLIENTS)
    if err != OK:
        push_error("创建服务器失败: %d" % err)
        return false
    
    multiplayer.set_multiplayer_peer(peer)
    state = ConnectionState.HOSTING
    return true

## 加入主机
func join_host(address: String, port: int = DEFAULT_PORT) -> bool:
    peer = ENetMultiplayerPeer.new()
    var err = peer.create_client(address, port)
    if err != OK:
        push_error("连接服务器失败: %d" % err)
        return false
    
    multiplayer.set_multiplayer_peer(peer)
    state = ConnectionState.CONNECTING
    return true

## 关闭连接
func close_connection() -> void:
    if peer:
        peer.close()
        peer = null
    multiplayer.set_multiplayer_peer(null)
    state = ConnectionState.DISCONNECTED

## 获取本地peer ID
func get_my_id() -> int:
    return multiplayer.get_unique_id()

## 是否为主机
func is_host() -> bool:
    return multiplayer.is_server()

## 获取所有连接的peer ID
func get_peer_ids() -> Array[int]:
    var ids: Array[int] = [1]  # 主机
    if peer:
        for id in peer.get_peers():
            ids.append(id)
    return ids

## 获取连接玩家数
func get_player_count() -> int:
    if not peer:
        return 0
    return peer.get_peers().size() + 1  # +1 for host

## === RPC 函数 ===

## 广播游戏状态（仅主机调用）
@rpc("authority", "call_remote", "reliable")
func sync_game_state(state_data: Dictionary) -> void:
    # 客户端接收游戏状态
    if not is_host():
        _apply_game_state(state_data)

## 发送玩家操作
@rpc("authority", "call_remote", "reliable")
func send_player_action(action: String, amount: int) -> void:
    var sender_id = multiplayer.get_remote_sender_id()
    if sender_id == 0:
        sender_id = get_my_id()
    
    if is_host() and GameState.current_game:
        var result = GameState.current_game.make_decision(sender_id, action, amount)
        # 广播结果
        broadcast_action_result(sender_id, action, amount, result)

## 广播操作结果（仅主机）
@rpc("authority", "call_remote", "reliable")
func broadcast_action_result(player_id: int, action: String, amount: int, result: Dictionary) -> void:
    pass  # 客户端实现

## 发送聊天消息
@rpc("authority", "call_remote", "reliable")
func send_chat_message(message: String) -> void:
    var sender_id = multiplayer.get_remote_sender_id()
    if sender_id == 0:
        sender_id = get_my_id()
    
    var sender_name = ""
    if GameState.current_game:
        var player = GameState.current_game.get_player(sender_id)
        if player:
            sender_name = player.name
    
    # 广播给所有人
    receive_chat_message.rpc(sender_name, message)

## 接收聊天消息
@rpc("authority", "call_remote", "reliable")
func receive_chat_message(sender_name: String, message: String) -> void:
    ChatManager.add_message(sender_name, message)

## 发送借款请求
@rpc("authority", "call_remote", "reliable")
func send_loan_request(lender_id: int, amount: int) -> void:
    var borrower_id = multiplayer.get_remote_sender_id()
    if borrower_id == 0:
        borrower_id = get_my_id()
    
    if is_host() and GameState.current_game:
        var result = GameState.current_game.loan_system.create_loan(lender_id, borrower_id, amount)
        receive_loan_response.rpc(result)

## 接收借款响应
@rpc("authority", "call_remote", "reliable")
func receive_loan_response(result: Dictionary) -> void:
    pass  # UI层处理

## 选择变体（大盲注玩家调用）
@rpc("authority", "call_remote", "reliable")
func select_variant(use_random: bool) -> void:
    if is_host() and GameState.current_game:
        GameState.current_game.select_variant(use_random)
        # 广播变体选择
        notify_variant_selected.rpc(GameState.current_game.rule_variants.current_variant)

## 通知变体已选择
@rpc("authority", "call_remote", "reliable")
func notify_variant_selected(variant: int) -> void:
    GameState.current_game.rule_variants.set_variant(variant)

## 开始游戏（主机调用）
@rpc("authority", "call_remote", "reliable")
func start_game() -> void:
    if is_host() and GameState.current_game:
        GameState.current_game.start_game()

## === 事件回调 ===

func _on_peer_connected(id: int) -> void:
    player_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
    player_disconnected.emit(id)
    # 从游戏中移除
    if is_host() and GameState.current_game:
        GameState.current_game.remove_player(id)

func _on_connected() -> void:
    state = ConnectionState.CONNECTED
    connection_succeeded.emit()

func _on_connection_failed() -> void:
    state = ConnectionState.DISCONNECTED
    connection_failed.emit()

func _on_server_disconnected() -> void:
    state = ConnectionState.DISCONNECTED
    server_disconnected.emit()

## === 辅助函数 ===

func _apply_game_state(state_data: Dictionary) -> void:
    if not GameState.current_game:
        return
    
    # 更新玩家状态
    var players_data = state_data.get("players", [])
    for pd in players_data:
        var player = GameState.current_game.get_player(pd["id"])
        if not player:
            player = GameState.current_game.add_player(pd["id"], pd["name"])
        player.chips = pd.get("chips", 0)
        player.status = pd.get("status", 0)
        player.current_bet = pd.get("current_bet", 0)
    
    # 更新公共牌
    var cc_data = state_data.get("community_cards", [])
    GameState.current_game.community_cards.clear()
    for cd in cc_data:
        GameState.current_game.community_cards.append(Card.from_dict(cd))
    
    # 更新底池和盲注
    GameState.current_game.pot = state_data.get("pot", 0)
    GameState.current_game.current_bet = state_data.get("current_bet", 0)
    GameState.current_game.current_blind_level = state_data.get("blind_level", 0)

## 广播游戏状态给所有客户端（主机定期调用）
func broadcast_game_state() -> void:
    if not is_host() or not GameState.current_game:
        return
    
    var state_data = GameState.current_game.to_dict()
    sync_game_state.rpc(state_data)

```

---

## 📄 autoload/ChatManager.gd (54行)

```gd
## ChatManager.gd
## 聊天管理器 — AutoLoad

extends Node

const MAX_MESSAGES = 100

var messages: Array[Dictionary] = []
var on_message_added: Callable

## 添加消息
func add_message(sender: String, text: String, is_system: bool = false) -> void:
    var msg = {
        "sender": sender,
        "text": text,
        "is_system": is_system,
        "time": Time.get_time_string_from_system()
    }
    messages.append(msg)
    
    # 限制消息数量
    if messages.size() > MAX_MESSAGES:
        messages.pop_front()
    
    if on_message_added.is_valid():
        on_message_added.call(msg)

## 添加系统消息
func add_system_message(text: String) -> void:
    add_message("系统", text, true)

## 发送消息（本地玩家）
func send_message(text: String) -> void:
    if text.strip_edges().is_empty():
        return
    
    var my_name = GameState.my_player_name
    
    # 本地显示
    add_message(my_name, text)
    
    # 通过网络发送
    if NetworkManager.state != NetworkManager.ConnectionState.DISCONNECTED:
        NetworkManager.send_chat_message.rpc(text)

## 清空
func clear() -> void:
    messages.clear()

## 获取最近的N条消息
func get_recent(count: int = 20) -> Array[Dictionary]:
    var start = maxi(0, messages.size() - count)
    return messages.slice(start)

```

---

## 📄 scenes/main.gd (128行)

```gd
## Main.gd
## 主场景 — 管理画面切换和游戏流程

extends Control

## 画面枚举
enum Screen {
    MAIN_MENU,
    LOBBY,
    GAME_TABLE,
    GAME_OVER
}

var current_screen: int = Screen.MAIN_MENU

## 子画面节点
var main_menu: Control = null
var lobby: Control = null
var game_table: Control = null

## 颜色主题
const COLOR_BG = Color("#1a1a2e")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_TEXT = Color("#ffffff")
const COLOR_CARD_BG = Color("#ffffff")
const COLOR_TABLE = Color("#1a5c3a")

func _ready():
    # 设置全屏背景
    self.anchor_right = 1
    self.anchor_bottom = 1
    
    var bg = ColorRect.new()
    bg.name = "Background"
    bg.color = COLOR_BG
    bg.anchor_right = 1
    bg.anchor_bottom = 1
    add_child(bg)
    bg.z_index = -1
    
    # 创建主菜单
    show_main_menu()
    
    # 连接网络事件
    NetworkManager.player_connected.connect(_on_player_connected)
    NetworkManager.player_disconnected.connect(_on_player_disconnected)
    NetworkManager.connection_succeeded.connect(_on_connection_success)
    NetworkManager.connection_failed.connect(_on_connection_failed)
    NetworkManager.server_disconnected.connect(_on_server_disconnected)

## 显示主菜单
func show_main_menu() -> void:
    _clear_screens()
    current_screen = Screen.MAIN_MENU
    
    main_menu = preload("res://scenes/ui/main_menu.gd").new()
    main_menu.name = "MainMenu"
    main_menu.main = self
    add_child(main_menu)

## 显示大厅
func show_lobby() -> void:
    _clear_screens()
    current_screen = Screen.LOBBY
    
    lobby = preload("res://scenes/ui/lobby.gd").new()
    lobby.name = "Lobby"
    lobby.main = self
    add_child(lobby)

## 显示游戏桌
func show_game_table() -> void:
    _clear_screens()
    current_screen = Screen.GAME_TABLE
    
    game_table = preload("res://scenes/ui/game_table.gd").new()
    game_table.name = "GameTable"
    game_table.main = self
    add_child(game_table)

## 清除所有画面
func _clear_screens() -> void:
    if main_menu and is_instance_valid(main_menu):
        main_menu.queue_free()
        main_menu = null
    if lobby and is_instance_valid(lobby):
        lobby.queue_free()
        lobby = null
    if game_table and is_instance_valid(game_table):
        game_table.queue_free()
        game_table = null

## === 网络事件处理 ===

func _on_player_connected(id: int) -> void:
    if NetworkManager.is_host():
        # 新玩家加入，发送当前游戏状态
        if GameState.current_game:
            var player = GameState.current_game.get_player(id)
            if not player:
                # 请求玩家信息
                pass

func _on_player_disconnected(id: int) -> void:
    ChatManager.add_system_message("玩家 %d 离开了" % id)

func _on_connection_success() -> void:
    ChatManager.add_system_message("连接成功！")
    show_lobby()

func _on_connection_failed() -> void:
    ChatManager.add_system_message("连接失败")
    show_main_menu()

func _on_server_disconnected() -> void:
    ChatManager.add_system_message("与服务器断开连接")
    GameState.reset()
    show_main_menu()

func _process(delta: float) -> void:
    # 更新游戏逻辑
    if GameState.current_game:
        GameState.current_game.update(delta)
    
    # 主机定期同步状态
    if NetworkManager.is_host():
        NetworkManager.broadcast_game_state()

```

---

## 📄 scenes/ui/main_menu.gd (229行)

```gd
## MainMenu.gd — 主菜单：单人/创建/加入/主题
extends Control

var main: Control = null

const COLOR_BG = Color("#1a1a2e")
const COLOR_ACCENT = Color("#f1c40f")
const COLOR_TEXT = Color("#ffffff")
const COLOR_PANEL = Color("#16213e")
const COLOR_BUTTON = Color("#e94560")
const COLOR_BUTTON_HOVER = Color("#ff6b81")

var name_input: LineEdit = null
var room_code_input: LineEdit = null
var server_ip_input: LineEdit = null
var info_panel: Control = null

const THEME_NAMES = ["经典绿", "深色底", "赌场桌"]

func _ready():
    anchor_right = 1; anchor_bottom = 1

    var title = Label.new()
    title.text = "🃏 极速德州"
    title.add_theme_font_size_override("font_size", 48)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5; title.anchor_right = 0.5; title.anchor_top = 0.06
    title.offset_left = -150; title.offset_right = 150
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)

    var subtitle = Label.new()
    subtitle.text = "Blitz Hold'em — 3-4人快速德州扑克"
    subtitle.add_theme_font_size_override("font_size", 16)
    subtitle.add_theme_color_override("font_color", Color("#aaaaaa"))
    subtitle.anchor_left = 0.5; subtitle.anchor_right = 0.5; subtitle.anchor_top = 0.14
    subtitle.offset_left = -200; subtitle.offset_right = 200
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(subtitle)

    # Name input
    name_input = LineEdit.new()
    name_input.placeholder_text = "输入你的名字..."
    name_input.add_theme_font_size_override("font_size", 20)
    name_input.add_theme_color_override("font_color", COLOR_TEXT)
    name_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    name_input.anchor_left = 0.5; name_input.anchor_right = 0.5; name_input.anchor_top = 0.22
    name_input.offset_left = -150; name_input.offset_right = 150; name_input.offset_bottom = 40
    name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(name_input)

    # Buttons
    var solo_btn = _create_btn("🤖 单人模式 (vs AI)", 0.30)
    solo_btn.pressed.connect(_on_single_player); add_child(solo_btn)

    var create_btn = _create_btn("创建房间", 0.38)
    create_btn.pressed.connect(_on_create_room); add_child(create_btn)

    # Server IP
    server_ip_input = LineEdit.new()
    server_ip_input.placeholder_text = "服务器地址..."
    server_ip_input.add_theme_font_size_override("font_size", 16)
    server_ip_input.add_theme_color_override("font_color", COLOR_TEXT)
    server_ip_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    server_ip_input.anchor_left = 0.5; server_ip_input.anchor_right = 0.5; server_ip_input.anchor_top = 0.46
    server_ip_input.offset_left = -140; server_ip_input.offset_right = 80; server_ip_input.offset_bottom = 36
    server_ip_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(server_ip_input)

    # Room code
    room_code_input = LineEdit.new()
    room_code_input.placeholder_text = "输入6位房间码..."
    room_code_input.add_theme_font_size_override("font_size", 16)
    room_code_input.add_theme_color_override("font_color", COLOR_TEXT)
    room_code_input.add_theme_color_override("font_placeholder_color", Color("#888888"))
    room_code_input.anchor_left = 0.5; room_code_input.anchor_right = 0.5; room_code_input.anchor_top = 0.52
    room_code_input.offset_left = -120; room_code_input.offset_right = 80; room_code_input.offset_bottom = 36
    room_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(room_code_input)

    var join_btn = _create_btn("加入房间", 0.58)
    join_btn.pressed.connect(_on_join_room); add_child(join_btn)

    var rules_btn = _create_btn("游戏规则", 0.66)
    rules_btn.pressed.connect(_on_show_rules); add_child(rules_btn)

    # Theme toggle
    var theme_label = Label.new()
    theme_label.name = "ThemeLabel"
    theme_label.text = "主题: " + THEME_NAMES[GameState.bg_theme]
    theme_label.add_theme_font_size_override("font_size", 14)
    theme_label.add_theme_color_override("font_color", Color("#aaaaaa"))
    theme_label.anchor_left = 0.5; theme_label.anchor_right = 0.5; theme_label.anchor_top = 0.74
    theme_label.offset_left = -80; theme_label.offset_right = 80
    theme_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(theme_label)

    var theme_btn = _create_small_btn("🔄 切换主题", 0.78)
    theme_btn.pressed.connect(func():
        GameState.bg_theme = (GameState.bg_theme + 1) % 3
        theme_label.text = "主题: " + THEME_NAMES[GameState.bg_theme]
    )
    add_child(theme_btn)

    # Version
    var version = Label.new()
    version.text = "v1.0 | Summer Engine"
    version.add_theme_font_size_override("font_size", 12)
    version.add_theme_color_override("font_color", Color("#555555"))
    version.anchor_left = 0.5; version.anchor_right = 0.5; version.anchor_top = 0.95
    version.offset_left = -60; version.offset_right = 60
    version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(version)

func _create_btn(text: String, top: float) -> Button:
    var btn = Button.new()
    btn.text = text
    btn.add_theme_font_size_override("font_size", 20)
    btn.add_theme_color_override("font_color", COLOR_TEXT)
    btn.anchor_left = 0.5; btn.anchor_right = 0.5; btn.anchor_top = top
    btn.offset_left = -110; btn.offset_right = 110; btn.offset_bottom = 42
    var s = StyleBoxFlat.new(); s.bg_color = COLOR_BUTTON
    s.corner_radius_top_left = 8; s.corner_radius_top_right = 8
    s.corner_radius_bottom_left = 8; s.corner_radius_bottom_right = 8
    btn.add_theme_stylebox_override("normal", s)
    var h = s.duplicate(); h.bg_color = COLOR_BUTTON_HOVER
    btn.add_theme_stylebox_override("hover", h)
    return btn

func _create_small_btn(text: String, top: float) -> Button:
    var btn = Button.new()
    btn.text = text
    btn.add_theme_font_size_override("font_size", 15)
    btn.add_theme_color_override("font_color", COLOR_TEXT)
    btn.anchor_left = 0.5; btn.anchor_right = 0.5; btn.anchor_top = top
    btn.offset_left = -80; btn.offset_right = 80; btn.offset_bottom = 35
    var s = StyleBoxFlat.new(); s.bg_color = Color("#333366")
    s.corner_radius_top_left = 6; s.corner_radius_top_right = 6
    s.corner_radius_bottom_left = 6; s.corner_radius_bottom_right = 6
    btn.add_theme_stylebox_override("normal", s)
    var h = s.duplicate(); h.bg_color = Color("#444488")
    btn.add_theme_stylebox_override("hover", h)
    return btn

func _on_single_player() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家"
    GameState.create_game(player_name)
    GameState.is_single_player = true
    var ai_names = ["机器人小明", "机器人小红", "机器人老张"]
    for i in range(3):
        var ai_id = 10 + i
        GameState.current_game.add_player(ai_id, ai_names[i])
        GameState.ai_player_ids.append(ai_id)
    ChatManager.add_system_message("单人模式启动！你 vs 3个AI")
    main.show_game_table()

func _on_create_room() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家" + str(randi() % 1000)
    if NetworkManager.create_host():
        GameState.create_game(player_name)
        ChatManager.add_system_message("房间已创建！房间码: " + GameState.room_code)
        main.show_lobby()
    else:
        _show_error("创建房间失败")

func _on_join_room() -> void:
    var player_name = name_input.text.strip_edges()
    if player_name.is_empty(): player_name = "玩家" + str(randi() % 1000)
    var address = server_ip_input.text.strip_edges()
    if address.is_empty(): address = "127.0.0.1"
    if NetworkManager.join_host(address):
        GameState.join_game(player_name, room_code_input.text.strip_edges().to_upper())
        ChatManager.add_system_message("正在连接 %s ..." % address)
    else:
        _show_error("连接失败")

func _on_show_rules() -> void:
    if info_panel: info_panel.queue_free(); info_panel = null; return
    info_panel = _create_rules_panel(); add_child(info_panel)

func _create_rules_panel() -> Control:
    var panel = Panel.new()
    panel.anchor_left = 0.1; panel.anchor_right = 0.9; panel.anchor_top = 0.1; panel.anchor_bottom = 0.9
    var s = StyleBoxFlat.new(); s.bg_color = COLOR_PANEL
    s.corner_radius_top_left = 12; s.corner_radius_top_right = 12
    s.corner_radius_bottom_left = 12; s.corner_radius_bottom_right = 12
    panel.add_theme_stylebox_override("panel", s)
    var title = Label.new(); title.text = "游戏规则"
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", COLOR_ACCENT)
    title.anchor_left = 0.5; title.anchor_right = 0.5; title.offset_top = 15
    title.offset_left = -60; title.offset_right = 60
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(title)
    var rules = RichTextLabel.new()
    rules.anchor_left = 0.05; rules.anchor_right = 0.95; rules.anchor_top = 0.12; rules.anchor_bottom = 0.85
    rules.add_theme_font_size_override("normal_font_size", 14)
    rules.add_theme_color_override("default_color", COLOR_TEXT)
    rules.bbcode_enabled = true; rules.text = _get_rules_text()
    panel.add_child(rules)
    var close_btn = Button.new(); close_btn.text = "关闭"
    close_btn.anchor_left = 0.5; close_btn.anchor_right = 0.5; close_btn.anchor_top = 0.88
    close_btn.offset_left = -50; close_btn.offset_right = 50; close_btn.offset_bottom = 35
    close_btn.pressed.connect(func(): panel.queue_free(); info_panel = null)
    panel.add_child(close_btn)
    return panel

func _get_rules_text() -> String:
    return """[color=#f1c40f]基本规则[/color]
• 3-4人德州扑克，起始筹码2000
• 每局由大盲注玩家选择：标准版 或 随机变体
• 每轮下注限时20秒，超时自动弃牌
• 盲注每2分钟升级
• 最后存活者获胜

[color=#f1c40f]规则变体[/color]
• 六张底牌 / 一明一暗 / 换牌权 / 最后多翻一张 / 王牌入侵 / 强制亮牌

[color=#f1c40f]借款系统[/color]
• 借款50-500（50的倍数），利息10%，5回合内还清

[color=#f1c40f]操作[/color]
• F:弃牌  C:跟注  R:加注  A:全押"""

func _show_error(msg: String) -> void:
    ChatManager.add_system_message("[错误] " + msg)

```

---

## 📄 scenes/ui/lobby.gd (198行)

```gd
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

```

---

## 📄 scenes/ui/game_table.gd (591行)

```gd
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

```

---

## 📄 scenes/ui/poker_card.gd (149行)

```gd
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

```

---

## 📄 scenes/ui/player_panel.gd (226行)

```gd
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

```

---

## 📄 scenes/ui/betting_ui.gd (216行)

```gd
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

```

---

## 📄 scenes/ui/chat_panel.gd (104行)

```gd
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

```

---

## 📄 scenes/ui/variant_selector.gd (148行)

```gd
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

```

---

## 📄 scenes/ui/loan_ui.gd (383行)

```gd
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

```

---

