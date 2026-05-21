---
name: qc_slot_protocol_logger
author: qc
description: >
  为 Cocos Creator 3.x Slot 游戏框架项目添加统一的 [qc_test] 协议收发日志打桩。
  在理解游戏网络协议业务的基础上，通过统一封装的 QcNetLogger 工具类，在所有协议
  发送和接收点注入格式化日志，方便后续分析协议内容、对比游戏间差异、定位解析问题。

  当用户提到以下需求时触发：添加协议日志、打协议桩、QC 测试、protocol logging、
  debug 网络消息、协议调试、log 收发、接入协议日志、查看协议内容。
---

# QC Slot Protocol Logger

为 Cocos Creator 3.x Slot 游戏框架项目的所有协议收发点，注入统一格式的
`[qc_test]` 调试日志，输出原始字节和反序列化后的内容，方便 QC 和开发分析。

---

## 输出日志格式

```
[qc_test][send/receive][0xNN,PROTO_NAME][公用/本游戏独有][bytes=01 02 ...][content={...}]
```

| 字段 | 说明 |
|------|------|
| `send` / `receive` | 发出 / 收到 |
| `0xNN,PROTO_NAME` | 协议号 + 宏名 |
| `公用` | 框架层通用协议，多款 Slot 游戏结构相同 |
| `本游戏独有` | 当前游戏特有字段或协议，移植时需修改 |
| `bytes=...` | receive 侧：解析前的原始字节 hex；send 侧：N/A |
| `content=...` | 反序列化后的对象 JSON（对象缩进、数组单行，方便阅读） |

三个开关集中在 `QcNetLogger.ts`，随时可关闭：
- `QcNetLogger.LOG_ENABLED = false` → **总开关**，关闭后所有 [qc_test] 日志全部静默
- `QcNetLogger.LOG_BYTES = false` → 不输出 bytes 字段
- `QcNetLogger.LOG_CONTENT = false` → 不输出 content 字段

---

## 工作流程

### Step 0 — 检查 QcNetLogger 是否已存在

**在做任何修改之前**，先搜索：

```
glob: **/QcNetLogger.ts
path: assets/scripts/
```

- **已存在**：读取文件，确认有 `log()` / `hexDump()` / `stringifyCompactArray()` 静态方法和 `LOG_BYTES` / `LOG_CONTENT`
  开关。若均存在 → 直接跳到 Step 2。
- **不存在**：按 Step 1 创建，然后继续。

---

### Step 1 — 创建 QcNetLogger.ts

在 `assets/scripts/common/misc/QcNetLogger.ts` 写入下方"QcNetLogger 模板"一节的内容。

---

### Step 2 — 扫描需要打桩的文件

定位以下文件（路径因项目而异，按实际结构调整）：

| 文件 | 类型 | 需处理的方法 |
|------|------|------------|
| `game/net/GameNetMgr.ts` | receive | 所有 `handleXxxMsg(msgID, bytes)` |
| `common/net/CommonNetCmds.ts` | send | 所有 `sendXxxMsg(...)` |
| `game/net/GameNetCmds.ts` | send | 所有 `sendXxxMsg(...)` |

对每个方法：检查是否已包含 `QcNetLogger.log(` → **已有则跳过**，避免重复打桩。

---

### Step 3 — 判断协议标签（公用 vs 本游戏独有）

#### 默认为 `[公用]` 的框架通用协议

这些协议在所有基于同一框架的 Slot 游戏中结构完全相同：

| ID | 宏名 |
|----|------|
| `0xE0` | KEEP_ALIVE |
| `0xE1` | AUTHEN_REQ |
| `0xE8` | AUTHEN_RES |
| `0xF0` | CLIENT_GET_CSERVER_LIST |
| `0x3A` | SLOT_ENTERGAME_NOTICE |
| `0x3B` | SLOT_RESULT_NOTICE |
| `0x3E` | REEL_CONFIG_NOTICE |
| `0x40` | SLOT_BUY_FEATURE |
| `0x44` | JP_INFO_NOTICE |
| `0x52` | JP_NOTICE_INFO |
| `0xA8` | BASE_INFO_BASE_NOTICE |

#### 判断为 `[本游戏独有]` 的依据

