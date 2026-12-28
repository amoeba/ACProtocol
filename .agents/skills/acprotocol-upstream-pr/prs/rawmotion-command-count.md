**Title:** RawMotionState: change the mask of CommandListLength from 0xF8 to 0x1F

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`CommandListLength` in `RawMotionState` has the wrong mask, so it's 0 when there are fewer than 8 commands:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6377-L6379

This changes the mask to `0x1F`. It also corrects the description, which was about something else.

## Why this is right

The flags have 11 bits for the optional fields, and then a 5-bit number of commands. The retail client's debug symbols have exactly that: 11 one-bit flags, then `num_actions`, with 5 bits ([`acclient.h` L46474-L46488](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L46474-L46488)). So the count is `(Flags >> 11) & 0x1F`. `0xF8` drops the lowest 3 of those bits.

In the retail captures, 3,714 `Movement_MoveToState` messages have commands. All of them fit exactly with `0x1F`, and none with `0xF8`. For example, this one has flags `0x801`, so the count is 1:

```
01080000            Flags
02000000            CurrentHoldkey
8000 0180 0000803F  Command 0x80 (Laugh), sequence, speed 1.0
```

With `0xF8` the count is 0, and `Laugh` is read as the start of the position.

| Source | Says | Link |
|---|---|---|
| Retail client | `num_actions` is the 5 bits after 11 flags | [`acclient.h` L46474-L46488](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L46474-L46488), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L333086), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L333240) |
| Retail captures | All 3,714 messages with commands fit with `0x1F`, and none with `0xF8` | Query below |
| ACE | `PackedFlags >> 11` | [`RawMotionState.cs` L59-L60](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L59-L60) |
| GDLE | 11 one-bit flags, then `num_actions : 5` | [`Movement.h` L103-L114](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L103-114) |
| Chorizite | Has the same bug: `(Flags >> 11) & 0xF8` | [`RawMotionState.generated.cs` L31](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L31) |

## What I'm not sure about

Nothing. The captures never have more than 6 commands, so they don't show how wide the count is, but the client does.

## Effect

`Movement_MoveToState` messages with 1 to 7 queued commands, such as emotes, are now read correctly. No names or types change in generated code.

Most of these messages also need #17, which corrects the size of four other fields in this type. The query below uses the correct sizes.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 4-byte fields, 8 bytes for each queued command, a 32-byte position, four
-- 2-byte sequences and a contact byte, padded to 4 bytes
SELECT (f >> 11) & 31 AS new_count, (f >> 11) & 248 AS old_count, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*new_count + 3) // 4)*4) AS new_exact,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*old_count + 3) // 4)*4) AS old_exact,
  count(*) FILTER (f >> 16 > 0) AS flags_above_16_bits
FROM (SELECT filename, size, u32(h, 12) AS f
      FROM (SELECT filename, size, hex(data[1:16]) AS h FROM read_ac_messages('**/*.pcap')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
      WHERE u32(h, 8) = '0xF61C'::UINTEGER)
GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures:

| Commands | With `0xF8` | Messages | Captures | Exact with `0x1F` | Exact with `0xF8` |
|---|---|---|---|---|---|
| 0 | 0 | 8,758,532 | 3,467 | 8,758,532 | 8,758,532 |
| 1 | 0 | 2,211 | 364 | 2,211 | 0 |
| 2 | 0 | 242 | 53 | 242 | 0 |
| 3 | 0 | 146 | 26 | 146 | 0 |
| 4 | 0 | 144 | 16 | 144 | 0 |
| 5 | 0 | 157 | 13 | 157 | 0 |
| 6 | 0 | 814 | 13 | 814 | 0 |

</details>
