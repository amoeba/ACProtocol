**Title:** PublicWeenieDesc, OldPublicWeenieDesc: use the CombatUse enum for the CombatUse field

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The field `CombatUse` has the type `WieldType`, which is about something else. It has no name for 3 (ammunition) or 5 (two-handed weapons), and calls 4 (shields) `Clothing`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6139

The schema already has an enum with the right values, also called `CombatUse`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5199-L5206

This uses it in `PublicWeenieDesc` and in `OldPublicWeenieDesc`. Both enums are 1 byte.

## Why this is right

The retail client's debug symbols have this field as a `COMBAT_USE`, with the same values: 1 is melee, 2 missile, 3 ammunition, 4 shield and 5 two-handed.

The retail captures agree. Each value goes with exactly one kind of equipment slot:

| Value | In `WieldType` | In `CombatUse` | The slot that the item fits in | Messages |
|---|---|---|---|---|
| 1 | `MeleeWeapon` | `Melee` | `0x100000`, melee weapon | 157,781 |
| 2 | `Armor` | `Missile` | `0x400000`, missile weapon | 221,407 |
| 3 | | `Ammo` | `0x800000`, ammunition | 103 |
| 4 | `Clothing` | `Shield` | `0x200000`, shield | 19,110 |
| 5 | | `TwoHanded` | `0x2000000`, two-handed | 1,792 |

| Source | Says | Link |
|---|---|---|
| Retail client | The field is a `COMBAT_USE`, from 0 to 5. Both types read 1 byte for it | [`acclient.h` L37185](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37185), [`acclient.h` L6523-L6532](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L6523-L6532), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L471457-L471462), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L720915) |
| Retail captures | Each value matches its slot | Query below |
| ACE | Writes its `CombatUse`, with the same values | [`CombatUse.cs` L3-L11](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/CombatUse.cs#L3-L11), [`WorldObject_Networking.cs` L116-L117](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L116-L117) |
| GDLE | Reads a `COMBAT_USE`, with the same values and `OFFHAND` as 6 | [`GameEnums.h` L1742-L1752](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L1742-1752), [`PublicWeenieDesc.cpp` L113](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L113), [`OldPublicWeenieDesc.cpp` L98](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/OldPublicWeenieDesc.cpp#L98) |
| Chorizite | Has the same bug: the field is a `WieldType` | [`protocol.xml` L6181](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6181), [`protocol.xml` L5245-L5252](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5245-L5252) |

## What I'm not sure about

No capture has an `OldPublicWeenieDesc`, so that one rests on the client and GDLE. Nothing uses `WieldType` after this. I left it in.

## Effect

The same byte is read. In generated code, the type of the two fields changes from `WieldType` to `CombatUse`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO le16(h, o) AS ('0x' || substr(h, (o*2+3)::INT, 2) || substr(h, (o*2+1)::INT, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE MACRO align4(o) AS (o + 3) // 4 * 4;
-- The size of a packed number: 2 bytes, or 4 if the top bit is set
CREATE MACRO packed(h, o) AS CASE WHEN le16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE TEMP TABLE objects AS
  SELECT filename, hex(data) AS h FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER
    AND data[9:12] = '\x11\x00\x00\x00'::BLOB  -- no palettes, textures or models
    AND le32(hex(data[13:16]), 0) & 65600 = 0; -- no movement or children
CREATE TEMP TABLE headers AS
  SELECT filename, h, align4(20 + 4 * bit_count(f & 424835) + 32 * ((f >> 15) & 1)
    + 8 * ((f >> 5) & 1) + 12 * bit_count(f & 28) + 18) AS o
  FROM (SELECT *, le32(h, 12) AS f FROM objects);
CREATE TEMP TABLE names AS
  SELECT *, le32(h, o) AS header, align4(o + 6 + le16(h, o + 4)) AS n FROM headers;
CREATE TEMP TABLE behaviors AS
  SELECT *, n + packed(h, n) + packed(h, n + packed(h, n)) + 4 AS b FROM names
  WHERE (header & 512) > 0 AND (header & 1) = 0;
CREATE TEMP TABLE uses AS
  SELECT *, align4(b + 4) + 4 * ((le32(h, b) >> 26) & 1) + bit_count(header & 6)
    + 2 * ((header >> 8) & 1) + 4 * bit_count(header & 524472) AS c FROM behaviors;
SELECT le16(h, c) & 255 AS combat_use,
  CASE WHEN (header & 65536) > 0 THEN printf('0x%x', le32(h, c + 1 + 2 * bit_count(header & 15360)
    + 4 * bit_count(header & 49152))) END AS valid_slots,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM uses GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures. To stay short, the query leaves out some objects, such as those with changed colors or a plural name.

| Value | Slots it fits in | Messages | Captures |
|---|---|---|---|
| 1 | `0x100000` | 157,781 | 2,725 |
| 2 | `0x400000` | 221,407 | 1,854 |
| 3 | `0x800000` | 103 | 43 |
| 4 | `0x200000` | 19,110 | 1,215 |
| 5 | `0x2000000` | 1,792 | 382 |

</details>
