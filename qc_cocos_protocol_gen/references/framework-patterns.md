# Framework Patterns Reference

本文件是 `qc_cocos_protocol_gen` skill 的代码模板与路径参考。
项目根目录：`assets/scripts/`

---

## 去重扫描速查

执行 Step 0 时，使用以下 Grep 模式快速定位现有实现：

### 检查某个消息 ID 是否已注册（以 0x52 为例）

```
# 在 CommonMsgID.ts 和 GameMsgID.ts 中搜索
pattern: 0x52

# 在 GameNetMgr.ts 中确认 handler 是否已挂载
pattern: _gameMsgHandleFuncMap\.set\(.*0x52
```

### 检查某个 Def 类是否已存在

```
# 在 common/model/ 和 game/model/ 目录下按类名搜索
glob: **/*Def.ts
pattern: export class XxxYyyDef
```

### 检查 GameEvents.ts 中是否已有对应事件

```
pattern: ON_XXX_MSG
file: assets/scripts/game/GameEvents.ts
```

### 批量扫描：列出所有已注册的协议 ID

```
# 在 GameNetMgr.ts setupGameHandleMsgFuncs 方法中，所有 .set() 调用
pattern: _gameMsgHandleFuncMap\.set\(
file: assets/scripts/game/net/GameNetMgr.ts
```

---

## 冲突状态判断逻辑

对每条协议执行以下检查，得出状态：

```
检查1: MsgID 常量是否存在？
  └── 否 → 记录缺失
  └── 是 → 继续

检查2: Def 文件是否存在？
  └── 否 → 记录缺失
  └── 是，且字段与输入文档一致 → 记录已有
  └── 是，但字段有差异 → 标记为 CONFLICT，需用户确认

检查3: setupGameHandleMsgFuncs() 中是否有 .set(该ID) ？
  └── 否 → 记录缺失（仅 RES/NOTICE 类型需要）
  └── 是 → 记录已有

检查4: GameEventType 中是否有对应事件？
  └── 否 → 记录缺失（仅 RES/NOTICE 类型需要）
  └── 是 → 记录已有

检查5: GameNetCmds 中是否有 sendXxx() ？
  └── 否 → 记录缺失（仅 REQ 类型需要）
  └── 是 → 记录已有

综合结论：
  全部已有且无冲突 → FULL（无需操作）
  任何字段差异     → CONFLICT（需确认）
  部分缺失         → PARTIAL（补全缺失项）
  全部缺失         → NEW（全量生成）
```

---

## 目录结构速查

```
assets/scripts/
├── common/
│   ├── cmd/
│   │   └── CommonNetCmds.ts          ← 通用 send 方法（认证、心跳、BuyFeature）
│   ├── model/
│   │   ├── msg/
│   │   │   ├── CommonMsgID.ts        ← 通用消息 ID 常量
│   │   │   └── MsgHeadDef.ts         ← 消息头结构体
│   │   ├── req/                      ← 通用请求 Def
│   │   │   ├── AuthenReqDef.ts
│   │   │   ├── BuyFeatureReqDef.ts
│   │   │   ├── KeepAliveDef.ts
│   │   │   └── MainGameStartReqDef.ts（注意：虽在 common/，实为游戏发送）
│   │   └── res/                      ← 通用响应/通知 Def
│   │       ├── AuthenResDef.ts
│   │       ├── BaseInfoBaseDef.ts
│   │       ├── BuyFeatureResDef.ts
│   │       ├── SlotEnterGameNoticeDef.ts
│   │       └── SlotResultNoticeDef.ts
│   └── net/
│       └── socket/
│           └── serializers/
│               ├── BaseMsg.ts        ← TcpMsgHead 基类
│               └── SerialDecorator.ts← 所有装饰器定义
│
└── game/
    ├── cmd/
    │   └── GameNetCmds.ts            ← 游戏 send 方法（继承 CommonNetCmds）
    ├── model/
    │   ├── msg/
    │   │   └── GameMsgID.ts          ← 游戏专属消息 ID 常量
    │   ├── req/                      ← 游戏专属请求 Def（目前为空）
    │   └── res/                      ← 游戏专属响应/通知 Def
    │       ├── BaseInfoNoticeDef.ts
    │       ├── JpBaseInfoNoticeDef.ts
    │       ├── JpInfoNoticeDef.ts
    │       └── MainGameInfoNoticeDef.ts
    ├── net/
    │   └── GameNetMgr.ts             ← handler 注册与实现
    └── GameEvents.ts                 ← GameEventType 枚举
```

