**Title:** ContractTracker: change ContractStage to a uint

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`ContractStage` has the values 1 to 3. For a contract that counts something, such as kills, servers send 4 + the count instead, so the field can have almost any value:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6882

This makes the field a `uint` and explains the values in its text. The enum stays, for the names of 1 to 3.

## Why this is right

The retail client has it as an `unsigned int`. From 4 up, it subtracts 4 and shows the rest as progress.

In the retail captures, 47,230 of the 207,991 contracts have a stage from 4 to 54.

| Source | Says | Link |
|---|---|---|
| Retail client | `_contract_stage` is an `unsigned int`. 1 to 3 have their own text, and the rest show the progress | [`acclient.h` L37823-L37831](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37823-L37831), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L210738-L210747), [progress](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L210785-L210803) |
| Retail captures | Stages go up to 54 | Query below |
| ACE | Adds the progress to `ProgressCounter`, which is 4, and writes a `uint` | [`ContractTracker.cs` L9-L15](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L9-L15), [`ContractTracker.cs` L129](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L129), [`ContractTracker.cs` L141](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L141) |
| GDLE | Doesn't send contracts | |
| Chorizite | Has the same bug: the enum | [`protocol.xml` L2608-L2612](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2608-L2612), [`protocol.xml` L6924](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6924) |

## What I'm not sure about

Nothing about the values. If you'd rather keep the enum as the type, readers have to allow values that it doesn't have.

## Effect

The same bytes are read. In generated code, the field changes from `ContractStage` to `uint`.

This is next to the lines that #20 changes, so Git will report a conflict for the second one. I'll rebase it.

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

The third result, over 4,257 captures, has the stages. `0x0315` updates one contract, and `0x0314` has all of them.

| Message | Stage | Contracts | Highest stage |
|---|---|---|---|
| `0x0315` | 1 | 97,348 | 1 |
| `0x0315` | 2 | 30,229 | 2 |
| `0x0315` | 3 | 10,922 | 3 |
| `0x0315` | 4 or more | 40,280 | 54 |
| `0x0314` | 1 | 15,901 | 1 |
| `0x0314` | 2 | 4,087 | 2 |
| `0x0314` | 3 | 2,274 | 3 |
| `0x0314` | 4 or more | 6,950 | 54 |

</details>
