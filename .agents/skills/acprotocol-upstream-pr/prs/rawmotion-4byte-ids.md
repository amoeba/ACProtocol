**Title:** RawMotionState: read the stance and the three commands as 4 bytes

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`CurrentStyle`, `ForwardCommand`, `SidestepCommand` and `TurnCommand` in `RawMotionState` are read as 2 bytes, but clients send 4. Everything after the first of them is misread:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6384-L6389

This changes all four to `uint`. They're full motion IDs, like `Motion` in `Movement_DoMovementCommand`.

## Why this is right

In the retail captures, 8,040,561 `Movement_MoveToState` messages have at least one of these fields. With 4 bytes for each, every message is exactly the right size. With 2, none are.

The values are motion IDs too. The most common `ForwardCommand` is `0x45000005`, which ACE has as `WalkForward` ([`MotionCommand.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L12)):

```csharp
WalkForward                     = 0x45000005,
```

| Source | Says | Link |
|---|---|---|
| Retail client | All four are an `unsigned int` in `RawMotionState`, and `UnPack` reads 4 bytes for each | [`acclient.h` L31372-L31386](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L31372-L31386), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L332996-L333009) |
| Retail captures | All 8,040,561 messages fit with 4 bytes, and none with 2 | Query below |
| ACE | Reads all four as a `uint` | [`RawMotionState.cs` L64-L79](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L64-L79) |
| GDLE | Reads all four as a `uint32_t` | [`Movement.cpp` L840-L878](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L840-878) |
| Chorizite | Has the same bug: reads all four as 2 bytes | [`RawMotionState.generated.cs` L95-L118](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L95-L118) |

`InterpertedMotionState` has fields with the same names, but those really are 2 bytes, so this doesn't change them.

## What I'm not sure about

Whether you'd like a named type instead of `uint`. The low 2 bytes are a `StanceMode` or a `Command`, which I say in the descriptions, but no enum in the schema has the full 4-byte IDs.

## Effect

`Movement_MoveToState` is read correctly when it has any of these fields. In generated code, the four fields change from `StanceMode` and `MovementCommand` to `uint`.

`CommandListLength` in the same type has a separate bug, which affects messages with queued commands. I'll send that as its own PR.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 fields, 8 bytes for each queued command, a 32-byte position, four 2-byte
-- sequences and a contact byte, padded to 4 bytes. 294 (0x126) is the stance and three commands
CREATE TEMP TABLE r AS SELECT size, f,
    ((16 + 4*bit_count(f & 2047) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_uint,
    ((16 + 4*bit_count(f & 2047) - 2*bit_count(f & 294) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_ushort,
    CASE WHEN f & 4 > 0 THEN u32(h, 16 + 4*bit_count(f & 3)) END AS forward
  FROM (SELECT size, h, u32(h, 12) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
        WHERE u32(h, 8) = '0xF61C'::UINTEGER);
SELECT f & 294 > 0 AS has_these_fields, count(*) AS messages, count(*) FILTER (size = as_uint) AS exact_as_uint,
  count(*) FILTER (size = as_ushort) AS exact_as_ushort FROM r GROUP BY ALL ORDER BY ALL;
SELECT printf('0x%08X', forward) AS forward, count(*) AS n FROM r WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 4;
```

The result, over 4,257 captures. It uses the correct number of queued commands.

| Has any of the four fields | Messages | Exact with 4 bytes | Exact with 2 bytes |
|---|---|---|---|
| Yes | 8,040,561 | 8,040,561 | 0 |
| No | 721,685 | 721,685 | 721,685 |

</details>
