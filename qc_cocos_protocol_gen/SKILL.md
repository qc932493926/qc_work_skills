---
name: qc_cocos_protocol_gen
author: qc
description: 为 proj-l-client Cocos Creator 3.8 项目，根据后端 C++ 协议结构体或 Markdown 协议文档，自动生成或更新完整的 TypeScript 协议代码：@SerialClass Def 类、消息 ID 常量、GameEventType 事件、GameNetMgr 处理器注册、GameNetCmds 发送方法。在生成前必须扫描现有代码去重，确保每个协议 ID 只有唯一的处理链路。当用户提供协议说明文档、C++ typedef struct 定义、或后端协议号和字段，并希望接入或更新前端代码时，必须使用本 skill。适用场景：添加新协议、接入新游戏协议、补全/更新某个消息的注册与监听、批量检查协议重复项。
---

# Cocos Protocol Code Generator

根据协议文档（C++ struct 或 Markdown 说明），生成所有必要的 TypeScript 代码，将协议完整接入 proj-l-client 框架的收发、解析、广播链路。

**开始前必须先读取** `references/framework-patterns.md`，获取精确的 import 路径、代码模板和现有协议清单。

---

## 工作流程总览

```
输入协议文档
    │
    ▼
0. 扫描现有代码 → 建立冲突图（哪些已存在？哪些缺失？）
    │
    ▼
   [若意图不明确] → 向用户确认操作模式（新增/更新/替换/批量检查）
    │
    ▼
1. 解析 → 提取消息ID、结构体名、字段列表、动态尾部
    │
    ▼
2. 分类 → REQ(客户端发) / RES|NOTICE(服务器发)  +  common / game
    │
    ├──── 3. 生成/更新 *Def.ts（@SerialClass 结构体类）
    │
    ├──── 4. 更新 CommonMsgID.ts 或 GameMsgID.ts
    │
    ├──── 5. 更新 GameEvents.ts（仅 RES/NOTICE）
    │
    ├──── 6. 更新 GameNetMgr.ts —— 注册 + 实现 handler（仅 RES/NOTICE）
    │
    └──── 7. 更新 GameNetCmds.ts —— 添加 send 方法（仅 REQ）
```

---

## Step 0 — 扫描现有代码，建立冲突图

**在写任何代码之前**，先读取下列 5 个文件，建立"协议 ID → 现有实现状态"的完整映射：

| 要扫描的文件 | 要检查的内容 |
|------------|------------|
| `assets/scripts/common/model/msg/CommonMsgID.ts` | 哪些消息 ID 常量已存在 |
| `assets/scripts/game/model/msg/GameMsgID.ts` | 哪些游戏专属 ID 已存在 |
| `assets/scripts/game/net/GameNetMgr.ts` `setupGameHandleMsgFuncs()` | 哪些 handler 已注册 |
| `assets/scripts/game/GameEvents.ts` | 哪些事件已定义 |
| `assets/scripts/common/model/req/`、`res/`、`game/model/req/`、`res/` 目录文件列表 | 哪些 Def 类文件已存在 |

对输入文档中的每条协议，建立如下冲突状态：

```
FULL     — 消息ID、Def文件、事件、handler、send方法 全部已存在（无需操作）
PARTIAL  — 部分组件已存在，部分缺失（补全缺失部分）
NEW      — 完全没有对应实现（全量生成）
CONFLICT — 消息ID存在但与输入字段有差异（需用户确认是否替换）
```

将扫描结果整理成简短摘要，供后续步骤和用户确认使用。

---

## 用户意图确认（当操作模式不明确时）

如果用户请求属于以下任意一种情形，**在执行前先询问用户**：

- 输入的协议 ID 已在现有代码中有 handler 注册（CONFLICT 状态）
- 用户说"更新"或"修改"而未指明具体范围
- 输入文档中包含多条协议，部分已存在、部分是新的（批量混合场景）

**标准询问格式：**

```
我发现以下协议在代码中已存在，请告诉我您希望如何处理：

[协议摘要表]
ID     | 名称                 | 当前状态  | 冲突详情
0x11   | MainGameStartReq    | PARTIAL   | Def存在，send方法缺失
0x52   | JpBaseInfoNotice    | CONFLICT  | 现有字段 iRandCumSum[5]，文档新增 iNewField

请选择操作模式：
A. 仅补全缺失部分（不动已有代码）
B. 替换冲突的 Def 类（保留其他组件）
C. 全量替换所有涉及文件
D. 跳过已存在的，只处理全新协议
```

等待用户明确回复后再开始修改。**不允许在用户未确认的情况下覆盖已有的处理逻辑。**

