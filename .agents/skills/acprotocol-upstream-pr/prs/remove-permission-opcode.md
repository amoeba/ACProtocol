**Title:** Character_RemovePlayerPermission: change the opcode to 0x021A

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The client sends `/permit remove` as `0x021A`, right after the `0x0219` of `/permit add`. The schema has `0x0220`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L371-L375

This changes the opcode, and moves the entries to their place by number. The field stays the same.

## Why this is right

The retail client's function for this, `Event_RemovePlayerPermission`, writes 538, which is `0x021A`. Both builds do.

I also typed `/permit remove Bob` in the retail client while it was connected to a test server. This is what it sent, from the opcode on:

```
1A020000 0300 426F62 000000
```

That's `0x021A`, and then the text `Bob`.

| Source | Says | Link |
|---|---|---|
| Retail client | Sends `0x021A`, and then the name | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L684447-L684466), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L699582-L699609) |
| Retail captures | Nobody used it: neither `0x021A` nor `0x0220` is there | Query below |
| ACE | Has `0x021A`, and reads one string | [`GameActionType.cs` L100](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/GameActionType.cs#L100), [`GameActionRemovePlayerPermission.cs` L7-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionRemovePlayerPermission.cs#L7-L13) |
| GDLE | Has `0x021A`, and reads one string | [`GameEnums.h` L4169](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4169), [`ClientEvents.cpp` L3378-L3380](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3378-3380) |
| Chorizite | Has the same bug: `0x0220` | [`protocol.xml` L380](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L380), [`protocol.xml` L7242](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7242) |

## What I'm not sure about

Nothing. The captures can't confirm it, but the client is what sends this message.

## Effect

Readers can now read this action, and code that sends it now sends the right one. In generated code, the value changes and the name doesn't.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE a AS
SELECT filename, size, hex(data[10:10]) || hex(data[9:9]) AS action,
       hex(data[11:12]) AS high,
       TRY_CAST('0x' || hex(data[14:14]) || hex(data[13:13]) AS UINTEGER) AS length
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER;
SELECT count(*) AS actions, count(DISTINCT filename) AS captures FROM a;
SELECT action, count(*) AS actions, count(DISTINCT filename) AS captures,
       count(*) FILTER (size = 12 + (2 + length + 3) // 4 * 4) AS exact_size
FROM a WHERE action IN ('0219', '021A', '0220') AND high = '0000' GROUP BY 1;
```

The result, over 4,257 captures, is that 120 of the 24,186,109 actions are `0x0219`, in 24 captures. There are no rows for the other two.

</details>
