**Title:** PublicWeenieDesc, OldPublicWeenieDesc: read HookItemTypes as a 4-byte ItemType

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`HookItemTypes` says which types of items a hook in a house can hold. It's 4 bytes, but the schema reads 2, so the next field, `HookType`, gets the other half:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6193

This changes it from `HookType` to `ItemType`, in both descriptions.

## Why this is right

The retail client has `_hook_item_types` as an `ITEM_TYPE`, and reads 4 bytes for it in both.

In the retail captures, all 776,643 hooks that the query covers are the right size with 4 bytes, and none are with 2. After 4 bytes, `HookType` is always a real one: floor, wall, ceiling, yard or roof. After 2 bytes, it's always `0xFFFF`.

| Source | Says | Link |
|---|---|---|
| Retail client | An `ITEM_TYPE`, read as 4 bytes in both descriptions | [`acclient.h` L37198-L37199](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37198-L37199), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L471562-L471565), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L469513-L469516), [old description](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L705606-L705609) |
| Retail captures | Every hook fits with 4 bytes, and none with 2 | Query below |
| ACE | Writes a `uint`, with values from `ItemType` | [`WorldObject_Networking.cs` L195-L196](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L195-L196), [`PropertyInt.cs` L722-L726](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/Properties/PropertyInt.cs#L722-L726) |
| GDLE | Reads 4 bytes as an `ITEM_TYPE` in both | [`PublicWeenieDesc.cpp` L169-L170](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L169-170), [`OldPublicWeenieDesc.cpp` L138-L139](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/OldPublicWeenieDesc.cpp#L138-139) |
| Chorizite | Has the same bug: a 2-byte `HookType` | [`protocol.xml` L6235](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6235), [`protocol.xml` L6369](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6369) |

## What I'm not sure about

No capture has an `OldPublicWeenieDesc`, so that one rests on the client and GDLE.

## Effect

Hooks are read correctly. In generated code, the type of the two fields changes from `HookType` to `ItemType`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO u8(h, o) AS ('0x' || substr(h, 2*o+1, 2))::UINTEGER;
CREATE MACRO u16(h, o) AS u8(h, o) + 256 * u8(h, o+1);
CREATE MACRO u32(h, o) AS (u16(h, o) + 65536::UBIGINT * u16(h, o+2))::BIGINT;
CREATE MACRO text_size(h, o) AS 4 * ((2 + u16(h, o) + 3) // 4);
CREATE MACRO packed_size(h, o) AS CASE WHEN u16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE MACRO has(flags, mask) AS (flags & mask::BIGINT) <> 0;
CREATE MACRO how_many(flags, masks) AS len(list_filter(masks, lambda m: has(flags, m)));
-- Objects that look like their model (an ObjDesc without changes) and hold nothing in their hands
CREATE TEMP TABLE object AS
  SELECT h, size, opcode, u32(h, 12) AS physics, 20 AS o
  FROM (SELECT hex(data) AS h, octet_length(data) AS size, opcode
        FROM read_ac_messages('**/*.pcap')
        WHERE problem IS NULL AND NOT repeated AND opcode IN ('0xF745'::UINTEGER, '0xF7DB'::UINTEGER)
          AND hex(data[9:12]) = '11000000')
  WHERE NOT has(u32(h, 12), '0x40');
-- Skip the PhysicsDesc: movement, then fields of a fixed size, then 9 sequences with padding
CREATE TEMP TABLE description AS
  SELECT h, size, opcode, u32(h, d) AS flags, d + 4 + text_size(h, d + 4) AS class
  FROM (SELECT *, o + CASE WHEN has(physics, '0x10000')
            THEN 4 + u32(h, o) + CASE WHEN u32(h, o) > 0 THEN 4 ELSE 0 END ELSE 0 END
          + 32 * how_many(physics, ['0x8000']) + 12 * how_many(physics, ['0x4','0x8','0x10'])
          + 8 * how_many(physics, ['0x20'])
          + 4 * how_many(physics, ['0x20000','0x2','0x800','0x1000','0x1','0x80','0x100','0x200',
              '0x40000','0x2000','0x4000']) + 20 AS d
        FROM object)
  WHERE has(u32(h, d), '0x20000000');
-- Skip the class, icon, type, behavior and padding, and the fields before HookItemTypes
CREATE TEMP TABLE hook AS
  SELECT *, rest + 4 * how_many(flags, ['0x8','0x10','0x20','0x80000','0x80','0x4000','0x8000',
        '0x10000','0x20000','0x40000','0x1000000','0x2000000'])
      + 2 * how_many(flags, ['0x100','0x400','0x800','0x1000','0x2000','0x8000000','0x200000','0x400000'])
      + how_many(flags, ['0x2','0x4','0x200','0x100000','0x800000']) AS o
  FROM (SELECT *, 4 * ((icon + packed_size(h, icon) + 8 + 3) // 4) AS rest
        FROM (SELECT *, class + packed_size(h, class) AS icon FROM description));
-- With these flags, only HookType and padding follow
SELECT opcode = '0xF7DB'::UINTEGER AS update, count(*) AS messages,
  count(*) FILTER (flags IN ('0x3020003A'::BIGINT, '0x3220003A'::BIGINT)) AS known_flags,
  count(*) FILTER (4 * ((o + 4 + 2 + 3) // 4) = size) AS fits_4_bytes,
  count(*) FILTER (4 * ((o + 2 + 2 + 3) // 4) = size) AS fits_2_bytes
FROM hook GROUP BY ALL ORDER BY ALL;
SELECT format('0x{:X}', u32(h, o)) AS hook_item_types, format('0x{:X}', u16(h, o + 4)) AS hook_type,
  format('0x{:X}', u16(h, o + 2)) AS old_hook_type, count(*) AS messages
FROM hook GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures. To stay short, the query leaves out objects with changed colors and those that hold something.

| `Item_UpdateObject` | Hooks | With known flags | Fit with 4 bytes | Fit with 2 bytes |
|---|---|---|---|---|
| No, `Item_CreateObject` | 775,841 | 775,841 | 775,841 | 0 |
| Yes | 802 | 802 | 802 | 0 |

`HookType` after 4 bytes, and what the schema reads now:

| `HookItemTypes` | `HookType` | `HookType` read by the schema now | Hooks |
|---|---|---|---|
| `0xFFFFFFFF` | `0x1` | `0xFFFF` | 227,680 |
| `0xFFFFFFFF` | `0x10` | `0xFFFF` | 4,857 |
| `0xFFFFFFFF` | `0x2` | `0xFFFF` | 446,286 |
| `0xFFFFFFFF` | `0x4` | `0xFFFF` | 68,880 |
| `0xFFFFFFFF` | `0x8` | `0xFFFF` | 28,940 |

</details>