以下任一条件成立即标注为 `本游戏独有`：

- 协议 ID 不在上表（如 `0xFF DEBUG_COMMAND`）
- 协议虽在上表，但当前游戏在其基础上扩展了私有字段（如 `0x11` 带高低波 `iWave`、
  `0x31` 带游戏特有 BaseInfoNotice 扩展段、`0x41` 带 `lJpWin`/`iJpTpe` 等）
- GameMsgID.ts（而非 CommonMsgID.ts）中定义的 ID

**拿不准时，标注为 `本游戏独有`**，宁可保守，后续可手动调整。

---

### Step 4 — 为 receive handlers 添加日志

在每个未打桩的 handler 方法中，按以下步骤操作：

1. 在所有读取操作**之前**插入：`const _qc_pos0 = bytes.position;`
2. 在所有读取操作**之后**（`appEventBus.emit` 之前）插入：`const _qc_pos1 = bytes.position;`
3. 在 emit 之前调用 `QcNetLogger.log(...)`

**简单情形**（只有 `toClass`，无动态尾部）：

```typescript
const _qc_pos0 = bytes.position;
const res = new XxxDef();
MsgClassSerializer.toClass(bytes, res);
const _qc_pos1 = bytes.position;
QcNetLogger.log('receive', '0xNN', 'PROTO_NAME', '公用', QcNetLogger.hexDump(bytes, _qc_pos0, _qc_pos1), res);
appEventBus.emit(GameEventType.ON_XXX_MSG, res);
```

**有动态尾部**（`toClass` 后还有手动 `readByte` / `readInt`）：

```typescript
const _qc_pos0 = bytes.position;
const res = new XxxDef();
MsgClassSerializer.toClass(bytes, res);

// 动态读取
const items: number[] = [];
for (let i = 0; i < res.iCount; i++) {
    items.push(bytes.readByte());
}
const _qc_pos1 = bytes.position;

QcNetLogger.log('receive', '0xNN', 'PROTO_NAME', '本游戏独有',
    QcNetLogger.hexDump(bytes, _qc_pos0, _qc_pos1),
    { res, items });
appEventBus.emit(GameEventType.ON_XXX_MSG, res, items);
```

**特殊：handler 内有 bytes 替换逻辑（如 snapshot replay）**

`_qc_pos0` 必须放在 bytes 被替换**之后**、第一次读取**之前**：

```typescript
// snapshot 替换逻辑（可能会把 bytes 指向另一个 ByteArray）
if (IS_SNAPSHOT_REPLAY) {
    bytes = this.base64ToByteArray(base64);
}

// ← _qc_pos0 在这里，确保指向最终要读取的 bytes
const _qc_pos0 = bytes.position;
const res = new MainXxxDef();
MsgClassSerializer.toClass(bytes, res);
// ...
```

---

### Step 5 — 为 send methods 添加日志

在每个未打桩的 send 方法中，在调用 `send2Game()` / `send2Cent()` **之前**插入
`QcNetLogger.log()`，保留原有的 `LogUtils.warn` 等日志，**不得删除**：

```typescript
// 原有日志保留不动
LogUtils.warn(`[Socket][Game] >>> Send Msg: ...`);
// 追加 qc_test 日志
QcNetLogger.log('send', '0xNN', 'PROTO_NAME', '公用', 'N/A', req);
this._netMgr.send2Game(CommonMsgID.XXX_MSG, req);
```

> send 侧 bytes 固定传 `'N/A'`，因为序列化在 socket 内部进行，当前位置无法获取原始字节。

---

### Step 6 — 更新 import

为每个修改的文件添加 `QcNetLogger` import，路径按文件层级调整：

| 文件位置 | import 路径 |
|----------|------------|
| `game/net/*.ts` | `import { QcNetLogger } from "../../common/misc/QcNetLogger";` |
| `common/net/*.ts` | `import { QcNetLogger } from "../misc/QcNetLogger";` |

---

### Step 7 — ReadLints 验证

对所有修改过的文件运行 `ReadLints`，消除新增的 linter 错误后完成。

---

## QcNetLogger.ts 模板

