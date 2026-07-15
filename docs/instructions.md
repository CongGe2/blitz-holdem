# 🃏 Blitz Hold'em — Claude Code 构建指令

## 项目概述

构建一个 3-4 人多人在线德州扑克游戏，基于 Godot 4.x (Summer Engine)。

**核心特性：**
- 2D 桌面德州扑克，支持 3-4 人网络对战
- 起始筹码 2000，锦标赛淘汰制
- 大盲注特权：每局可选择「标准版」或「随机变体」
- 7 种规则变体：六张底牌、一明一暗、换牌权、最后多翻一张、王牌入侵、强制亮牌
- 借款系统：A 给 B 100，B 需在 5 回合内还 110
- 聊天系统
- 同时决策机制（每轮 20 秒倒计时）
- 盲注每 2 分钟升级

## 技术栈

- **Engine**: Godot 4.x (via Summer Engine)
- **Language**: GDScript
- **Network**: Godot ENetMultiplayerPeer (内置网络模块)
- **UI**: Godot Control 节点 + 自定义主题

---

## 构建步骤

### Step 1: 创建项目

使用 Summer Engine 创建一个新的 2D 项目：

```bash
# 项目名: blitz-holdem
# 模板: 2D (empty 2D project)
```

项目设置：
- Viewport Width: 1280
- Viewport Height: 720
- Resizable: true
- Stretch Mode: canvas_items
- Stretch Aspect: keep

### Step 2: 导入所有代码文件

将 `src/` 目录下的所有 `.gd` 文件导入到项目中，保持相同的文件夹结构。

**文件清单：**

```
autoload/
  └── GameState.gd          — 全局游戏状态管理
  └── NetworkManager.gd     — 网络管理器（AutoLoad）
  └── ChatManager.gd        — 聊天管理器（AutoLoad）

scenes/
  ├── main.tscn              — 主场景
  ├── main.gd               — 主场景逻辑
  ├── ui/
  │   ├── main_menu.tscn     — 主菜单界面
  │   ├── main_menu.gd
  │   ├── lobby.tscn         — 游戏大厅
  │   ├── lobby.gd
  │   ├── game_table.tscn    — 游戏桌面（核心场景）
  │   ├── game_table.gd
  │   ├── poker_card.tscn    — 扑克牌预制体
  │   ├── poker_card.gd
  │   ├── player_panel.tscn  — 玩家面板预制体
  │   ├── player_panel.gd
  │   ├── betting_ui.tscn    — 下注操作界面
  │   ├── betting_ui.gd
  │   ├── chat_panel.tscn    — 聊天面板
  │   ├── chat_panel.gd
  │   ├── variant_selector.tscn — 变体选择弹窗
  │   ├── variant_selector.gd
  │   ├── loan_ui.tscn       — 借款界面
  │   └── loan_ui.gd

scripts/
  ├── card.gd               — 卡牌数据类
  ├── deck.gd               — 牌堆管理
  ├── player.gd             — 玩家数据类
  ├── poker_game.gd         — 核心扑克游戏逻辑
  ├── hand_evaluator.gd     — 牌型评估器
  ├── rule_variants.gd      — 规则变体系统
  └── loan_system.gd        — 借款系统
```

### Step 3: 配置 AutoLoad

在 Project Settings → Autoload 中添加：

| 名称 | 路径 | 启用 |
|------|------|------|
| GameState | res://autoload/GameState.gd | ✅ |
| NetworkManager | res://autoload/NetworkManager.gd | ✅ |
| ChatManager | res://autoload/ChatManager.gd | ✅ |

### Step 4: 创建主场景

将 `scenes/main.tscn` 设为项目的主场景 (Project Settings → Run → Main Scene)。

### Step 5: 构建资源

需要创建以下基础资源（使用 Godot 内置工具或简单色块）：

**字体：**
- 使用系统默认字体或导入开源字体（如 Noto Sans）

**颜色主题（在代码中定义）：**
- 桌面背景：深绿色 `#1a5c3a`
- 卡牌背面：深蓝色 `#2c3e50`
- 卡牌正面：白色 `#ffffff`
- 强调色：金色 `#f1c40f`
- 文字：白色/黑色根据背景
- 警告/错误：红色 `#e74c3c`

**卡牌绘制：**
- 使用 Godot 的 `draw_rect` 和 `draw_text` 在运行时绘制卡牌
- 不需要外部图片资源
- 花色符号：♠ ♥ ♦ ♣（使用 Unicode）

### Step 6: 运行测试

按 F5 运行项目，测试：
1. 主菜单 → 创建房间/加入房间
2. 多个实例联机（使用 NetworkManager 的本地测试功能）
3. 完整游戏流程

---

## 网络架构

使用 Godot 内置的 ENetMultiplayerPeer：

```
主机 (Host): 
  - 创建服务器，监听端口 7777
  - 运行完整的游戏逻辑
  - 同步游戏状态给所有客户端

客户端 (Client):
  - 连接到主机 IP:7777
  - 发送玩家操作给主机
  - 接收游戏状态更新并渲染
```

**重要**：所有游戏逻辑在主机上运行（Host-Authoritative），客户端只负责：
1. 发送玩家输入（下注决策、聊天消息、借款请求）
2. 接收并显示游戏状态

---

## 游戏流程时序

