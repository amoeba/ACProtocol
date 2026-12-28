**Title:** EndTradeReason: add TradeClosed (0x451)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

Retail servers ended most trades with a reason that `EndTradeReason` doesn't have, `0x451`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2524-L2528

This adds it as `TradeClosed`, and says in the text where that name is from.

## Why this is right

In the retail captures, 348 of the 496 `Trade_CloseTrade` messages have it. The other 148 have `0x2`, `EnteredCombat`.

The name comes from `WeenieError` in this schema, which has the same number:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L806

| Source | Says | Link |
|---|---|---|
| Retail client | Passes the reason on without testing it, so it doesn't settle the name | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L410647-L410674) |
| Retail captures | 348 of 496 messages have `0x451` | Query below |
| ACE | **Doesn't send this reason.** It sends 1 for a normal close, and `WeenieError.TradeClosed` (`0x451`) as a separate message | [`EndTradeReason.cs` L3-L8](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EndTradeReason.cs#L3-L8), [`WeenieError.cs` L481](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L481) |
| GDLE | **Doesn't send this reason.** Its default is `0x51` | [`TradeManager.h` L10](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.h#L10) |
| Chorizite | Has the same bug: only 0, 2 and `0x51` | [`protocol.xml` L2570-L2574](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2570-L2574) |

ACE and GDLE can send something else because the client shows the same text for every reason.

## What I'm not sure about

The name. It rests on `WeenieError` having the same number, which also fits what happened. `0x51` might be this number cut short to one byte, as no capture has it, but I've left it alone.

## Effect

The same bytes are read. Readers that reject unknown enum values can now read these messages.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT '0x' || hex(data[20:20]) || hex(data[19:19]) || hex(data[18:18]) || hex(data[17:17]) AS reason,
  size, count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'FF010000'
GROUP BY ALL ORDER BY messages DESC;
```

The result, over 4,257 captures:

| Reason | Size | Messages | Captures |
|---|---|---|---|
| `0x00000451` | 20 | 348 | 182 |
| `0x00000002` | 20 | 148 | 102 |

</details>
