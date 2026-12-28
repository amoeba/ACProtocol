**Title:** SpellCategory: add Cooldown (0x8000)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

When a player uses an item that has a cooldown, the server sends an `Enchantment` for the time until it can be used again. Its category is `0x8000`, which `SpellCategory` doesn't have:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5165-L5166

This adds it as `Cooldown`.

## Why this is right

In the retail captures, 10,075 `Magic_UpdateEnchantment` messages have this category. Their spell IDs aren't spells: all are `0x8000` or more, and the client's highest spell is 6,340.

The retail client shows the meaning. For an item with a cooldown, it takes the item's cooldown ID, adds `0x8000`, looks for an enchantment with that ID, and shows "Cooldown Remaining".

| Source | Says | Link |
|---|---|---|
| Retail client | Looks up cooldowns as enchantments, by `0x8000` + the cooldown ID | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L230823-L230832), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L445755-L445778) |
| Retail captures | 10,075 messages have `0x8000`, all with IDs from `0x8001` up | Query below |
| ACE | Sends `0x8000` for cooldowns, and calls it `SpellCategory_Cooldown` | [`EnchantmentManager.cs` L294](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Managers/EnchantmentManager.cs#L294) |
| GDLE | Sends `0x8000` for cooldowns | [`Qualities.cpp` L6666-L6667](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L6666-6667) |
| Chorizite | Has the same bug: ends at 733 | [`protocol.xml` L5211](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5211) |

## What I'm not sure about

The name is from ACE. The client doesn't have one for it.

## Effect

The same bytes are read, and nothing else changes. Until #19 is merged, this value is read as `HasEquipmentSet` instead of as the category.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT hex(data[21:22]) AS category, hex(data[17:18]) AS spell, count(*) AS updates, count(DISTINCT filename) AS captures
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
  AND hex(data[13:16]) = 'C2020000'
  AND hex(data[21:22]) IN ('0080', 'BC02', 'BD02', 'BE02', 'BF02')
GROUP BY ROLLUP (category, spell) ORDER BY category, spell;
```

The result, over 4,257 captures, is every category that the schema doesn't have. The bytes are in the order of the message, so `0080` is `0x8000`. This is the part for `0x8000`, and the rest is for 700 to 702, which are in another PR:

| Category | Spell | Messages | Captures |
|---|---|---|---|
| `0080` | `0180` | 6 | 6 |
| `0080` | `0280` | 660 | 254 |
| `0080` | `0380` | 1,183 | 495 |
| `0080` | `0480` | 24 | 19 |
| `0080` | `0580` | 8 | 5 |
| `0080` | `0680` | 46 | 15 |
| `0080` | `0780` | 183 | 60 |
| `0080` | `0880` | 193 | 62 |
| `0080` | `0980` | 5 | 4 |
| `0080` | `0A80` | 1 | 1 |
| `0080` | `0B80` | 1 | 1 |
| `0080` | `3280` | 8 | 2 |
| `0080` | `3380` | 50 | 12 |
| `0080` | `6480` | 108 | 30 |
| `0080` | `D580` | 6,599 | 280 |
| `0080` | `DD80` | 467 | 166 |
| `0080` | `E883` | 528 | 209 |
| `0080` | `F481` | 5 | 1 |
| `0080` | All | 10,075 | 954 |

</details>
