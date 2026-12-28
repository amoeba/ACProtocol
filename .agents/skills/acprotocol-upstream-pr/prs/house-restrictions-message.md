**Title:** House_UpdateRestrictions: move from the game events to the messages

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The schema has `House_UpdateRestrictions` (`0x0248`) as an event inside `Ordered_GameEvent` (`0xF7B0`), but retail servers sent it as a message of its own:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7664-L7668

This moves it to `S2CMessage` and the server's messages. The fields stay the same. The text notes that ACE sends it as an event.

## Why this is right

The retail captures have it 122 times as a message of its own, and never as an event. Each one is exactly the size of these fields.

| Source | Says | Link |
|---|---|---|
| Retail client | Handles it. It uses the same code for events and for messages, so it doesn't show which one servers send | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394596-L394598) |
| Retail captures | All 122 are messages of their own | Query below |
| ACE | **Sends it as an event,** with the same fields. As above, the client accepts both | [`GameEventType.cs` L67](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L67), [`GameEventHouseUpdateRestrictions.cs` L7-L17](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventHouseUpdateRestrictions.cs#L7-L17) |
| GDLE | Doesn't send it | |
| Chorizite | Has the same bug: an event | [`protocol.xml` L238](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L238), [`protocol.xml` L7706-L7710](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7706-L7710) |

## What I'm not sure about

Whether you want the schema to follow the retail servers here. **Traffic from ACE has this as an event, and this change stops describing that.** I can keep both if you prefer.

## Effect

Readers can now read this message from retail servers. In generated code, the type moves from the events to the messages, so code that handles it as an event needs to change.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE r AS
  SELECT filename, size, opcode = '0xF7B0'::UINTEGER AS event, data,
    ('0x' || hex(data[23:23]) || hex(data[22:22]))::INT AS guests
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated
    AND (opcode = '0x0248'::UINTEGER OR (opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '48020000'));

-- 25 bytes, and 8 for each player in the list
SELECT event, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 25 + 8 * guests) AS exact, min(size), max(size), min(guests), max(guests),
  count(*) FILTER (hex(data[10:13]) = '02000010') AS version
FROM r GROUP BY event;
```

The result, over 4,257 captures. There's no row for events, as there are none.

| Event | Messages | Captures | Exact | Size | Players in the list |
|---|---|---|---|---|---|
| No | 122 | 55 | 122 | 25 to 353 | 0 to 41 |

</details>