---

## Import 路径模板

### 文件位于 `game/model/res/` 或 `game/model/req/`

```ts
import { TcpMsgHead } from "../../../common/net/socket/serializers/BaseMsg";
import {
    SerialClass,
    CField,
    CByte, CUByte, CByteArray,
    CShort, CUShort,
    CInt, CIntArray,
    CLong,
    CString,
} from "../../../common/net/socket/serializers/SerialDecorator";
import { MsgHeadDef } from "../../../common/model/msg/MsgHeadDef";
```

### 文件位于 `common/model/res/` 或 `common/model/req/`

```ts
import { TcpMsgHead } from "../../net/socket/serializers/BaseMsg";
import {
    SerialClass,
    CField,
    CByte, CUByte, CByteArray,
    CShort, CUShort,
    CInt, CIntArray,
    CLong,
    CString,
} from "../../net/socket/serializers/SerialDecorator";
import { MsgHeadDef } from "../msg/MsgHeadDef";
```

> 只 import 实际用到的装饰器，不要全量导入。

---

## 已注册的消息 ID（现有协议，勿重复添加）

### CommonMsgID.ts 现有条目

| 常量名 | 值 | 方向 |
|--------|-----|------|
| `KEEP_ALIVE_MSG` | `0xE0` | REQ |
| `AUTHEN_REQ_MSG` | `0xE1` | REQ |
| `AUTHEN_RES_MSG` | `0xE8` | RES |
| `SITDOWN_REQ_MSG` | `0xE2` | REQ |
| `SITDOWN_RES_MSG` | `0xE9` | RES |
| `REEL_CONFIG_NOTICE_MSG` | `0x3E` | NOTICE |
| `SLOT_RESULT_NOTICE_MSG` | `0x3B` | NOTICE |
| `CLIENT_GET_CSERVER_LIST_MSG` | `0xF0` | RES（中心服） |
| `MAIN_GAME_START_REQ_MSG` | `0x11` | REQ |
| `BASE_INFO_BASE_NOTICE` | `0xA8` | NOTICE |
| `BASE_INFO_NOTICE_MSG` | `0x31` | NOTICE |
| `MAIN_GAME_INFO_NOTICE_MSG` | `0x41` | NOTICE |
| `SLOT_ENTERGAME_NOTICE_MSG` | `0x3A` | NOTICE |
| `DEBUG_COMMAND_MSG` | `0xFF` | REQ |
| `SLOT_BUY_FEATURE_MSG` | `0x40` | REQ+RES |

### GameMsgID.ts 现有条目

| 常量名 | 值 | 方向 |
|--------|-----|------|
| `JP_NOTICE_INFO_MSG` | `0x52` | NOTICE |
| `JP_INFO_NOTICE_MSG` | `0x44` | NOTICE |

---

## 完整 Def 文件模板

### 1. 普通 RES/NOTICE（无动态尾部，game/model/res/）

```ts
import { TcpMsgHead } from "../../../common/net/socket/serializers/BaseMsg";
import { SerialClass, CField, CInt, CLong } from "../../../common/net/socket/serializers/SerialDecorator";
import { MsgHeadDef } from "../../../common/model/msg/MsgHeadDef";

/**
 * 使用遊戲：賽特2
 *
 * [消息中文名称]
 */
// typedef struct XxxYyy
// {
//     MsgHeadDef msgHeadInfo;
//     _long lSomeValue;       //说明
//     int iSomeField;         //说明
// }XxxYyyDef;
@SerialClass
export class XxxYyyDef extends TcpMsgHead {
    @CField("MsgHeadDef")
    public msgHeadInfo: MsgHeadDef = new MsgHeadDef();

    /** 说明 */
    @CLong()
    public lSomeValue: number = 0;

    /** 说明 */
    @CInt()
    public iSomeField: number = 0;
}
```

### 2. 含数组字段的 NOTICE（如 BaseInfoNoticeDef）

