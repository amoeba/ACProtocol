**Title:** Character_ServerSaysAttemptFailed: move to the game events

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The schema has `Character_ServerSaysAttemptFailed` (`0x00A0`) as a message of its own, but servers send it as an event inside `Ordered_GameEvent` (`0xF7B0`):

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7913-L7916

This moves it to `GameEvent` and the game events. The fields stay the same.

The descriptions said that it's about giving an item. It's also sent when moving, wielding or dropping one fails, so I made them more general.

## Why this is right

The retail captures have it 34,422 times as an event, and never as a message of its own.

| Source | Says | Link |
|---|---|---|
| Retail client | Reads the same two fields. It uses the same code for events and for messages, so it doesn't show which one servers send | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394916-L394940) |
| Retail captures | All 34,422 are events | Query below |
| ACE | Sends it as an event, with the same fields | [`GameEventType.cs` L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L18), [`GameEventInventoryServerSaveFailed.cs` L7-L15](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventInventoryServerSaveFailed.cs#L7-L15) |
| GDLE | Sends it as an event, with the same fields | [`Player.cpp` L1281-L1288](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1281-1288), [`PacketController.cpp` L1002-L1011](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L1002-1011) |
| Chorizite | Has the same bug: a message of its own | [`protocol.xml` L87](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L87), [`protocol.xml` L7959-L7962](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7959-L7962) |

## What I'm not sure about

Nothing.

## Effect

Readers can now read this event. In generated code, the type moves from the messages to the events, so code that handles it as a message needs to change.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT opcode = '0xF7B0'::UINTEGER AS event, count(*) AS messages,
  count(DISTINCT filename) AS captures, min(size), max(size)
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated
  AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'A0000000')
    OR opcode = '0x00A0'::UINTEGER)
GROUP BY event;
```

The result, over 4,257 captures. There's no row for messages of their own, as there are none.

| Event | Messages | Captures | Size |
|---|---|---|---|
| Yes | 34,422 | 1,263 | 24, all of them |

The 24 bytes are 16 of header and 8 for the two fields.

</details>
