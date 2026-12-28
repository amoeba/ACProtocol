**Title:** Fellowship_UpdateFellow: add the missing ID of the member

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Fellowship_UpdateFellow` starts with the ID of the member that it's about. The schema doesn't have it, so the whole message is read 4 bytes early:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7765-L7768

This adds it as the first field, `ObjectId`.

## Why this is right

The retail client reads an ID, then the `Fellow`, then the update type.

In the retail captures, all 116,609 of these messages are exactly the right size with the ID, and none are without it. All of them start with a player's ID.

| Source | Says | Link |
|---|---|---|
| Retail client | `DispatchUI_UpdateFellow` reads 4 bytes before the `Fellow`. `Handle_Fellowship__UpdateFellow` calls them `id` | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L703511-L703520), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L405830), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L688219-L688226) |
| Retail captures | All 116,609 messages fit with the ID, and none without it | Query below |
| ACE | Writes the member's ID, then the fellow | [`GameEventFellowshipUpdateFellow.cs` L13-L28](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventFellowshipUpdateFellow.cs#L13-L28) |
| GDLE | The same | [`FellowshipManager.cpp` L337-L340](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/FellowshipManager.cpp#L337-340) |
| Chorizite | Has the same bug: no ID | [`protocol.xml` L7807-L7810](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7807-L7810) |

## What I'm not sure about

Nothing.

## Effect

The message is now read correctly. Before, every field in it was wrong. Generated code gets the new field.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Size of a string at o: its length (2 bytes) and text, padded to 4 bytes
CREATE MACRO str(h, o) AS 4*((2 + b(h,o) + 256*b(h,o+1) + 3) // 4);
CREATE TEMP TABLE m AS SELECT filename, size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'C0020000';

-- Fellowship_UpdateFellow: 16 bytes of header, the ID if there is one, 10 uints, the name, then the type.
-- Player IDs are 0x50000000 to 0x5FFFFFFF
SELECT count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 16 + 4 + 40 + str(h, 60) + 4) AS exact_with_id,
  count(*) FILTER (size = 16 + 40 + str(h, 56) + 4) AS exact_without_id,
  count(*) FILTER (b(h, 19) // 16 = 5) AS starts_with_player_id,
  count(*) FILTER (u32(h, size - 4) IN (1, 2, 3)) AS ends_with_update_type
FROM m;
```

The result, over 4,257 captures:

| Messages | Captures | Exact with the ID | Exact without it | Starts with a player's ID | Ends with an update type |
|---|---|---|---|---|---|
| 116,609 | 411 | 116,609 | 0 | 116,609 | 116,609 |

</details>
