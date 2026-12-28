**Title:** ContractTracker: change the two times to double

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`TimeWhenDone` and `TimeWhenRepeats` are seconds as a `double`, but the schema has them as a `long`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6883-L6884

Both are 8 bytes, so nothing else moves. But every time that isn't 0 is read as a huge number. For example, 417,399 seconds becomes 4,690,914,472,682,848,256.

## Why this is right

The retail client has both as an 8-byte floating point number, `_time_when_done` and `_time_when_repeats`.

In the retail captures, every `TimeWhenRepeats` that isn't 0 is a whole number of seconds when read as a `double`, and at most a week. `TimeWhenDone` is rarely used, and goes from 11 to 2,400.

| Source | Says | Link |
|---|---|---|
| Retail client | Both are a floating point number in `CContractTracker` | [`acclient.h` L37823-L37831](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37823-L37831), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L210757-L210759) |
| Retail captures | Sensible times as a `double` | Query below |
| ACE | Writes a `double` for both | [`ContractTracker.cs` L142-L143](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L142-L143) |
| GDLE | Doesn't send contracts | |
| Chorizite | Has the same bug: a `long` | [`protocol.xml` L6925-L6926](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6925-L6926) |

## What I'm not sure about

Nothing.

## Effect

The same 8 bytes are read, but as a `double`. In generated code, both fields change type.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- little-endian numbers in a blob, counted from 1
CREATE MACRO u32(d, i) AS
  ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;
CREATE MACRO f64(d, i) AS unhex(
  hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) ||
  hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::BIT::DOUBLE;

CREATE TEMP TABLE messages AS
  SELECT filename, size, data, hex(data[13:14]) = '1403' AS is_table
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('14030000', '15030000');

-- a table has the number of trackers in 2 bytes, 2 bytes of buckets, and 32 bytes for each tracker with its key
SELECT is_table, count(*) AS messages, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (is_table AND size = 20 + 32 * (u32(data, 17) & 65535)) AS exact_tables,
  count(*) FILTER (NOT is_table AND u32(data, 45) <= 1 AND u32(data, 49) <= 1) AS updates_with_two_bools
FROM messages GROUP BY is_table;

-- a tracker is 28 bytes: version, contract, stage and two times
CREATE TEMP TABLE trackers AS
  SELECT is_table, u32(data, start) AS version, u32(data, start + 4) AS contract, u32(data, start + 8) AS stage,
    f64(data, start + 12) AS done, f64(data, start + 20) AS repeats
  FROM (
    SELECT is_table, data, 17 AS start FROM messages WHERE NOT is_table
    UNION ALL
    SELECT is_table, data, unnest(range(0, (u32(data, 17) & 65535)::INT)) * 32 + 25 AS start FROM messages WHERE is_table);

SELECT is_table, count(*) AS trackers, count(*) FILTER (done = 0) AS done_0, count(*) FILTER (repeats = 0) AS repeats_0,
  min(done) FILTER (done <> 0) AS done_from, max(done) AS done_to,
  min(repeats) FILTER (repeats <> 0) AS repeats_from, max(repeats) AS repeats_to,
  count(*) FILTER (repeats <> 0 AND repeats = round(repeats)) AS whole_repeats
FROM trackers GROUP BY is_table;

SELECT is_table, least(stage, 4) AS stage_up_to_4, count(*) AS trackers, max(stage) AS highest,
  count(*) FILTER (repeats <> 0) AS with_repeats, count(*) FILTER (done <> 0) AS with_done
FROM trackers GROUP BY ALL ORDER BY ALL;
```

The second result, over 4,257 captures, has the times. `0x0315` updates one contract, and `0x0314` has all of them.

| Message | Contracts | `TimeWhenDone` isn't 0 | From | To | `TimeWhenRepeats` isn't 0 | From | To | Whole numbers |
|---|---|---|---|---|---|---|---|---|
| `0x0315` | 178,779 | 27 | 11 | 2,400 | 4,737 | 51 | 597,600 | 4,737 |
| `0x0314` | 29,212 | 0 | | | 661 | 458 | 592,232 | 661 |

</details>
