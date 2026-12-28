**Title:** Add the S2C message 0xF7C2, whose purpose is unknown

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

Retail servers sent a message that the schema doesn't have, `0xF7C2`. The schema goes from `0xF7C1` to `0xF7CA`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L158-L159

This adds it as `Admin_UnknownF7C2`, with one `uint`. It's a placeholder name. The message is in the `Control` group, so this also changes that group's description from "C2S" to "Bidirectional".

## Why this is right

The retail captures have it 46 times, in 46 captures. It's always the same 8 bytes, the opcode and a 1:

```
C2F70000  opcode 0xF7C2
01000000  1
```

All 46 came from a server, in group 2 (`Control`). In each of those captures, it's the first message from that port of the server.

| Source | Says | Link |
|---|---|---|
| Retail client | Doesn't handle it: its list of opcodes goes from `0xF7C1` to `0xF7CA` too | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L395006-L395036) |
| Retail captures | 46 messages, all the same | Query below |
| ACE | Doesn't have it | [`GameMessageOpcode.cs` L67-L68](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/GameMessageOpcode.cs#L67-L68) |
| GDLE | Doesn't have it. `grep -rniE 'F7C2\|63426' Source` finds nothing | |
| Chorizite | Doesn't have it either | [`protocol.xml` L163-L164](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L163-L164) |

## What I'm not sure about

What it's for. All 46 were sent on Tuesdays between 13:01 and 13:04 UTC, on 4 different days, so it could have something to do with weekly maintenance. The field might not be a number, as it's always 1. If you know the real name, please use that instead.

## Effect

Readers that stop at unknown opcodes can now read this one. Generated code gets a new message, and nothing else changes.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE hit AS SELECT * FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7C2'::UINTEGER;
SELECT fragment_group, src_port, hex(data) AS data, dayname(ts) AS day, min(ts::TIME) AS earliest, max(ts::TIME) AS latest,
  count(*) AS messages, count(DISTINCT filename) AS captures, count(DISTINCT ts::DATE) AS days
FROM hit GROUP BY ALL;
-- Whether it's the first message from port 8001 in each of those captures
SELECT count(*) AS captures, count(*) FILTER (first_opcode = '0xF7C2'::UINTEGER) AS f7c2_is_first
FROM (SELECT arg_min(opcode, ts) AS first_opcode FROM read_ac_messages('**/*.pcap')
      WHERE problem IS NULL AND src_port = 8001 AND filename IN (SELECT filename FROM hit) GROUP BY filename);
```

The results, over 4,257 captures:

| Group | Port | Data | Day | Earliest | Latest | Messages | Captures | Days |
|---|---|---|---|---|---|---|---|---|
| 2 | 8001 | `C2F7000001000000` | Tuesday | 13:01:14 | 13:03:50 | 46 | 46 | 4 |

| Captures | It's the first message |
|---|---|
| 46 | 46 |

</details>
