**Title:** Trade: add the two lists of items at the end

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Trade`, which the client sends when a player accepts a trade, ends with two lists that the schema doesn't have:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6341-L6348

This adds them: `Items`, what the player offers, and `PartnerItems`, what the other player offers.

## Why this is right

The retail client's `Trade` has two lists, `_self_list` and `_partner_list`. Both are a `PackableList<ContentProfile>`, and `Trade::Pack` writes them last.

In the retail captures, all 335 of these messages are exactly the right size with both lists, and none are without them.

| Source | Says | Link |
|---|---|---|
| Retail client | `Trade` has both lists, and `Pack` writes them at the end | [`acclient.h` L37137-L37147](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37137-L37147), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L484946-L484949), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L482581-L482584) |
| Retail captures | All 335 messages fit with both lists, and none without them | Query below |
| ACE | Ignores everything after `PartnerAccepted` | [`GameActionAcceptTrade.cs` L11-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionAcceptTrade.cs#L11-L18) |
| GDLE | Doesn't read any of `Trade` | [`ClientEvents.cpp` L3310-L3318](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3310-3318) |
| Chorizite | Has the same bug: no lists | [`protocol.xml` L6383-L6390](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6383-L6390) |

## What I'm not sure about

Nothing.

## Effect

The fields before the lists are read as before. Generated code gets the two new fields.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO u32(d, i) AS ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UINTEGER::INTEGER;
WITH accepts AS (
  SELECT filename, size, data, u32(data, 41) AS offered
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'FA010000'
), lists AS (
  SELECT *, u32(data, 45 + 8 * offered) AS asked FROM accepts
)
SELECT count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 48 + 8 * offered + 8 * asked) AS fits_with_lists,
  count(*) FILTER (size = 40) AS fits_without,
  max(offered) AS most_offered, max(asked) AS most_asked
FROM lists;
```

The result, over 4,257 captures:

| Messages | Captures | Exact with the lists | Exact without them | Most items offered | Most items asked for |
|---|---|---|---|---|---|
| 335 | 109 | 335 | 0 | 48 | 48 |

The size is 12 bytes of header, 28 bytes of fields, and 4 bytes for each list with 8 for each item.

</details>
