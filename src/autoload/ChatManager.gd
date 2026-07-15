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
