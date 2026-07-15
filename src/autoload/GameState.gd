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