---

## Step 1 — 解析协议文档

从输入中识别每条消息：

| 要素 | 说明 |
|------|------|
| 消息 ID | 十六进制常量，如 `0x11` |
| 宏名称 | 如 `MAIN_GAME_START_REQ_MSG` |
| 结构体名 | 如 `MainGameStartReq` → 类名为 `MainGameStartReqDef` |
| 方向 | 文档标注"客户端请求"→ REQ；"服务器通知/响应"→ RES/NOTICE |
| 字段列表 | C++ 类型 + 字段名，按声明顺序 |
| 动态尾部 | 文档中写 "后跟..." / "...後跟" 的部分 —— **不在 struct 装饰器内**，在 handler 里手动 readByte/readInt |

---

## Step 2 — 分类消息

### 放 common/ 还是 game/

| 放 `common/model/` | 放 `game/model/` |
|--------------------|-----------------|
| 多款游戏通用（认证、进入游戏、购买功能、spin 结果等） | 本游戏特有逻辑（JP 机制、消除逻辑、赛特2 特有字段） |

拿不准时：先检查 `common/model/res/` 是否已有同名或同类文件。有则放 common；全新游戏逻辑放 game。

### 消息 ID 放哪个文件

- `GameMsgID.ts` — 仅本游戏专用（目前：`JP_NOTICE_INFO_MSG 0x52`、`JP_INFO_NOTICE_MSG 0x44`）
- `CommonMsgID.ts` — 其他所有协议

---

## Step 3 — 生成 Def 类文件

**执行此步骤前，读取并遵循 `serial-decorator` skill**（路径：`C:\Users\qinchao\.claude\skills\serial-decorator\SKILL.md`）。  
该 skill 包含完整的内容：装饰器类型映射表（含 `@CUInt`、`@CULong`、动态长度数组 `@CIntArray("fieldName")`）、`offset/size` 行尾标注规则、Pack(8) 对齐计算、`MsgHeadDef` 大小备忘、Def 类快速检查清单和常见错误排查。

以下是本项目的**补充与覆盖规则**（优先级高于 `serial-decorator` 的通用描述）：

### 项目专属规则

| # | 规则 |
|---|------|
| 1 | **文件位置** — 按 Step 2 分类结果放到对应目录：`common/model/req\|res/`（通用协议）或 `game/model/req\|res/`（游戏专属） |
| 2 | **动态尾部字段不放进 Def 类** — 文档中"后跟..."的部分在 handler 里手动读取（见 Step 6） |
| 3 | **嵌套子结构体**（如 `ClearInfoDef`）若没有自己的 `MsgHeadDef`，省略 `msgHeadInfo` 字段，但仍继承 `TcpMsgHead` 并加 `@SerialClass` |
| 4 | **同一消息 ID 的 REQ 和 RES** 是两个独立类，分别放在 `req/` 和 `res/` 目录下 |
| 5 | **C++ struct 注释块**完整保留在类声明上方（`// typedef struct ... { ... }XxxDef;`） |

### Import 路径规则

详见 `references/framework-patterns.md § Import 路径模板`。核心区别：
- `game/model/res/` 或 `game/model/req/` 内的文件 → 三层上 `"../../../common/..."`
- `common/model/res/` 或 `common/model/req/` 内的文件 → 两层上 `"../../..."`

---

## Step 4 — 更新消息 ID 常量文件

在对应文件末尾（`}` 前）插入：

```ts
/** Decimal 0xNN(DDD) */
public static readonly XXX_MSG: number = 0xNN;
```

DDD 是十六进制对应的十进制数。严格按现有格式对齐。

---

## Step 5 — 更新 GameEvents.ts（仅 RES/NOTICE）

在 `// 伺服器事件` 区块末尾添加：

```ts
ON_XXX_MSG = 'ON_XXX_MSG',
```

> 如果是通用事件（如 BuyFeature），先检查 `assets/scripts/common/CommonEvents.ts`，避免重复定义。

---

## Step 6 — 更新 GameNetMgr.ts（仅 RES/NOTICE）

### 6a — 在 `setupGameHandleMsgFuncs()` 注册

```ts
this._gameMsgHandleFuncMap.set(CommonMsgID.XXX_MSG, this.handleXxxMsg.bind(this));
```

按逻辑分组插入（登录组、Spin 组、服务器推送组等），并在上方保留同组注释。

### 6b — 实现 handler 方法

**简单情形**（无动态尾部）：

```ts
protected handleXxxMsg(msgID: number, bytes: ByteArray) {
    const res = new XxxDef();
    MsgClassSerializer.toClass(bytes, res);
    appEventBus.emit(GameEventType.ON_XXX_MSG, res);
}
```

