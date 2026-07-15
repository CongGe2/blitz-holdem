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
