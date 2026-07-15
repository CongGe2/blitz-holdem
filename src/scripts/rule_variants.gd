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