**有动态尾部**（文档注明"后跟 N 个 YYY"）：

```ts
protected handleXxxMsg(msgID: number, bytes: ByteArray) {
    const res = new XxxDef();
    MsgClassSerializer.toClass(bytes, res);

    // 后跟 res.iCount 个 YYY 数据
    const items: number[] = [];
    for (let i = 0; i < res.iCount; i++) {
        items.push(bytes.readInt()); // 或 readByte()，按协议字段类型
    }
    appEventBus.emit(GameEventType.ON_XXX_MSG, res, items);
}
```

**有嵌套循环子结构**（如 `ClearInfoDef` 模式）：

```ts
protected handleXxxMsg(msgID: number, bytes: ByteArray) {
    const res = new XxxDef();
    MsgClassSerializer.toClass(bytes, res);

    const clearList: XxxSubDef[] = [];
    for (let i = 0; i < res.iSubCount; i++) {
        const sub = new XxxSubDef();
        MsgClassSerializer.toClass(bytes, sub);
        clearList.push(sub);
    }
    appEventBus.emit(GameEventType.ON_XXX_MSG, res, clearList);
}
```

在 `GameNetMgr.ts` 顶部 import 区添加新 Def 类的 import。

---

## Step 7 — 更新 GameNetCmds.ts（仅 REQ）

```ts
public sendXxxMsg(param1: number, param2: number): void {
    if (!this._netMgr) {
        LogUtils.error("NetCmds 尚未初始化!");
        return;
    }
    const req = new XxxReqDef();
    req.iParam1 = param1;
    req.iParam2 = param2;
    LogUtils.warn(`[Socket][Game] >>> Send Msg: ${Utils.printMsgTypeT<CommonMsgID>(CommonMsgID, CommonMsgID.XXX_MSG)}`);
    this._netMgr.gameSocket().Send(CommonMsgID.XXX_MSG, req);
}
```

在文件顶部 import 区添加新 Def 类的 import。

---

## 同 ID 的 REQ + RES（如 BuyFeature 0x40）

- 两个独立文件：`XxxReqDef.ts`（放 req/）和 `XxxResDef.ts`（放 res/）
- `sendXxx()` 使用 `XxxReqDef`
- `handleXxx()` 使用 `XxxResDef`
- 消息 ID 在 `CommonMsgID.ts` 中只定义**一次**

---

## 铁律（不可违反）

1. 字段严格按协议文档 —— 不增加、不删除、不猜测
2. C++ struct 注释块必须出现在每个 Def 类声明上方
3. 命名常量（如 `GAME_GRID_COUNT = 30`）声明为模块级 `const`，不内联
4. 字段注释只解释语义（如枚举值含义），绝不注释显而易见的操作
5. **每个协议 ID 在整个项目中只能存在唯一一条处理链路**：一个 Def 类、一个 ID 常量、一个 handler 注册、一个 event 名称。任何重复处理同一协议 ID 的逻辑都必须消除——无论是新增时产生的重复，还是已有代码中发现的历史冗余
6. 在用户未明确确认前，不覆盖已有的 handler 或 Def 类（先询问，见"用户意图确认"）
7. 最终用 `ReadLints` 检查所有修改文件，消除 linter 错误

---

## 完成检查清单

**去重验证（最优先）：**
- [ ] 扫描结果已呈现给用户，冲突项已确认处理方式
- [ ] `CommonMsgID.ts` + `GameMsgID.ts` 中每个消息 ID **仅出现一次**
- [ ] `setupGameHandleMsgFuncs()` 中每个消息 ID **仅注册一次**（无重复 `.set()` 调用）
- [ ] `GameEventType` 中每个事件名 **仅定义一次**
- [ ] 每个协议 ID 对应的 Def 类名在 `req/` 或 `res/` 目录中 **仅存在一个文件**

**生成内容验证：**
- [ ] 每个 struct → 一个对应的 `*Def.ts` 文件，字段顺序正确
- [ ] 消息 ID 已添加到 `CommonMsgID.ts` 或 `GameMsgID.ts`（仅新增，不重复）
- [ ] 每个 RES/NOTICE → `GameEventType` 新增一个事件（仅新增，不重复）
- [ ] `GameNetMgr.setupGameHandleMsgFuncs()` 已注册所有新 handler
- [ ] 每个 handler 方法已实现，动态尾部处理正确
- [ ] 每个 REQ → `GameNetCmds` 新增一个 send 方法
- [ ] 所有被修改文件的 import 已更新
- [ ] `ReadLints` 无新增错误
