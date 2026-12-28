**Title:** StanceMode: add Invalid (0)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`StanceMode` starts at `0x3C`, but retail servers sometimes sent 0:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2315-L2316

This adds 0, as `Invalid`.

## Why this is right

The stance is the low 2 bytes of a motion's ID. The retail client looks up the full ID in a table, and the first entry, for 0, is `0x80000000`. ACE calls that `Invalid` ([`MotionStance.cs` L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L9)):

```csharp
Invalid             = 0x80000000,
```

Retail servers sent it in 31 `Movement_SetObjectMovement` messages. In one capture, the client sent the stance `0x80000000` first, and the server's first 0 came back 0.12 seconds later.

| Source | Says | Link |
|---|---|---|
| Retail client | `MovementManager::unpack_movement` looks up the 2-byte stance in a table where 0 is `0x80000000` | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L339353-L339357), [the table](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L40005-L40007) |
| Retail captures | 31 messages have stance 0, in 2 captures | Query below |
| ACE | `Invalid` is `0x80000000` in `MotionStance`, and 0 in `StanceMode` | [`MotionStance.cs` L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L9), [`StanceMode.cs` L8](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/StanceMode.cs#L8) |
| GDLE | Uses the same kind of table, where 0 is `0x80000000` | [`MovementManager.cpp` L214](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/MovementManager.cpp#L214), [`Movement.cpp` L277-L279](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L277-279) |
| Chorizite | Has the same bug: `StanceMode` starts at `0x3C` | [`protocol.xml` L2361-L2362](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2361-L2362) |

## What I'm not sure about

It's rare, with only 31 messages in 2 captures. The name comes from ACE, as the client's table only has numbers.

## Effect

The same bytes are read. Readers that reject unknown enum values can now read these messages.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
SELECT parse_filename(filename) AS capture, printf('0x%X', opcode) AS opcode, min(ts) AS earliest, max(ts) AS latest, count(*) AS messages
FROM (SELECT filename, ts, opcode, hex(data) AS h FROM read_ac_messages('**/*.pcap')
      WHERE problem IS NULL AND NOT repeated AND opcode IN ('0xF7B1'::UINTEGER, '0xF74C'::UINTEGER) AND size >= 24)
WHERE CASE WHEN opcode = '0xF74C'::UINTEGER THEN b(h, 18) + b(h, 19) = 0      -- MovementData's stance
  ELSE u32(h, 8) = '0xF61C'::UINTEGER AND u32(h, 12) & 2 > 0                  -- MoveToState with a stance
    AND u32(h, 16 + 4*(u32(h, 12) & 1)) = '0x80000000'::UINTEGER END
GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures. `0xF7B1` is the client's `Movement_MoveToState`, and `0xF74C` is the server's `Movement_SetObjectMovement`.

| Capture | Opcode | Earliest | Latest | Messages |
|---|---|---|---|---|
| `pkt_2017-1-21_1485041652_log` | `0xF74C` | 2017-01-22 00:09:36.529 | 2017-01-22 00:09:36.529 | 1 |
| `pkt_2017-1-30_1485772621_log` | `0xF74C` | 2017-01-30 10:38:34.852 | 2017-01-30 10:38:46.318 | 30 |
| `pkt_2017-1-30_1485772621_log` | `0xF7B1` | 2017-01-30 10:38:34.737 | 2017-01-30 10:38:46.177 | 20 |

</details>