```ts
// 模块级常量（对应 C++ #define）
const GAME_GRID_COUNT = 30;
const BET_SCOPES_COUNT = 30;

@SerialClass
export class XxxDef extends TcpMsgHead {
    @CField("MsgHeadDef")
    public msgHeadInfo: MsgHeadDef = new MsgHeadDef();

    /** 每个格子倍数球倍数 */
    @CIntArray(GAME_GRID_COUNT)
    public iMult: number[] = new Array<number>(GAME_GRID_COUNT).fill(0);

    /** 押注范围 */
    @CIntArray(BET_SCOPES_COUNT)
    public iBetScopes: number[] = new Array<number>(BET_SCOPES_COUNT).fill(0);

    /** 每个格子扩散球类型 0：无、1：上、2：下... */
    @CByteArray(GAME_GRID_COUNT)
    public cExpandType: number[] = new Array<number>(GAME_GRID_COUNT).fill(0);
}
```

### 3. 嵌套子结构体（无 MsgHeadDef，如 ClearInfoDef）

```ts
// 没有 msgHeadInfo，直接从第一个数据字段开始
@SerialClass
export class XxxSubDef extends TcpMsgHead {
    /** 当局清除的总赢分 */
    @CLong()
    public lCearTotalMy: number = 0;

    /** 最终牌面 */
    @CByteArray(GAME_GRID_COUNT)
    public cResult: number[] = new Array<number>(GAME_GRID_COUNT).fill(0);

    /** 是否有消除 0：没有消除、1：有消除 */
    @CByte()
    public cClearType: number = 0;
}
```

### 4. REQ 请求类

```ts
import { TcpMsgHead } from "../../../common/net/socket/serializers/BaseMsg";
import { SerialClass, CField, CInt, CLong } from "../../../common/net/socket/serializers/SerialDecorator";
import { MsgHeadDef } from "../../../common/model/msg/MsgHeadDef";

// typedef struct XxxReq
// {
//     MsgHeadDef msgHeadInfo;
//     _long lTotalBet;   //押注
//     int iBuyIndex;     //类型
// }XxxReqDef;
@SerialClass
export class XxxReqDef extends TcpMsgHead {
    @CField("MsgHeadDef")
    public msgHeadInfo: MsgHeadDef = new MsgHeadDef();

    /** 押注 */
    @CLong()
    public lTotalBet: number = 0;

    /** 类型 */
    @CInt()
    public iBuyIndex: number = 0;
}
```

---

## GameNetMgr.ts 修改模板

### 新增 import（文件顶部现有 import 区末尾）

```ts
import { XxxDef } from "../model/res/XxxDef";
```

### setupGameHandleMsgFuncs() 注册（按逻辑分组）

```ts
protected override setupGameHandleMsgFuncs() {
    // 登入
    this._gameMsgHandleFuncMap.set(CommonMsgID.AUTHEN_RES_MSG, this.handleAuthenResMsg.bind(this));
    // ... 现有条目 ...

    // [新协议分组注释]
    this._gameMsgHandleFuncMap.set(CommonMsgID.XXX_MSG, this.handleXxxMsg.bind(this));
}
```

### handler 方法（放在现有 handler 区的对应位置）

**无动态尾部：**
```ts
protected handleXxxMsg(msgID: number, bytes: ByteArray) {
    const res = new XxxDef();
    MsgClassSerializer.toClass(bytes, res);
    appEventBus.emit(GameEventType.ON_XXX_MSG, res);
}
```

**有动态 char 数组尾部（如 SlotResultNotice 的牌面值）：**
```ts
protected handleXxxMsg(msgID: number, bytes: ByteArray) {
    const res = new XxxDef();
    MsgClassSerializer.toClass(bytes, res);

    // 后跟本局游戏牌面值（iResultNum * iGridCount 个 byte）
    const gridData: number[] = [];
    const count = res.iResultNum * res.iGridCount;
    for (let i = 0; i < count; i++) {
        gridData.push(bytes.readByte());
    }
    appEventBus.emit(GameEventType.ON_XXX_MSG, res, gridData);
}
```

**有动态 int 尾部（如 iCombineArray[N][2]）：**
```ts
    const combineArray: number[][] = [];
    for (let j = 0; j < count; j++) {
        combineArray.push([bytes.readInt(), bytes.readInt()]);
    }
```

---

## GameNetCmds.ts 修改模板

### 新增 import

```ts
import { XxxReqDef } from "../model/req/XxxReqDef";
```

> 注意：`GameNetCmds` 继承 `CommonNetCmds`，如果新的 REQ 是通用协议应放在 `CommonNetCmds.ts`。

