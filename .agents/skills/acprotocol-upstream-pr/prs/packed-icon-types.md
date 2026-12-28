**Title:** PublicWeenieDesc: add the type of data ID to the three icons

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Icon`, `IconOverlay` and `IconUnderlay` are packed as IDs of a known type, `0x06000000`. The schema only says so in their descriptions:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6101

Palettes, textures and models have theirs in `param`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6572

This adds `param="0x06000000"` to the three icons.

## Why this is right

It changes how the number is packed. The retail client has two functions for this, with different limits:

| Function | Used for | 2 bytes up to |
|---|---|---|
| `Pack_AsDataIDOfKnownType`, with the type | All three icons, with `0x06000000` | `0x3FFF` |
| `Pack_AsWClassIDCompressed` | `WeenieClassId` | `0x7FFF` |

Both are a `PackedDWORD` in the schema. Without `param`, code that writes them can't tell which limit to use.

The retail captures agree. No icon above `0x3FFF` takes 2 bytes, but class IDs do, up to `0x7A49`.

| Source | Says | Link |
|---|---|---|
| Retail client | `PublicWeenieDesc::Pack` passes `0x06000000` for all three icons | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L471140-L471141), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L471297-L471300), [limit for icons](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L667689-L667700), [limit for class IDs](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L667758-L667763) |
| Retail captures | Icons take 2 bytes up to `0x32F1`, and 4 bytes from `0x4A61` | Query below |
| ACE | **Packs icons in 2 bytes up to `0x7FFF`.** Clients read both sizes, so this works | [`Extensions.cs` L23-L43](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Extensions.cs#L23-L43) |
| GDLE | Passes `0x06000000` for all three icons, with the limits above | [`PublicWeenieDesc.cpp` L223](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L223), [`PublicWeenieDesc.cpp` L324-L327](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L324-327), [`BinaryWriter.h` L81-L113](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/BinaryWriter.h#L81-113) |
| Chorizite | Has the same bug: no `param` | [`protocol.xml` L6143](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6143), [`protocol.xml` L6244](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6244), [`protocol.xml` L6249](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6249) |

## What I'm not sure about

Nothing about the client. `OldPublicWeenieDesc` has icons too, but it reads them in another way, so I left those alone.

## Effect

Nothing is read differently, as both sizes are read in the same way. It only matters to code that writes these messages. Chorizite's generated code doesn't change.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO u8(h, o) AS ('0x' || substr(h, 2*o+1, 2))::UINTEGER;
CREATE MACRO u16(h, o) AS u8(h, o) + 256 * u8(h, o+1);
CREATE MACRO u32(h, o) AS u16(h, o) + 65536::UBIGINT * u16(h, o+2);
-- The size of a string with its padding, and of a packed number, and the number's value
CREATE MACRO text_size(h, o) AS 4 * ((2 + u16(h, o) + 3) // 4);
CREATE MACRO packed_size(h, o) AS CASE WHEN u16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE MACRO packed(h, o) AS CASE WHEN u16(h, o) >= 32768
  THEN (u16(h, o) - 32768) * 65536::UBIGINT + u16(h, o+2) ELSE u16(h, o) END;
CREATE MACRO has(flags, mask) AS (flags & mask::UBIGINT) <> 0;
-- The first item of each shop, if it has a PublicWeenieDesc: amount, ID, then flags and name
CREATE TEMP TABLE item AS
  SELECT h, o + 8 AS o, u32(h, o + 8) AS flags, o + 12 + text_size(h, o + 12) AS class
  FROM (SELECT hex(data) AS h, 52 + text_size(hex(data), 52) + 4 AS o
        FROM read_ac_messages('**/*.pcap')
        WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
          AND hex(data[13:16]) = '62000000')
  WHERE u32(h, o - 4) > 0 AND u8(h, o + 3) = 255;
-- After the class and icon: type, behavior, padding, and more flags if the behavior says so
CREATE TEMP TABLE more AS
  SELECT *, 4 * ((icon + packed_size(h, icon) + 8 + 3) // 4) AS rest,
    has(u32(h, icon + packed_size(h, icon) + 4), '0x04000000') AS has_flags2
  FROM (SELECT *, class + packed_size(h, class) AS icon FROM item);
-- Then the optional fields. The overlay comes after all of these, then the underlay
-- HookItemTypes (0x20000000) counts as 4 bytes, as servers send it. The schema has 2
CREATE TEMP TABLE overlay AS
  SELECT *, CASE WHEN has_flags2 THEN u32(h, rest) ELSE 0 END AS flags2,
    p + CASE WHEN has(flags, '0x1') THEN text_size(h, p) ELSE 0 END
      + 1 * len(list_filter(['0x2','0x4','0x200','0x100000','0x800000'], lambda m: has(flags, m)))
      + 2 * len(list_filter(['0x100','0x400','0x800','0x1000','0x2000','0x8000000','0x200000',
          '0x400000','0x10000000'], lambda m: has(flags, m)))
      + 4 * len(list_filter(['0x8','0x10','0x20','0x80000','0x80','0x4000','0x8000','0x10000',
          '0x20000','0x40000','0x1000000','0x2000000','0x20000000','0x40'], lambda m: has(flags, m)))
      AS overlay
  FROM (SELECT *, rest + CASE WHEN has_flags2 THEN 4 ELSE 0 END AS p FROM more)
  WHERE NOT has(flags, '0x04000000');
CREATE TEMP TABLE number AS
  SELECT 'WeenieClassId' AS field, packed_size(h, class) AS bytes, packed(h, class) AS value FROM item
  UNION ALL SELECT 'Icon', packed_size(h, icon), packed(h, icon) FROM more
  UNION ALL SELECT 'IconOverlay', packed_size(h, overlay), packed(h, overlay)
    FROM overlay WHERE has(flags, '0x40000000')
  UNION ALL SELECT 'IconUnderlay', packed_size(h, o2), packed(h, o2)
    FROM (SELECT *, overlay + CASE WHEN has(flags, '0x40000000') THEN packed_size(h, overlay) ELSE 0 END AS o2
          FROM overlay WHERE has(flags2, '0x1'));
SELECT field, bytes, count(*) AS items, format('0x{:X}', min(value)) AS lowest,
  format('0x{:X}', max(value)) AS highest
FROM number GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures. These are the first items of all the shops that were opened.

| Field | Bytes | Items | Lowest | Highest |
|---|---|---|---|---|
| `Icon` | 2 | 7,277 | `0xFCF` | `0x32F1` |
| `Icon` | 4 | 2,727 | `0x4A61` | `0x754A` |
| `IconOverlay` | 2 | 1,626 | `0x1F64` | `0x2CB0` |
| `IconOverlay` | 4 | 151 | `0x68FB` | `0x742D` |
| `IconUnderlay` | 4 | 166 | `0x5B0C` | `0x7420` |
| `WeenieClassId` | 2 | 8,118 | `0x23` | `0x7A49` |
| `WeenieClassId` | 4 | 1,886 | `0x84E8` | `0xCE3C` |

</details>