```
1. 主菜单 → 创建房间 / 加入房间
2. 进入大厅，等待 3-4 名玩家
3. 任意玩家点击「开始游戏」
4. 开始第一局：
   a. 确定庄家/大小盲注
   b. 大盲注玩家选择：标准版 / 随机变体（5秒）
   c. 发底牌（根据变体规则）
   d. [换牌权变体] 执行换牌
   e. 翻牌前下注（同时决策，20秒）
   f. 发翻牌3张 + 翻牌圈下注（20秒）
   g. 发转牌1张 + 转牌圈下注（20秒）
   h. 发河牌(1或2张) + 河牌圈下注（20秒）
   i. [强制亮牌变体] 强制翻开底牌
   j. 比大小，分配底池
   k. 检测淘汰 → 升级盲注 → 下一局
5. 直到只剩 1 人，游戏结束
```

---

## 关键实现细节

### 1. 同时决策机制

每轮下注阶段，所有活跃玩家需要在 20 秒内做出决策。

实现方式：
- 主机维护一个 `pending_decisions` 字典
- 倒计时开始，玩家通过 UI 选择操作
- 玩家做出选择后，选择被锁定但不在 UI 上显示
- 倒计时结束或所有人都已决策后，同时揭晓所有选择
- 按座位顺序依次执行

### 2. 借款系统

- 任何时间（非自己回合也可以），玩家 A 可以向玩家 B 发起借款请求
- B 同意：A 的筹码 +100，B 的筹码 -100
- B 需要在 5 回合内还给 B: 110
- 每局结束时检查是否有到期债务，自动扣除
- 如果 B 在扣除时筹码不足 110，B 立即淘汰（破产）

**借款规则：**
- 借款金额：50-500（50 的倍数）
- 利息：10%（借 100 还 110，借 500 还 550）
- 还款期限：5 回合（从借款的下一局开始算）
- 到期自动从筹码中扣除
- 可以同时借多笔（但要小心还不起破产）

### 3. 规则变体系统

当大盲注选择「随机变体」时，从 6 个变体中均匀随机选择 1 个。

每个变体需要实现以下接口：
- `get_name()`: 返回变体名称
- `get_description()`: 返回简短描述
- `modify_deal(players, deck)`: 修改发牌逻辑
- `modify_pre_flop(players)`: 翻牌前额外操作
- `modify_community_cards(deck)`: 修改公共牌发出逻辑
- `modify_showdown(players)`: 修改比牌/亮牌逻辑

### 4. 牌型评估

标准的德州扑克牌型评估器，支持：
- 从 7 张牌（2 底牌 + 5 公共牌）中选 5 张最佳组合
- 返回牌型等级和踢脚牌，用于精确比大小
- 支持王牌（万能牌）变体

---

## UI 布局

### 主菜单 (1280x720)

```
+------------------------------------------+
|                                          |
|         🃏 BLITZ HOLD'EM                 |
|                                          |
|     [  创建房间  ]   [  加入房间  ]      |
|                                          |
|     游戏规则说明（可展开面板）            |
|                                          |
+------------------------------------------+
```

### 游戏桌面 (1280x720)

```
+------------------------------------------+
|  盲注 10/20  级别1/5  下局升级: 1:45    |
+------------------------------------------+
|                                          |
|    [玩家A面板]        [玩家B面板]        |
|       💰2000             💰2000          |
|                                          |
|              🃑 公共牌区域                |
|           ♠A ♥K ♦7                      |
|                                          |
|    [玩家D面板]        [玩家C面板]        |
|       💰2000             💰2000  ←你    |
|                                          |
+------------------------------------------+
|  底池: 💰340    本局规则: 标准版         |
+------------------------------------------+
|  你的底牌: ♥Q ♦J    倒计时: 12秒         |
+------------------------------------------+
| [F]弃牌  [C]跟注50  [R]加注  [A]全押   |
+------------------------------------------+
| 📢 聊天面板...                   [💰借款]|
+------------------------------------------+
```

---

## 测试清单

- [ ] 创建房间 + 3 个客户端加入
- [ ] 完整一局游戏（标准版规则）
- [ ] 测试每种变体各一次
- [ ] 借款系统（发起、同意、到期扣款、破产）
- [ ] 盲注升级
- [ ] 淘汰机制
- [ ] 聊天功能
- [ ] 倒计时超时自动弃牌
- [ ] 网络断线重连（可选）

---

## 文件依赖关系

```
main.tscn
├── main.gd
    ├── main_menu.tscn
    │   └── main_menu.gd
    ├── lobby.tscn
    │   └── lobby.gd
    └── game_table.tscn
        ├── game_table.gd
        ├── poker_card.tscn
        │   └── poker_card.gd
        ├── player_panel.tscn
        │   └── player_panel.gd
        ├── betting_ui.tscn
        │   └── betting_ui.gd
        ├── chat_panel.tscn
        │   └── chat_panel.gd
        ├── variant_selector.tscn
        │   └── variant_selector.gd
        └── loan_ui.tscn
            └── loan_ui.gd

AutoLoad (全局):
├── GameState.gd
├── NetworkManager.gd
└── ChatManager.gd

核心逻辑 (纯脚本):
├── card.gd
├── deck.gd
├── player.gd
├── poker_game.gd
├── hand_evaluator.gd
├── rule_variants.gd
└── loan_system.gd
```

按照以上步骤构建即可。代码文件在 `src/` 目录中已准备就绪。
