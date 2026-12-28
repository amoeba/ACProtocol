**Title:** Communication_ChannelBroadcast: move SenderName from the C2S action to the S2C event

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`SenderName` is on the wrong side of `Communication_ChannelBroadcast`. The C2S action has it:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7118-L7122

The S2C event doesn't:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7539-L7542

This moves it, so neither is misread any more. Clients send only the channel and the message, and the server adds the sender's name.

## Why this is right

In the retail captures, all 6,218 of the C2S actions fit exactly with one string, and none with two. All 22,970 of the S2C events fit exactly with two, and none with one.

The retail client agrees. It sends a channel and one string, and it receives a channel, a string that it calls `senderName`, and then the message.

| Source | Says | Link |
|---|---|---|
| Retail client | Sends `i_chan` and `i_msg`. Receives a channel, `senderName` and `msg` | [C2S](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L700935-L700962), [S2C](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L701429-L701446) |
| Retail captures | One string in all of the actions, and two in all of the events | Query below |
| ACE | Reads a channel and one string. Writes a channel, the sender's name and the message | [`GameActionChatChannel.cs` L15-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionChatChannel.cs#L15-L16), [`GameEventChannelBroadcast.cs` L9-L11](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventChannelBroadcast.cs#L9-L11) |
| GDLE | The same | [`ClientEvents.cpp` L3055-L3058](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3055-3058), [`ChatMsgs.cpp` L127-L134](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ChatMsgs.cpp#L127-134) |
| Chorizite | Has the same bug: the name is in the action, and not in the event | [`protocol.xml` L7160-L7164](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7160-L7164), [`protocol.xml` L7581-L7584](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7581-L7584) |

## What I'm not sure about

Nothing. The sender's name can be empty. ACE leaves it empty in the copy that goes back to the sender.

## Effect

Both messages are now read correctly. In generated code, the action loses `SenderName`, and the event gains it before `Message`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- 0 after the end of the message
CREATE MACRO b(h, o) AS coalesce(TRY_CAST('0x' || substr(h, 2*o+1, 2) AS BIGINT), 0);
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Size of a string at o: its length (2 bytes) and text, padded to 4 bytes
CREATE MACRO str(h, o) AS 4*((2 + b(h,o) + 256*b(h,o+1) + 3) // 4);
CREATE MACRO chars(h, o) AS substr(h, 2*o+5, 2*(b(h,o) + 256*b(h,o+1)));
CREATE TEMP TABLE m AS SELECT filename, opcode = '0xF7B1'::UINTEGER AS action, size, hex(data) AS h
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated
  AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) IN ('47010000', 'C0020000'))
    OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = '47010000'));

-- The strings start at o, after 12 (action) or 16 (event) bytes of header and the channel
CREATE TEMP TABLE c AS SELECT *, CASE WHEN action THEN 16 ELSE 20 END AS o
FROM m WHERE action OR u32(h, 12) = 327;
SELECT action, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = o + str(h, o)) AS exact_with_one_string,
  count(*) FILTER (size > o + str(h, o) AND size = o + str(h, o) + str(h, o + str(h, o))) AS exact_with_two_strings
FROM c GROUP BY action ORDER BY action DESC;

-- Fellowship channel: compare the strings with names in Fellowship_UpdateFellow (0x02C0)
CREATE TEMP TABLE names AS SELECT DISTINCT filename, chars(h, 60) AS name FROM m WHERE NOT action AND u32(h, 12) = 704;
SELECT count(*) AS messages, count(*) FILTER (chars(h, o) = '') AS first_is_empty,
  count(*) FILTER ((filename, chars(h, o)) IN (FROM names)) AS first_is_a_fellow,
  count(*) FILTER ((filename, chars(h, o + str(h, o))) IN (FROM names)) AS second_is_a_fellow
FROM c WHERE NOT action AND u32(h, 16) = 2048;
```

The results, over 4,257 captures:

| Message | Messages | Captures | Exact with one string | Exact with two strings |
|---|---|---|---|---|
| C2S action | 6,218 | 253 | 6,218 | 0 |
| S2C event | 22,970 | 434 | 0 | 22,970 |

The second result checks which string is the sender, by comparing both with the members' names in the fellowship channel:

| Messages | First is empty | First is a member's name | Second is a member's name |
|---|---|---|---|
| 21,663 | 5,868 | 9,957 | 2 |

</details>