### send 方法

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

---

## CommonMsgID.ts 新增模板

在 `}` 前插入，对齐现有注释格式：

```ts
    /** Decimal 0x3C(60) */
    public static readonly XXX_MSG: number = 0x3C;
```

---

## GameEvents.ts 新增模板

在 `// 伺服器事件` 区的末尾（`ON_SLOT_RESULT_NOTICE_MSG` 下方，游戏事件区之前）插入：

```ts
    ON_XXX_MSG = 'ON_XXX_MSG',
```

---

## 真实参考示例

### 示例 A：JpInfoNoticeDef（game/model/res/，无动态尾部）

```ts
// typedef struct JpInfoNotice
// {
//     MsgHeadDef            msgHeadInfo;
//     int                   iAddSpeed;     //jp累加的速度
//     int                   iGetJP;        //jp是否已经被拉走
//     _long                 lShowValue;    //显示的Jp值
// }JpInfoNoticeDef;
@SerialClass
export class JpInfoNoticeDef extends TcpMsgHead {
    @CField("MsgHeadDef")
    public msgHeadInfo: MsgHeadDef = new MsgHeadDef();

    /** JP 累加速度 */
    @CInt()
    public iAddSpeed: number = 0;

    /** JP 是否已被领走（客户端未使用） */
    @CInt()
    public iGetJP: number = 0;

    /** 服务器下发的 JP 显示值 */
    @CLong()
    public lShowValue: number = 0;
}
```

### 示例 B：SlotResultNoticeDef（common/model/res/，有动态尾部）

Def 类只包含固定字段；`handleSlotResultNoticeMsg` 在 `toClass()` 后手动读取 30 个 `bytes.readByte()` 作为牌面数据，随 `res` 一起 emit。

### 示例 C：MainGameStartReqDef（common/model/req/，REQ）

```ts
@SerialClass
export class MainGameStartReqDef extends TcpMsgHead {
    @CField("MsgHeadDef")
    public msgHeadInfo: MsgHeadDef = new MsgHeadDef();

    /** 单线押注值 */
    @CLong()
    public iUnitBet: number = 0;

    /** 押注线数 */
    @CInt()
    public iLineNum: number = 0;

    /** 客户端当前序号 */
    @CInt()
    public iSerialNum: number = 0;

    /** 高低波类型 0：低波、1：高波 */
    @CInt()
    public iWave: number = 0;
}
```

对应 `GameNetCmds.sendMainGameStartMsg()` 设置四个字段后调用 `gameSocket().Send(CommonMsgID.MAIN_GAME_START_REQ_MSG, req)`。

---

## SerialDecorator 装饰器全览（实际可用）

```ts
// 标量
@CByte()       // int8   1 byte signed
@CUByte()      // uint8  1 byte unsigned
@CShort()      // int16  2 bytes
@CUShort()     // uint16 2 bytes
@CInt()        // int32  4 bytes
@CUInt()       // uint32 4 bytes
@CLong()       // int64  8 bytes（JS 以 number 存储，超 53bit 会损精度）
@CULong()      // uint64 8 bytes

// 固定长字符串
@CString(N)    // N bytes UTF8/binary

// 嵌套结构体（必须已在 SerialDecorator 注册过）
@CField("ClassName")

// 一维数组
@CByteArray(N)    // N × 1 byte
@CIntArray(N)     // N × 4 bytes
@CUIntArray(N)
@CShortArray(N)
@CUShortArray(N)
@CLongArray(N)

// 二维数组（较少使用）
@CByteArray2D(N, M)
@CIntArray2D(N, M)
```

---

## 日志规范

### 出站消息（send 方法）

```ts
LogUtils.warn(`[Socket][Game] >>> Send Msg: ${Utils.printMsgTypeT<CommonMsgID>(CommonMsgID, CommonMsgID.XXX_MSG)}`);
```

### 入站消息（handler，可选调试开关）

在 `GameNetMgr` 中使用 `LogUtils.warn` 加协议名前缀：

```ts
// 如需调试日志，用 DEBUG 环境变量控制：
import { DEBUG } from "cc/env";
if (DEBUG) LogUtils.warn("[GameNetMgr] <<< XxxMsg", res);
```

> 不要在生产代码中留无开关的 console.log。现有代码使用 `LogUtils.warn` / `LogUtils.error`，从不直接调用 `console`。
