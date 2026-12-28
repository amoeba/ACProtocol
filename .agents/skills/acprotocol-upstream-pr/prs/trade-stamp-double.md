**Title:** Trade, Trade_RegisterTrade: change the stamp to a double

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The server gives each trade a stamp in `Trade_RegisterTrade`, and the client sends it back in `Trade`. The schema has it as a `long` in one and a `ulong` named `Sequence` in the other:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7618

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6343

It's a `double`: a time in seconds. This changes both, and names both `Stamp`.

## Why this is right

The retail client has it as an 8-byte floating point number, which it calls `_stamp`.

The retail captures show that it's a time. As a `double`, it goes up by almost exactly 1 for each second that passes, on all 9 servers. These are the five trades of one capture:

| Seconds since the last one | As a `double` | Went up by | As a `long` |
|---|---|---|---|
| | 535959209.247 | | 4737771512159751696 |
| 277.160 | 535959486.420 | 277.172 | 4737771516809933340 |
| 23.922 | 535959510.342 | 23.923 | 4737771517211288236 |
| 8.250 | 535959518.623 | 8.281 | 4737771517350214970 |
| 104.534 | 535959623.108 | 104.485 | 4737771519103175221 |

| Source | Says | Link |
|---|---|---|
| Retail client | `_stamp` is a floating point number in `Trade`, and it reads one from `Trade_RegisterTrade` | [`acclient.h` L37137-L37147](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37137-L37147), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L710136-L710140), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L410605) |
| Retail captures | Counts seconds as a `double` | Query below |
| ACE | Reads a `double` | [`GameActionAcceptTrade.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionAcceptTrade.cs#L12) |
| GDLE | Sends its current time as a `double` | [`TradeManager.cpp` L15-L21](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L15-21) |
| Chorizite | Has the same bug: a `ulong` and a `long` | [`protocol.xml` L6385](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6385), [`protocol.xml` L7660](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7660) |

## What I'm not sure about

Nothing.

## Effect

The same 8 bytes are read, but as a `double`. In generated code, both fields change type, and `Trade.Sequence` becomes `Trade.Stamp`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO u64(d, i) AS ('0x' || hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;
-- The value of a double from its bits.
CREATE MACRO f64(b) AS (1 + (b % 4503599627370496) / 4503599627370496.0::DOUBLE) * pow(2, (b // 4503599627370496) - 1023);
CREATE TEMP TABLE m AS
  SELECT filename, ts, opcode = '0xF7B0'::UINTEGER AS registers,
    CASE WHEN registers THEN u64(data, 25) ELSE u64(data, 17) END AS stamp
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'FD010000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'FA010000'));
SELECT min(f64(stamp)), max(f64(stamp)), count(*) FROM m WHERE registers;
-- The trades of one capture, one after another, with both types.
SELECT round(epoch(ts) - epoch(lag(ts) OVER w), 3) AS seconds,
  round(f64(stamp), 3) AS as_double, round(f64(stamp) - lag(f64(stamp)) OVER w, 3) AS double_diff,
  stamp AS as_long, stamp::HUGEINT - lag(stamp) OVER w AS long_diff
FROM m WHERE registers AND filename = (
  SELECT filename FROM m WHERE registers GROUP BY 1 HAVING count(*) BETWEEN 4 AND 6 ORDER BY 1 LIMIT 1
) WINDOW w AS (ORDER BY ts);
-- How much the stamps go up in each second, on each server.
SELECT split_part(filename, '/', -2) AS server, count(*) AS trades,
  round(regr_slope(f64(stamp), epoch(ts)), 6) AS per_second
FROM m WHERE registers GROUP BY ALL ORDER BY server;
WITH last AS (
  SELECT *, last_value(CASE WHEN registers THEN stamp END IGNORE NULLS) OVER (PARTITION BY filename ORDER BY ts) AS registered FROM m
)
SELECT count(*) AS accepts, count(registered) AS after_register, count(*) FILTER (stamp = registered) AS same_stamp,
  count(*) FILTER (stamp = 13830554455654793216) AS minus_one
FROM last WHERE NOT registers;
```

The third result, over 4,257 captures, is how much the stamp goes up in a second on each server:

| Server | Trades | Per second |
|---|---|---|
| Darktide | 18 | 0.999715 |
| Frostfell | 136 | 0.999091 |
| Harvestgain | 120 | 0.999133 |
| Leafcull | 28 | 0.999557 |
| Morningthaw | 32 | 0.999456 |
| Solclaim | 40 | 0.999462 |
| Thistledown | 17 | 0.999512 |
| Verdantine | 103 | 0.999806 |
| WintersEbb | 9 | 0.999494 |

The fourth is about the stamps that clients send back. 327 of 335 are the same as the last one from the server. 6 are -1, and 2 are from captures that started during a trade.

</details>
