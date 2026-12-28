**Title:** InterpretedMotionState: use Command for the three commands, instead of MovementCommand

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`ForwardCommand`, `SidestepCommand` and `TurnCommand` in `InterpertedMotionState` use `MovementCommand`. It only has 9 values, for walking, running and turning:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2333-L2343

Servers also send other motions there, such as dying and casting a spell. This changes the three fields to `Command`, which has all of them. Both enums are 2 bytes.

## Why this is right

In the retail captures, 4,639,654 of 15,953,195 forward commands aren't in `MovementCommand`. Every one of them is in `Command`. The most common are `0xD3` `CastSpell`, `0x11` `Dead`, `0x33` `MagicRecoilMissile` and `0x16` `Reload`.

The retail client doesn't limit them either. It reads each of the three as 2 bytes and looks it up in its table of all 412 motions.

| Source | Says | Link |
|---|---|---|
| Retail client | `InterpretedMotionState::UnPack` looks up all three in `command_ids`, the full table | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L333337-L333362), [the table](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L39574), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L333485-L333510) |
| Retail captures | 29% of forward commands aren't in `MovementCommand`, and none are missing from `Command` | Query below |
| ACE | All three are a `MotionCommand`, its full list | [`InterpretedMotionState.cs` L19-L21](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L19-L21) |
| GDLE | Looks up all three in its full list | [`Movement.cpp` L1233-L1246](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L1233-1246) |
| Chorizite | Has the same bug: all three are a `MovementCommand` | [`protocol.xml` L6544-L6550](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6544-L6550) |

## What I'm not sure about

The captures only show that `ForwardCommand` needs this. Every sidestep and turn command in them is in `MovementCommand`. I changed those two as well because the client reads all three in the same way.

## Effect

The same bytes are read. In generated code, the type of the three fields changes from `MovementCommand` to `Command`. The 9 values they share have the same names in both.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u16(h, o) AS b(h,o) + 256*b(h,o+1);
CREATE MACRO u32(h, o) AS u16(h,o) + 65536*u16(h,o+2);
-- Movement type 0. The flags are at 20, then the 2-byte stance and commands
CREATE TEMP TABLE m AS SELECT size,
    CASE WHEN f & 2 > 0 THEN u16(h, 24 + 2*(f & 1)) END AS forward,
    CASE WHEN f & 8 > 0 THEN u16(h, 24 + 2*bit_count(f & 3)) END AS sidestep,
    CASE WHEN f & 32 > 0 THEN u16(h, 24 + 2*bit_count(f & 11)) END AS turn,
    -- Three speeds, 8 bytes for each queued command, padding, then the object to stick to
    ((24 + 2*bit_count(f & 43) + 4*bit_count(f & 84) + 8*((f >> 7) & 127) + 3) // 4)*4 + 4*(b(h, 17) & 1) AS expected
  FROM (SELECT size, h, u32(h, 20) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER AND size >= 24)
        WHERE b(h, 16) = 0);
SELECT count(*) AS messages, count(*) FILTER (size = expected) AS exact FROM m;
-- MovementCommand has 9 values. Command has every value from 0 to 0x197 (407)
SELECT field, count(*) AS n, count(*) FILTER (v NOT IN (1, 2, 5, 6, 7, 13, 14, 15, 16)) AS not_in_movement_command,
  count(*) FILTER (v > 407) AS not_in_command
FROM (SELECT unnest(['forward', 'sidestep', 'turn']) AS field, unnest([forward, sidestep, turn]) AS v FROM m)
WHERE v IS NOT NULL GROUP BY field ORDER BY field;
SELECT printf('0x%02X', forward) AS forward, count(*) AS n FROM m WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 6;
```

The result, over 4,257 captures. The layout in the query fits all 42,571,551 messages exactly.

| Field | Messages with it | Not in `MovementCommand` | Not in `Command` |
|---|---|---|---|
| `ForwardCommand` | 15,953,195 | 4,639,654 | 0 |
| `SidestepCommand` | 4,905,296 | 0 | 0 |
| `TurnCommand` | 6,251,381 | 0 | 0 |

</details>
