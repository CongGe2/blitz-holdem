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
