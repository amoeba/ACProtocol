**Title:** Combat notifications: change DamagePercent to a double and AttackConditionsMask to a ulong

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The two messages about a hit, `Combat_HandleAttackerNotificationEvent` and `Combat_HandleDefenderNotificationEvent`, are 8 bytes longer than the schema says. `DamagePercent` is 8 bytes, not 4, so everything after it is misread:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7571-L7574

`AttackConditions`, at the end, is 8 bytes too:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2480

No other message uses `AttackConditionsMask`.

## Why this is right

All 1,633,018 of these messages in the retail captures are exactly the right size with this change, and none are without it.

The damage divided by the percentage is the health of whoever was hit, so it should be a whole number. With a `double`, it is in every message that has damage.

| Source | Says | Link |
|---|---|---|
| Retail client | Reads the percentage as 8 bytes. **It reads only the first 4 bytes of the conditions,** the last field, and passes them on as an `__int64` | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394701-L394725), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394728-L394756), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L408294), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L409442) |
| Retail captures | All messages fit with this change, and none without it | Query below |
| ACE | Writes a `double` and a `ulong` in both | [`GameEventAttackerNotification.cs` L11-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventAttackerNotification.cs#L11-L16), [`GameEventDefenderNotification.cs` L12-L19](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventDefenderNotification.cs#L12-L19) |
| GDLE | Writes a `double` in both. The conditions are 8 bytes in both, as a `uint64_t` in the first, and a `uint32_t` and a 0 in the second | [`Player.cpp` L1205-L1216](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1205-1216), [`Player.cpp` L1222-L1235](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1222-1235) |
| Chorizite | **Already has the `double`.** Has the same bug for the conditions | [`protocol.xml` L7613](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7613), [`protocol.xml` L7621](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7621), [`protocol.xml` L2526](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2526) |

## What I'm not sure about

The last 4 bytes are always 0 in the captures. So they show that the conditions take 8 bytes, but not that it's one number. That's from the client's handlers, ACE and GDLE.

## Effect

Both messages are read correctly. In generated code, `DamagePercent` becomes a `double`, and `AttackConditionsMask` gets 64 bits.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- a little-endian double or uint of a blob, counted from 1
CREATE MACRO f64(d, i) AS unhex(
  hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) ||
  hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::BIT::DOUBLE;
CREATE MACRO u32(d, i) AS
  ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;

WITH events AS (
  SELECT data, size,
    hex(data[14:14]) || hex(data[13:13]) AS event,
    -- the type of damage comes after the text: its length, its bytes and the padding
    17 + (('0x' || hex(data[18:18]) || hex(data[17:17]))::INT + 2 + 3) // 4 * 4 AS start
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('B1010000', 'B2010000')
), parts AS (
  SELECT event,
    size - start + 1 AS rest,
    CASE event WHEN '01B1' THEN 20 ELSE 24 END AS old_layout,
    CASE event WHEN '01B1' THEN 28 ELSE 32 END AS new_layout,
    f64(data, start + 4) AS percent,
    u32(data, start + 12) AS damage,
    u32(data, size - 7) AS conditions,
    u32(data, size - 3) AS upper_half
  FROM events
)
SELECT event, count(*) AS messages,
  count(*) FILTER (rest = old_layout) AS fit_old,
  count(*) FILTER (rest = new_layout) AS fit_new,
  count(*) FILTER (percent BETWEEN 0 AND 1) AS from_0_to_1,
  min(percent) AS lowest, max(percent) AS highest,
  -- the damage divided by the percentage is the target's health, a whole number
  count(*) FILTER (percent > 0 AND abs(damage / percent - round(damage / percent)) < 0.001) AS whole_health,
  count(*) FILTER (damage = 0 OR percent = 0) AS no_damage,
  count(*) FILTER (conditions & 8 = 8) AS bit_8,
  count(*) FILTER (conditions > 15) AS other_bits,
  count(*) FILTER (upper_half <> 0) AS upper_half_used
FROM parts GROUP BY event ORDER BY event;
```

The result, over 4,257 captures:

| Event | Messages | Exact before | Exact after | Percentage from 0 to 1 | Damage / percentage is a whole number | No damage | Last 4 bytes aren't 0 |
|---|---|---|---|---|---|---|---|
| `0x01B1` | 964,565 | 0 | 964,565 | 964,565 | 964,304 | 261 | 0 |
| `0x01B2` | 668,453 | 0 | 668,453 | 668,453 | 630,582 | 37,871 | 0 |

`whole_health` and `no_damage` add up to all the messages. The query also counts `0x8` in the conditions, which is for another PR.

</details>
