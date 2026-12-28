**Title:** Fellowship_Quit (S2C): change the field from a bool to the ID of the member who left

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The S2C message `Fellowship_Quit` has a `bool` named `Disband`, like the C2S action with the same name. The server really sends the ID of the member who left:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7442-L7444

This changes the field to an `ObjectId`. The C2S action is a `bool`, and stays as it is.

## Why this is right

The retail client calls this value `quitter`. If it's the player's own ID, the client deletes its fellowship. Otherwise, it removes that member.

In the retail captures, all 1,558 of these messages have a player's ID there, and none have 0 or 1.

| Source | Says | Link |
|---|---|---|
| Retail client | `Handle_Fellowship__Quit` compares it with the player's ID, and removes that member | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L406925-L406945), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L407124-L407144) |
| Retail captures | All 1,558 have a player's ID | Query below |
| ACE | Writes the player's ID | [`GameEventFellowshipQuit.cs` L5-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventFellowshipQuit.cs#L5-L9) |
| GDLE | Writes `quitter_id` | [`FellowshipManager.cpp` L439-L443](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/FellowshipManager.cpp#L439-443) |
| Chorizite | Has the same bug: the same `bool` | [`protocol.xml` L7484-L7486](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7484-L7486) |

## What I'm not sure about

Nothing.

## Effect

The same 4 bytes are read, but now as an ID. In generated code, S2C `Fellowship_Quit` has `ObjectId` instead of `Disband`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
CREATE TEMP TABLE m AS SELECT filename, size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'A3000000';

-- Fellowship_Quit: 16 bytes of header, then one value
SELECT count(*) AS messages, count(DISTINCT filename) AS captures, count(*) FILTER (size = 20) AS size_20,
  count(*) FILTER (b(h, 19) // 16 = 5) AS player_id, count(*) FILTER (u32(h, 16) IN (0, 1)) AS boolean
FROM m;
```

The result, over 4,257 captures. Player IDs are `0x50000000` to `0x5FFFFFFF`.

| Messages | Captures | Size is 20 | A player's ID | 0 or 1 |
|---|---|---|---|---|
| 1,558 | 309 | 1,558 | 1,558 | 0 |

</details>
