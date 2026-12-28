**Title:** EndTradeReason: add Unknown1 (0x1), which ACE and GDLE send

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`EndTradeReason` doesn't have `0x1`, which ACE and GDLE send:

https://github.com/ACClientLib/ACProtocol/blob/1263dbe4ba204335dc7860b72f309013db79d8f9/protocol.xml#L2533-L2538

This adds it as `Unknown1`. **No retail capture has this value,** so it's only here for reading traffic from emulators, and its text says so.

## Why this is right

ACE sends it for every trade that closes normally. A reader that rejects unknown values can't read those messages.

| Source | Says | Link |
|---|---|---|
| ACE | Has it as `Normal`, and it's the default reason | [`EndTradeReason.cs` L5](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EndTradeReason.cs#L5), [`Player_Trade.cs` L104](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Player_Trade.cs#L104) |
| GDLE | Sends it when the players are too far apart | [`TradeManager.cpp` L332](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L332) |
| Retail captures | None of the 496 closed trades has it | Query below |
| Chorizite | Doesn't have it either | [`protocol.xml` L2570-L2574](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2570-L2574) |

## What I'm not sure about

- **The name:** `Unknown1` is mine. ACE's name, `Normal`, is already used for 0 here, and GDLE uses the value for something else.
- **Retail servers:** nothing shows that they ever sent it.

## Effect

The same bytes are read. Generated code gets one more value. Chorizite compiles with it.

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
| `0x451` (`TradeClosed`) | 20 | 348 | 182 |
| `0x2` (`EnteredCombat`) | 20 | 148 | 102 |

</details>
