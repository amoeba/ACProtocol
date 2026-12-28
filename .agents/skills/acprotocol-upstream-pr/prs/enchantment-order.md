**Title:** Enchantment: read SpellCategory before HasEquipmentSet

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`SpellCategory` and `HasEquipmentSet` are the wrong way round. Every enchantment gets 1 as its category, and its real category as `HasEquipmentSet`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5636-L5637

This swaps them. Both are 2 bytes, so nothing else moves.

## Why this is right

The retail captures have 273,387 `Magic_UpdateEnchantment` messages. In all of them, the second number is 1. The first has 341 different values, and each of the 1,749 spells always has the same one. That's how a spell's category behaves.

| Source | Says | Link |
|---|---|---|
| Retail client | Reads both as one number. The low half, which comes first, is `_spell_category`. If the high half is 1 or more, it reads the set | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L502650-L502652), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L502680-L502684), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L500226-L500228), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L500257-L500261) |
| Retail captures | The second number is always 1, and the first depends on the spell | Query below |
| ACE | Writes the category, then whether there's a set | [`Enchantment.cs` L155-L156](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/Enchantment.cs#L155-L156) |
| GDLE | Writes the category in the low half, and 1 in the high half | [`Qualities.cpp` L1983](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L1983) |
| Chorizite | Has the same bug: the old order | [`protocol.xml` L5678-L5679](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5678-L5679) |

## What I'm not sure about

Nothing.

## Effect

`SpellCategory` gets the real category, and `HasEquipmentSet` gets 1. `EquipmentSet` was read before and still is, as neither value was ever 0. In generated code, no names or types change. Readers that reject unknown enum values will need 700 to 702 and `0x8000`, which I'll send separately.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- each field starts after the 16 bytes of header and the 4 of the spell and its layer
CREATE TEMP TABLE updates AS
  SELECT filename, size, hex(data[17:18]) AS spell, hex(data[21:22]) AS first, hex(data[23:24]) AS second,
    hex(data[77:80]) AS equipment_set
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) = 'C2020000';

SELECT count(*) AS updates, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (second = '0100') AS second_is_1, count(DISTINCT first) AS different_first,
  count(DISTINCT spell) AS spells, count(DISTINCT (spell, first)) AS spells_and_first,
  count(*) FILTER (equipment_set <> '00000000') AS with_set,
  count(DISTINCT equipment_set) FILTER (equipment_set <> '00000000') AS sets
FROM updates;
```

The result, over 4,257 captures:

| Messages | Captures | Size | Second number is 1 | Different first numbers | Spells | Pairs of spell and first number | With an equipment set | Sets |
|---|---|---|---|---|---|---|---|---|
| 273,387 | 2,036 | 80, all of them | 273,387 | 341 | 1,749 | 1,749 | 11,492 | 55 |

</details>
