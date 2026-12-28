**Title:** AttackConditionsMask: add Overpower (0x8)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

Retail servers set `0x8` in the conditions of some attacks, which `AttackConditionsMask` doesn't have:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2480-L2484

This adds it as `Overpower`.

## Why this is right

When `0x8` is set, the last retail client shows "Overpower!", both to the player who hits and to the one who is hit. In the retail captures, 152 messages have it.

| Source | Says | Link |
|---|---|---|
| Retail client | Shows "Overpower!" for `0x8`, in the 2015 build | [when hitting](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L408488-L408489), [when hit](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L409775-L409777) |
| Retail captures | 152 `Combat_HandleDefenderNotificationEvent` messages have `0x8` | Query below |
| ACE | Has `Overpower = 0x8` | [`AttackConditions.cs` L6-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/AttackConditions.cs#L6-L13) |
| GDLE | Only uses 1, 2 and 4, without names | [`CombatFormulas.cpp` L580](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L580), [`CombatFormulas.cpp` L606](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L606), [`CombatFormulas.cpp` L634](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L634) |
| Chorizite | Has the same bug: no `0x8` | [`protocol.xml` L2526-L2530](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2526-L2530) |

## What I'm not sure about

Nothing.

## Effect

The same bytes are read, and nothing else changes.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT hex(data[size - 7:size - 7]) AS lowest_byte, count(*) AS messages,
  count(DISTINCT hex(data[17:18 + ('0x' || hex(data[18:18]) || hex(data[17:17]))::INT])) AS attackers
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
  AND hex(data[13:16]) = 'B2010000'
GROUP BY lowest_byte ORDER BY lowest_byte;
```

The result, over 4,257 captures, is the lowest byte of the conditions. 127 + 2 + 23 have `0x8`.

| Lowest byte | Messages | Different attackers |
|---|---|---|
| `00` | 655,866 | 1,648 |
| `01` | 11,822 | 462 |
| `02` | 42 | 13 |
| `04` | 544 | 69 |
| `05` | 13 | 10 |
| `06` | 14 | 8 |
| `08` | 127 | 25 |
| `09` | 2 | 2 |
| `0C` | 23 | 8 |

</details>
