**Title:** Trade_AddToTrade: add the missing slot, and correct the descriptions

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Trade_AddToTrade` ends with 4 bytes that the schema doesn't have. Its descriptions are about removing an item, like those of `Trade_RemoveFromTrade`, which is next:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7626-L7629

This adds the last field, `Slot`, and makes the descriptions say that an item is added.

## Why this is right

The retail client reads three values from this message. It calls them `item`, `id` and `loc`, for the item, the side and the location.

In the retail captures, all 16,153 of these messages have the 4 bytes.

| Source | Says | Link |
|---|---|---|
| Retail client | `Handle_Trade__Recv_AddToTrade` takes `item`, `id` and `loc` | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L710068-L710073), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L410684), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L694699-L694704) |
| Retail captures | All 16,153 messages have a third value | Query below |
| ACE | Writes a third `uint`, with the comment "location / slot" | [`GameEventAddToTrade.cs` L10-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventAddToTrade.cs#L10-L12) |
| GDLE | Writes a third `uint32_t` | [`TradeManager.cpp` L95-L106](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L95-106) |
| Chorizite | Has the same bug: no third field, and the same descriptions | [`protocol.xml` L7668-L7671](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7668-L7671) |

## What I'm not sure about

The value is 0 in every capture, and ACE and GDLE always write 0, so nothing shows a server using it.

## Effect

The two fields that were already there are read as before. Generated code gets the new field, and a server that writes this message now writes all of it.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT size, hex(data[21:24]) AS side, hex(data[25:28]) AS slot,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '00020000'
GROUP BY ALL ORDER BY messages DESC;
```

The result, over 4,257 captures. 28 bytes are 16 of header and three fields. Without the slot, it would be 24.

| Size | Side | Slot | Messages | Captures |
|---|---|---|---|---|
| 28 | `02000000` | `00000000` | 14,163 | 101 |
| 28 | `01000000` | `00000000` | 1,990 | 135 |

</details>