```typescript
import { LogUtils } from "./LogUtils";
import { ByteArray } from "./ByteArray";

/**
 * QC 协议日志控制中心
 *
 * 统一管理所有 [qc_test] 协议日志的输出开关。
 * - LOG_ENABLED  : 总开关，false 时 log() 直接返回，不输出任何内容
 * - LOG_BYTES    : 是否输出原始字节 hex 字段
 * - LOG_CONTENT  : 是否输出解析后内容字段
 */
export class QcNetLogger {
    /** 总开关：false 时所有 [qc_test] 日志静默，不输出任何内容 */
    static LOG_ENABLED: boolean = true;

    /** 是否输出原始字节 hex：[bytes=01 02 03 ...] */
    static LOG_BYTES: boolean = false;

    /** 是否输出解析后内容：[content={...}] */
    static LOG_CONTENT: boolean = true;

    /**
     * 打印一条协议日志，格式：
     * [qc_test][send/receive][0xNN,PROTO_NAME][公用/本游戏独有][bytes=...][content=...]
     *
     * @param direction  'send' = 客户端发出；'receive' = 收到服务器消息
     * @param msgHex     协议号，如 '0x11'
     * @param msgName    协议宏名，如 'MAIN_GAME_START_REQ'
     * @param tag        '公用'=框架共享结构；'本游戏独有'=当前游戏特有字段/协议
     * @param bytes      receive 侧传 hexDump() 结果；send 侧传 'N/A'
     * @param content    反序列化后的内容对象，null 则不输出 content 字段
     */
    static log(
        direction: 'send' | 'receive',
        msgHex: string,
        msgName: string,
        tag: '公用' | '本游戏独有',
        bytes: string,
        content: object | null
    ): void {
        if (!QcNetLogger.LOG_ENABLED) return;
        const bytesStr = QcNetLogger.LOG_BYTES ? `[bytes=${bytes}]` : '';
        const contentStr = QcNetLogger.LOG_CONTENT && content !== null
            ? `[content=\n${QcNetLogger.stringifyCompactArray(content)}]`
            : '';
        LogUtils.warn(`[qc_test][${direction}][${msgHex},${msgName}][${tag}]${bytesStr}${contentStr}`);
    }

    /**
     * 截取 ByteArray 中 [start, end) 范围的原始字节，转为空格分隔的十六进制字符串。
     * 在 receive handler 中于所有读取操作前后各记录一次 bytes.position 来确定范围。
     */
    /**
     * 格式化 JSON：对象缩进展开，数组保持单行
     */
    private static stringifyCompactArray(content: object): string {
        const formatted = JSON.stringify(content, null, 2);
        return formatted.replace(/\[\s*\n([^[\]]*?)\n\s*\]/g, (_match, inner: string) => {
            const items = inner.split(',').map(s => s.trim());
            return `[${items.join(', ')}]`;
        });
    }

    static hexDump(bytes: ByteArray, start: number, end: number): string {
        const view = new Uint8Array(bytes.buffer);
        return Array.from(view.slice(start, end)).map(b => b.toString(16).padStart(2, '0')).join(' ');
    }
}
```

---

## 铁律（不可违反）

1. **先检查再生成**：每次执行前先 glob 确认 `QcNetLogger.ts` 是否存在，存在则不重新创建
2. **跳过已打桩**：含 `QcNetLogger.log(` 的方法直接跳过，不重复添加
3. **`_qc_pos0` 位置**：必须在第一次 bytes 读取之前，且在任何 bytes 替换逻辑之后
4. **动态尾部全覆盖**：`_qc_pos1` 要在**所有** readByte/readInt 之后，确保 bytes 字段包含完整消息
5. **content 对象完整**：有动态尾部时，将 `res` 和动态数据一起打包成对象传入，保证 content 信息完整
6. **ReadLints 最后验证**：所有文件修改后必须运行 ReadLints
7. **只做添加，不删除原有日志**：项目中已有的 `LogUtils.warn/info/error` 等日志一律保留，`QcNetLogger.log()` 作为追加行插入，不替换、不删除任何原有打印语句。删除原有 `Utils` import 等间接依赖也属于违规
8. **总开关 LOG_ENABLED**：`QcNetLogger.ts` 模板中必须包含 `static LOG_ENABLED: boolean = true`，`log()` 方法第一行检查 `if (!QcNetLogger.LOG_ENABLED) return;`
