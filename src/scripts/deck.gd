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
