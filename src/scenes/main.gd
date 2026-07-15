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
