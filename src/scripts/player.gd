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
