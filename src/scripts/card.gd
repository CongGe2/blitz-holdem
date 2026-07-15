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
