# Changelog

Changes to `protocol.xml` in this fork, compared to [ACClientLib/ACProtocol](https://github.com/ACClientLib/ACProtocol). Each entry has the evidence needed to propose the change upstream.

- Newest first, one change per entry, dated by when the change was made.
- **Before** links to the lines the change replaces.
- **Upstream** says where the change stands: `Not submitted`, `Submitted`, `Merged`, `Replaced` by a later entry, or `Not ready` and why.
- To add or update an entry, follow [the `acprotocol-changelog` skill](.agents/skills/acprotocol-changelog/SKILL.md).

## Sources

| Source | Version cited |
|---|---|
| ACE | [`5929bee`](https://github.com/ACEmulator/ACE/tree/5929bee46fad7d310e0a323603e96c2915d7aa61) |
| GDLE | [`353cbab`](https://gitlab.com/Scribble/gdlenhanced/-/tree/353cbab52ef7da2b7063bc3e3f008461d8531693) |
| Chorizite | [`ff7dffd`](https://github.com/Chorizite/Chorizite.ACProtocol/tree/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371). Its code is generated from its own copy of `protocol.xml`, so it can share a mistake with this one |
| Upstream | [`3b3b70e`](https://github.com/ACClientLib/ACProtocol/tree/3b3b70eec42fe30dfe87628670287f790acdc921), for the schema before each change |
| Pcaps | 4,257 captures from retail servers in January 2017: Darktide, Frostfell, Harvestgain, Leafcull, Morningthaw, Solclaim, Thistledown, Verdantine and WintersEbb |

The queries need DuckDB with [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap). Run them from the folder that holds the server folders.

---

## 2026-12-24: Add a case to `ItemProfile` for items without a description

- **Upstream:** Not submitted
- **Change:** part of [`070f219`](https://github.com/amoeba/ACProtocol/commit/070f219aff84c042d0f804ca068c36e06d8ec0fc), [#7](https://github.com/amoeba/ACProtocol/pull/7)
- **Before:** [`protocol.xml` L6088-L6095](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6088-L6095)

`ItemProfile` switches on `PwdType`, but only had cases for -1 and 1. Clients send 0, with no description, for every item they buy or sell, so the schema didn't cover any C2S `Vendor_Buy` or `Vendor_Sell` message. This adds an empty case for 0.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads only an amount and an ID for each item | [`GameActionBuyItems.cs` L17-L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionBuyItems.cs#L17-L27), [`GameActionSellItems.cs` L17-L25](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionSellItems.cs#L17-L25) |
| GDLE | Writes 0 when there's no description | [`VendorProfile.cpp` L17-L27](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L17-27) |
| Chorizite | Reads no description for 0, since its switch ignores values without a case | [`ItemProfile.generated.cs` L56-L65](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L56-L65) |
| Pcaps | Every item bought or sold has 0 in the high byte, and every message's size leaves no room for descriptions | Below |

| Action | Messages | Captures | Items | Exact size without descriptions | Items with a high byte of 0 |
|---|---|---|---|---|---|
| `Vendor_Buy` | 4,456 | 522 | 4,534 | 4,456 | 4,534 |
| `Vendor_Sell` | 1,474 | 320 | 4,540 | 1,474 | 4,540 |

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, sequence, action, vendor and count (20 bytes), then an amount and ID for each item. Buying
-- ends with the alternate currency
SELECT CASE u32(h,8) WHEN 95 THEN 'Vendor_Buy' ELSE 'Vendor_Sell' END AS action,
  count(*) AS messages, count(DISTINCT filename) AS captures, sum(u32(h,16)) AS items,
  count(*) FILTER (size = 20 + 8*u32(h,16) + CASE u32(h,8) WHEN 95 THEN 4 ELSE 0 END) AS exact_without_descriptions,
  sum(len(list_filter(range(0, u32(h,16)), lambda i: b(h, 23 + 8*i) = 0))) AS items_with_high_byte_0
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER
        AND hex(data[9:12]) IN ('5F000000', '60000000'))
GROUP BY ALL ORDER BY action;
```

</details>

## 2026-12-24: Keep the sign of `Amount` in `ItemProfile`

- **Upstream:** Not submitted
- **Change:** part of [`070f219`](https://github.com/amoeba/ACProtocol/commit/070f219aff84c042d0f804ca068c36e06d8ec0fc), [#7](https://github.com/amoeba/ACProtocol/pull/7)
- **Before:** [`protocol.xml` L6084](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6084)

`Amount` is a signed 24-bit number, and its description says -1 means an unlimited supply. The mask `0xFFFFFF` dropped the sign, so an unlimited supply came out as 16777215. It's now `(PackedAmount << 8) >> 8`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the low 24 bits of a signed amount, where -1 is an unlimited supply | [`GameEventApproachVendor.cs` L54-L58](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventApproachVendor.cs#L54-L58) |
| GDLE | Extends the sign from bit 23 when reading | [`VendorProfile.cpp` L33-L37](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L33-37) |
| Chorizite | **Disagrees:** `(int)(PackedAmount & 0xFFFFFF)`, like the old schema, though it describes -1 as an unlimited supply | [`ItemProfile.generated.cs` L25-L28](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L25-L28) |
| Pcaps | All 10,004 retail vendor messages with items have `0xFFFFFF` as the first item's amount | Below |

Chorizite's code comes from its own copy of the schema, which has the same mask.

| Low 24 bits of the first item's amount | Messages | Captures | `Amount` before | `Amount` now |
|---|---|---|---|---|
| `0xFFFFFF` | 10,004 | 852 | 16777215 | -1 |

This only checks the first item in each message, because finding the others means reading every description.

**For generators:** `PackedAmount` is a `uint`, so this only keeps the sign if the generator does the shifts on a signed value when the subfield is an `int`. `PwdType` already needed that, since its case is -1 and its value is `PackedAmount >> 24`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, target, sequence, event, then the vendor. The category string is at 52, then the number of items
SELECT CASE WHEN a = 16777215 THEN '0xFFFFFF' WHEN a >= 8388608 THEN 'other with the top bit set' WHEN a = 0 THEN '0' ELSE '1 to 0x7FFFFF' END AS amount,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM (SELECT filename, u32(h, item) & 16777215 AS a
      FROM (SELECT filename, h, 52 + 4*((2 + b(h,52) + 256*b(h,53) + 3) // 4) + 4 AS item
            FROM (SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
                  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '62000000'))
      WHERE u32(h, item - 4) > 0)
GROUP BY ALL ORDER BY messages DESC;
```

</details>

## 2026-12-24: Fix the number of commands in `RawMotionState`

- **Upstream:** Not submitted. Propose it with [the entry below](#2026-12-24-make-the-stance-and-commands-in-rawmotionstate-4-bytes), since both are needed to read these messages
- **Change:** [`7a37db7`](https://github.com/amoeba/ACProtocol/commit/7a37db77568c6c8a65b587b6a2bc45b819aecfcb), [#6](https://github.com/amoeba/ACProtocol/pull/6)
- **Before:** [`protocol.xml` L6378](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6378)

`CommandListLength` is the 5 bits after the 11 flags, but the mask was `0xF8` instead of `0x1F`. `0xF8` drops the low 3 bits, so the count was 0 whenever there were fewer than 8 commands. The commands, such as `Laugh`, were then read as the start of the position.

| Source | What it does | Citation |
|---|---|---|
| ACE | `PackedFlags >> 11`, with no mask | [`RawMotionState.cs` L59-L60](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L59-L60) |
| GDLE | 11 one-bit flags, then `num_actions : 5` | [`Movement.h` L103-L114](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L103-114) |
| Chorizite | **Disagrees:** `(Flags >> 11) & 0xF8`, like the old schema | [`RawMotionState.generated.cs` L31](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L31) |
| Pcaps | All 3,714 retail messages with commands fit exactly with `0x1F`. None fit with `0xF8` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Commands | Messages | Captures | Count with `0xF8` | Exact with `0x1F` | Exact with `0xF8` |
|---|---|---|---|---|---|
| 0 | 8,758,532 | 3,467 | 0 | 8,758,532 | 8,758,532 |
| 1 | 2,211 | 364 | 0 | 2,211 | 0 |
| 2 | 242 | 53 | 0 | 242 | 0 |
| 3 | 146 | 26 | 0 | 146 | 0 |
| 4 | 144 | 16 | 0 | 144 | 0 |
| 5 | 157 | 13 | 0 | 157 | 0 |
| 6 | 814 | 13 | 0 | 814 | 0 |

Both columns use 4-byte fields, from the entry below.

For example, one message has flags `0x801`. That's bit 0, for `CurrentHoldkey`, and a count of 1:

```
01080000            Flags
02000000            CurrentHoldkey
8000 0180 0000803F  Command 0x80 (Laugh), sequence 1 (autonomous), speed 1.0
```

The captures never have more than 6 commands, so they don't show that the count is 5 bits wide. GDLE does, and so does the retail client. Its source isn't public, so this is from a decompiled copy, in `RawMotionState::UnPack` (`RawMotionState.cpp`), where `v4` is the flags:

```cpp
v5 = (unsigned __int16)v4 >> 11;
```

Taking the top 5 bits of a 16-bit value is the same as `(Flags >> 11) & 0x1F`.

**Both fixes together:** with code generated from this fork's old schema, asheron-rs could read 718,768 of the 8,762,246 retail `Movement_MoveToState` messages. With both fixes, it reads every one to the last byte and writes the same bytes back.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 4-byte fields, 8 bytes for each queued command, a 32-byte position, four
-- 2-byte sequences and a contact byte, padded to 4 bytes
SELECT (f >> 11) & 31 AS new_count, (f >> 11) & 248 AS old_count, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*new_count + 3) // 4)*4) AS new_exact,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*old_count + 3) // 4)*4) AS old_exact,
  count(*) FILTER (f >> 16 > 0) AS flags_above_16_bits
FROM (SELECT filename, size, u32(h, 12) AS f
      FROM (SELECT filename, size, hex(data[1:16]) AS h FROM read_ac_messages('*/*.pcap.zst')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
      WHERE u32(h, 8) = '0xF61C'::UINTEGER)
GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-24: Make the stance and commands in `RawMotionState` 4 bytes

- **Upstream:** Not submitted
- **Change:** [`cb76555`](https://github.com/amoeba/ACProtocol/commit/cb7655529e9157080946528c47a0ff809f4a92c3), [#6](https://github.com/amoeba/ACProtocol/pull/6). Replaces [the change to `Command`](#2025-12-14-use-command-for-the-commands-in-rawmotionstate)
- **Before:** [`protocol.xml` L6385-L6406](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6385-L6406)

`CurrentStyle`, `ForwardCommand`, `SidestepCommand` and `TurnCommand` were 2 bytes, so every field after the first of them was misread. They're 4-byte motion IDs, so they're now a `uint`, like `Motion` in `Movement_DoMovementCommand`. This affects C2S `Movement_MoveToState`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads all four as a `uint` | [`RawMotionState.cs` L64-L79](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L64-L79) |
| GDLE | Reads all four as a `uint32_t` | [`Movement.cpp` L840-L878](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L840-878) |
| Chorizite | **Disagrees:** reads them as a `ushort`, like the old schema | [`RawMotionState.generated.cs` L95-L118](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L95-L118) |
| Pcaps | All 8,040,561 retail messages with any of these fields fit exactly as a `uint`. None fit as a `ushort` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Messages | Count | Exact as `uint` | Exact as `ushort` |
|---|---|---|---|
| With any of the four fields | 8,040,561 | 8,040,561 | 0 |
| With none of them | 721,685 | 721,685 | 721,685 |

The values are full motion IDs. The most common `ForwardCommand` is `0x45000005` (4,381,059 messages), which ACE has as `WalkForward`: [`MotionCommand.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L12). The low 16 bits are the matching `Command` or `StanceMode`.

**Breaking for generated code:** the four fields change from `StanceMode` and `MovementCommand` to `uint`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 fields, 8 bytes for each queued command, a 32-byte position, four 2-byte
-- sequences and a contact byte, padded to 4 bytes. 294 (0x126) is the stance and three commands
CREATE TEMP TABLE r AS SELECT size, f,
    ((16 + 4*bit_count(f & 2047) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_uint,
    ((16 + 4*bit_count(f & 2047) - 2*bit_count(f & 294) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_ushort,
    CASE WHEN f & 4 > 0 THEN u32(h, 16 + 4*bit_count(f & 3)) END AS forward
  FROM (SELECT size, h, u32(h, 12) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
        WHERE u32(h, 8) = '0xF61C'::UINTEGER);
SELECT f & 294 > 0 AS has_these_fields, count(*) AS messages, count(*) FILTER (size = as_uint) AS exact_as_uint,
  count(*) FILTER (size = as_ushort) AS exact_as_ushort FROM r GROUP BY ALL ORDER BY ALL;
SELECT printf('0x%08X', forward) AS forward, count(*) AS n FROM r WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 4;
```

</details>

## 2026-12-24: Add the version to `Social_CharacterTitleTable`

- **Upstream:** Not submitted
- **Change:** [`a729da9`](https://github.com/amoeba/ACProtocol/commit/a729da9981b8443bf046b2c1625ca43dc2c78951), [#4](https://github.com/amoeba/ACProtocol/pull/4)
- **Before:** [`protocol.xml` L7408-L7411](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7408-L7411)

The message starts with a version, which the schema didn't have, so every field was misread. The version was read as `DisplayTitle`, and the display title as the number of titles. This adds `Version`, a `uint`, as the first field.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes `1`, the display title, the number of titles, then the titles | [`GameEventCharacterTitle.cs` L10-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventCharacterTitle.cs#L10-L18) |
| GDLE | Writes `1`, the display title, the number of titles, then the titles | [`Player.cpp` L3490-L3498](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L3490-3498) |
| Chorizite | **Disagrees:** starts with the display title, like the old schema | [`protocol.xml` L7450-L7453](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7450-L7453), [`Social_CharacterTitleTable.generated.cs` L30-L31](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Messages/S2C/Events/Social_CharacterTitleTable.generated.cs#L30-L31) |
| Pcaps | All 4,412 retail messages start with 1 and fit exactly with a version | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Messages | Captures | Version is 1 | Exact with a version | Exact without |
|---|---|---|---|---|
| 4,412 | 2,106 | 4,412 | 4,412 | 3 |

The 3 that also fit without a version are coincidences. That happens when the display title's ID is one more than the number of titles: title 2 with 1 title, or title 11 with 10 titles.

For example, `Thistledown/pkt_2017-1-31_1485881573_log.pcap.zst` has these 16 bytes after the event opcode:

```
01000000  Version 1
89000000  DisplayTitle 137
01000000  1 title
89000000  Title 137
```

Without a version, that's display title 1 and then 137 titles, with only 8 bytes left to hold them.

**Not proven:** that the field is a version. ACE and GDLE don't name it, and it's always 1.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE OR REPLACE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE OR REPLACE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);

SELECT count(*) AS messages,
  count(DISTINCT filename) AS captures,
  count(*) FILTER (u32(h,16) = 1) AS version_is_1,
  count(*) FILTER (28 + 4*u32(h,24) = size) AS with_version_exact,
  count(*) FILTER (24 + 4*u32(h,20) = size) AS without_version_exact
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND size >= 28)
WHERE u32(h,12) = 41;
```

</details>

## 2026-12-24: Use `String32L` for the login ticket

- **Upstream:** Not submitted. It needs the `String32L` type from [the entry below](#2026-12-24-use-string32l-for-the-login-password)
- **Change:** [`7cf214c`](https://github.com/amoeba/ACProtocol/commit/7cf214c62395037cf0ff5f7c74eafb0dae8eb7c7), [#3](https://github.com/amoeba/ACProtocol/pull/3)
- **Before:** [`protocol.xml` L5417-L5419](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5417-L5419)

`GlsTicket` in `LoginRequestHeader` was a `string`, which has a 16-bit length. It has a 32-bit length and then a packed length, the same as the password, so it's now a `String32L`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads it with `ReadString32L()` | [`PacketInboundLoginRequest.cs` L33-L34](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketInboundLoginRequest.cs#L33-L34), [`BinaryReaderExtensions.cs` L12-L39](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Common/Extensions/BinaryReaderExtensions.cs#L12-L39) |
| GDLE | Doesn't support ticket logins, only auth types 1 and 2 | [`Network.cpp` L811-L857](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Network.cpp#L811-857) |
| Chorizite | **Disagrees:** reads it with `ReadString16L()`, like the old schema | [`LoginRequestHeader.generated.cs` L68-L70](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/LoginRequestHeader.generated.cs#L68-L70) |
| Pcaps | All 3,028 retail ticket logins fit exactly as a `String32L`. None fit as a `string` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Auth type | Logins | Exact as `String32L` | Exact as `string` |
|---|---|---|---|
| `GlsTicket` (`0x40000002`) | 3,028 | 3,028 | 0 |

"Exact" means that the ticket ends where the login's `Length` field says the data ends. For `String32L`, its two lengths also have to agree with each other.

The captures have two other logins, with auth type `Account` (1). Those have no ticket or password, so this change doesn't affect them.

<details>
<summary>Script (prints counts only)</summary>

```python
# Checks the layout of ticket logins. Prints counts only, never account data.
# Run from the folder that holds the server folders. Needs zstd.
import collections, concurrent.futures, glob, struct, subprocess

def scan(path):
    c = collections.Counter()
    d = subprocess.run(['zstd', '-dcq', path], capture_output=True, check=True).stdout
    i = -1
    while (i := d.find(b'\x04\x001802\0\0', i + 1)) >= 0:  # the protocol version, "1802"
        # The packet header before it must have only the LoginRequest flag
        if i < 20 or i + 32 > len(d) or struct.unpack_from('<I', d, i - 16)[0] != 0x10000:
            continue
        size, auth = struct.unpack_from('<II', d, i + 8)
        end, o = i + 12 + size, i + 24
        for _ in range(2):  # Account and AccountToLoginAs, both `string`
            n = struct.unpack_from('<H', d, o)[0]
            o += (2 + n + 3) // 4 * 4
        # String32L: 32-bit length, packed length, then 1-byte characters
        data_len = struct.unpack_from('<I', d, o)[0]
        b = d[o + 4]
        n, prefix = ((b & 0x7F) << 8 | d[o + 5], 2) if b & 0x80 else (b, 1)
        c[hex(auth), 'logins'] += 1
        c[hex(auth), 'String32L exact'] += o + 4 + data_len == end and data_len == prefix + n
        # string: 16-bit length, 1-byte characters, padded to 4 bytes
        n = struct.unpack_from('<H', d, o)[0]
        c[hex(auth), 'string exact'] += o + (2 + n + 3) // 4 * 4 == end
    return c

files = glob.glob('*/*.pcap.zst')
total = collections.Counter()
with concurrent.futures.ThreadPoolExecutor(8) as pool:
    for c in pool.map(scan, files):
        total.update(c)
print(len(files), 'captures', dict(total))
```

</details>

## 2026-12-24: Use `String32L` for the login password

- **Upstream:** Not submitted
- **Change:** [`9cca1ee`](https://github.com/amoeba/ACProtocol/commit/9cca1ee2d8d19b233db35b314d104fed9355c153), [#3](https://github.com/amoeba/ACProtocol/pull/3)
- **Before:** [`protocol.xml` L5335](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5335), [`protocol.xml` L5414-L5416](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5414-L5416)

`WString` was used for two different formats. This adds a `String32L` type for the password, so `WString` only means the UTF-16 one:

| Type | Format | Used for |
|---|---|---|
| `String32L` (new) | 32-bit length of the rest, packed length, 1-byte characters | `Password` in `LoginRequestHeader` |
| `WString` | Packed length, UTF-16 characters | Turbine chat names and text, and window titles (`Value_a` in `WindowProperty`) |

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads the password with `ReadString32L()` | [`PacketInboundLoginRequest.cs` L31-L32](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketInboundLoginRequest.cs#L31-L32), [`BinaryReaderExtensions.cs` L12-L39](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Common/Extensions/BinaryReaderExtensions.cs#L12-L39) |
| GDLE | Reads a 32-bit length, a packed length, then that many bytes | [`Network.cpp` L844-L850](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Network.cpp#L844-850) |
| Chorizite | **Disagrees:** reads it with `ReadWString()`, which is UTF-16 | [`LoginRequestHeader.generated.cs` L65-L67](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/LoginRequestHeader.generated.cs#L65-L67), [`BinaryReaderExtensions.cs` L217-L227](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Extensions/BinaryReaderExtensions.cs#L217-L227) |
| Pcaps | All 6 password logins fit exactly as a `String32L`, and none as a `WString`. **They aren't from retail servers** | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

**Password logins:** none of the retail captures have one. These 6 are [test logins in amoeba/gromnie](https://github.com/amoeba/gromnie/tree/24cbdab3ced812258d81937379bc52a6dedaf1f0/etc/data/packets). For example, the test account in `login_testing_testing.pcap` has the password `testing`:

```
08000000        8 bytes follow
07              7 characters
74657374696e67  "testing"
```

**Turbine chat is still a `WString`:** this shows that the two formats really are different. Every retail chat message fits exactly as a `WString`, and none fit as a `String32L`.

| Blob type | Messages | Captures | Exact as `WString` | Fit `String32L` |
|---|---|---|---|---|
| 1 | 669,899 | 2,414 | 669,899 | 0 |
| 3 | 6,969 | 737 | 6,969 | 0 |

**Not proven:** the password's format in a retail capture. The closest evidence is [the ticket](#2026-12-24-use-string32l-for-the-login-ticket), which is in the same place in the login and is a `String32L` in all 3,028 retail ticket logins.

<details>
<summary>Password script (prints no account data)</summary>

```python
# Checks the layout of password logins. Prints no account data.
# Run from etc/data/packets in amoeba/gromnie.
import glob, struct

for path in sorted(glob.glob('login_*.pcap')):
    d = open(path, 'rb').read()
    i = d.find(b'\x04\x001802\0\0')  # the protocol version, "1802"
    size, auth = struct.unpack_from('<II', d, i + 8)
    end, o = i + 12 + size, i + 24
    for _ in range(2):  # Account and AccountToLoginAs, both `string`
        n = struct.unpack_from('<H', d, o)[0]
        o += (2 + n + 3) // 4 * 4
    data_len, n = struct.unpack_from('<IB', d, o)  # String32L, under 128 characters
    string32l = o + 4 + data_len == end and data_len == 1 + n
    wstring = o + 1 + 2 * d[o] == end  # WString, under 128 characters
    print(hex(auth), 'String32L exact:', string32l, 'WString exact:', wstring)
```

</details>

<details>
<summary>Turbine chat query</summary>

```sql
LOAD ac_pcap;
CREATE OR REPLACE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE OR REPLACE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Offset of the end of a WString: packed length, then UTF-16
CREATE OR REPLACE MACRO wstring_end(h, o) AS
  CASE WHEN b(h,o) < 128 THEN o + 1 + 2*b(h,o) ELSE o + 2 + 2*(256*(b(h,o)-128) + b(h,o+1)) END;

SELECT type, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (wstring_end(h, text) + 16 = size) AS wstring_exact,
  count(*) FILTER (u32(h, first) + first + 4 <= size) AS string32l_fits
FROM (SELECT filename, size, h, u32(h,8) AS type,
        CASE u32(h,8) WHEN 1 THEN 44 ELSE 56 END AS first,
        CASE u32(h,8) WHEN 1 THEN wstring_end(h,44) ELSE 56 END AS text
      FROM (SELECT *, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7DE'::UINTEGER))
WHERE type IN (1, 3) GROUP BY type ORDER BY type;
```

</details>

## 2026-12-22: Add S2C message `0xF7C2`

- **Upstream:** Not submitted
- **Change:** [`20a26f3`](https://github.com/amoeba/ACProtocol/commit/20a26f34fb8d2a7973a8de212aac07eee15ad4b6), [#2](https://github.com/amoeba/ACProtocol/pull/2)
- **Before:** Nothing between `0xF7C1` and `0xF7CA`: [`protocol.xml` L158-L159](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L158-L159)

Retail servers sent a message that the schema didn't have: `0xF7C2`, with a single `uint`. Its purpose is unknown, so `Admin_UnknownF7C2` is a placeholder name. The server sends it in the `Control` group, so that group's description changes from C2S to bidirectional.

| Source | What it does | Citation |
|---|---|---|
| ACE | Doesn't have it | Its opcodes go from `0xF7C1` to `0xF7C8`: [`GameMessageOpcode.cs` L67-L68](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/GameMessageOpcode.cs#L67-L68) |
| GDLE | Doesn't have it | No list of opcodes to link to. `grep -rniE 'F7C2\|63426' Source` finds nothing |
| Chorizite | Doesn't have it | Its opcodes go from `0xF7C1` to `0xF7CA`: [`protocol.xml` L163-L164](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L163-L164) |
| Pcaps | 46 messages in 46 captures, all with the same 8 bytes | Below |

```
C2F70000 01000000
```

All 46 are in group 2 (`Control`), from server port 8001. In every one of those captures, it's the first message from that port. They were all sent on Tuesdays between 13:01 and 13:04 UTC, on four different days.

**Not proven:** the field's meaning. It's always 1.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE TEMP TABLE hit AS SELECT * FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7C2'::UINTEGER;
SELECT fragment_group, src_port, hex(data) AS data, dayname(ts) AS day, min(ts::TIME) AS earliest, max(ts::TIME) AS latest,
  count(*) AS messages, count(DISTINCT filename) AS captures, count(DISTINCT ts::DATE) AS days
FROM hit GROUP BY ALL;
-- Whether it's the first message from port 8001 in each of those captures
SELECT count(*) AS captures, count(*) FILTER (first_opcode = '0xF7C2'::UINTEGER) AS f7c2_is_first
FROM (SELECT arg_min(opcode, ts) AS first_opcode FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND src_port = 8001 AND filename IN (SELECT filename FROM hit) GROUP BY filename);
```

</details>

## 2026-12-22: Use `GameMessageGroup` for the fragment header's group

- **Upstream:** Not submitted
- **Change:** [`948ea62`](https://github.com/amoeba/ACProtocol/commit/948ea6228475b52f1cf9e659ab23f7bf5e619afc), [#2](https://github.com/amoeba/ACProtocol/pull/2). Replaces [#1](https://github.com/amoeba/ACProtocol/pull/1), which added groups 3 and 4 to `FragmentGroup`
- **Before:** [`protocol.xml` L29-L33](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L29-L33), [`protocol.xml` L50-L62](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L50-L62), [`protocol.xml` L5843](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5843)

`FragmentGroup` and `GameMessageGroup` described the same field, and `FragmentGroup` only had groups 5, 9 and 10. Most client messages are in group 3, so their fragments had a group the schema didn't list. This removes `FragmentGroup`, uses `GameMessageGroup` in the fragment header, and changes its parent from `uint` to `ushort` to match the field's size.

| Source | What it does | Citation |
|---|---|---|
| ACE | One enum for all groups, with 2, 3 and 4 as `ControlQueue`, `WeenieQueue` and `LoginQueue`. Reads the field as a `ushort` | [`GameMessageGroup.cs` L3-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L3-L18), [`PacketFragmentHeader.cs` L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketFragmentHeader.cs#L27) |
| GDLE | The field is a `WORD`. Only names the groups it sends: 5, 9 and 10 | [`NetworkDefs.h` L38](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L38), [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | **Disagrees:** has both enums, and uses `FragmentGroup` with only 5, 9 and 10 | [`protocol.xml` L29-L33](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L29-L33), [`protocol.xml` L55-L67](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L55-L67), [`protocol.xml` L5885](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5885) |
| Pcaps | Groups 2, 3 and 4 make up 26,106,773 of 236,558,276 fragments. `FragmentGroup` had none of them | Below |

| Group | Name | Fragments | Captures | In `FragmentGroup` |
|---|---|---|---|---|
| 2 | `Control` | 1,003,182 | 2,981 | No |
| 3 | `Weenie` | 24,373,527 | 3,646 | No |
| 4 | `Logon` | 730,064 | 3,233 | No |
| 5 | `Database` | 250,714 | 2,506 | As `Event` |
| 9 | `UIQueue` | 40,427,542 | 4,098 | As `Private` |
| 10 | `SmartBox` | 169,773,247 | 3,666 | As `Object` |

**Breaking for generated code:** `FragmentGroup` is gone, and its `Event`, `Private` and `Object` are now `Database`, `UIQueue` and `SmartBox`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SELECT fragment_group, count(*) AS fragments, count(DISTINCT filename) AS captures
FROM read_ac_fragments('*/*.pcap.zst') WHERE problem IS NULL GROUP BY ALL ORDER BY ALL;
```

</details>

## 2025-12-31: Add `Invalid` (0) to `StanceMode`

- **Upstream:** Not submitted
- **Change:** [`e8a7d4a`](https://github.com/amoeba/ACProtocol/commit/e8a7d4aa8496b8d090946546f00832ca73ffede5)
- **Before:** [`protocol.xml` L2315-L2316](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2315-L2316)

`StanceMode` started at `0x3C`, but servers can send 0. It's the low 16 bits of the invalid stance, `0x80000000`.

| Source | What it does | Citation |
|---|---|---|
| ACE | `MotionStance.Invalid = 0x80000000`, written as a `ushort`, which is 0. Its own `StanceMode` has `Invalid = 0x0` | [`MotionStance.cs` L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L9), [`MovementData.cs` L208](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/MovementData.cs#L208), [`StanceMode.cs` L8](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/StanceMode.cs#L8) |
| GDLE | Looks up the 16-bit stance in `command_ids`, where entry 0 is `0x80000000` | [`MovementManager.cpp` L214](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/MovementManager.cpp#L214), [`Movement.cpp` L277-L279](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L277-279) |
| Chorizite | **Disagrees:** starts at `0x3C`, like the old schema | [`protocol.xml` L2361-L2362](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2361-L2362) |
| Pcaps | 31 retail `Movement_SetObjectMovement` messages have stance 0 | Below |

It's rare: 31 of 52,704,065 messages, in two captures. In one of them, the client sent the stance `0x80000000` 20 times. The server's first stance 0 came 0.12 seconds after the first of those:

| Capture | Message | Stance | Messages | First |
|---|---|---|---|---|
| `pkt_2017-1-30_1485772621_log` | C2S `Movement_MoveToState` | `0x80000000` | 20 | 10:38:34.737 |
| `pkt_2017-1-30_1485772621_log` | S2C `Movement_SetObjectMovement` | 0 | 30 | 10:38:34.852 |
| `pkt_2017-1-21_1485041652_log` | S2C `Movement_SetObjectMovement` | 0 | 1 | 00:09:36.529 |

**Not proven:** the comment in `protocol.xml` says emote packets send 0. These captures only show it in movement messages.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
SELECT parse_filename(filename) AS capture, printf('0x%X', opcode) AS opcode, min(ts) AS earliest, max(ts) AS latest, count(*) AS messages
FROM (SELECT filename, ts, opcode, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode IN ('0xF7B1'::UINTEGER, '0xF74C'::UINTEGER) AND size >= 24)
WHERE CASE WHEN opcode = '0xF74C'::UINTEGER THEN b(h, 18) + b(h, 19) = 0      -- MovementData's stance
  ELSE u32(h, 8) = '0xF61C'::UINTEGER AND u32(h, 12) & 2 > 0                  -- MoveToState with a stance
    AND u32(h, 16 + 4*(u32(h, 12) & 1)) = '0x80000000'::UINTEGER END
GROUP BY ALL ORDER BY ALL;
```

</details>

## 2025-12-14: Use `Command` for the commands in `InterpretedMotionState`

- **Upstream:** Not submitted
- **Change:** part of [`f890264`](https://github.com/amoeba/ACProtocol/commit/f89026477917aef4b8d011ba4c6e170dfe2f81bc)
- **Before:** [`protocol.xml` L6502-L6508](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6502-L6508). The enums are `MovementCommand`, [`protocol.xml` L2333-L2343](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2333-L2343), and `Command`, [`protocol.xml` L1905-L2314](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1905-L2314)

`ForwardCommand`, `SidestepCommand` and `TurnCommand` used `MovementCommand`, which only has 9 values for walking, running and turning. `ForwardCommand` can be any motion, such as `Dead` or `Reload`. `Command` has all of them, and both enums are a `ushort`, so the layout doesn't change.

| Source | What it does | Citation |
|---|---|---|
| ACE | All three are a `MotionCommand`, its full list of motions, written as a `ushort` | [`InterpretedMotionState.cs` L19-L21](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L19-L21), [`InterpretedMotionState.cs` L137-L144](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L137-L144) |
| GDLE | Reads each as a `WORD` and looks it up in its full list of motions | [`Movement.cpp` L1233-L1246](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L1233-1246) |
| Chorizite | **Disagrees:** uses `MovementCommand`, like the old schema | [`protocol.xml` L6544-L6550](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6544-L6550) |
| Pcaps | 4,639,654 of 15,953,195 forward commands aren't in `MovementCommand`. Every one is in `Command` | Below |

| Field | Messages with it | Not in `MovementCommand` | Not in `Command` |
|---|---|---|---|
| `ForwardCommand` | 15,953,195 | 4,639,654 | 0 |
| `SidestepCommand` | 4,905,296 | 0 | 0 |
| `TurnCommand` | 6,251,381 | 0 | 0 |

The most common ones missing from `MovementCommand` are `0xD3` `CastSpell` (1,216,460), `0x11` `Dead` (777,640), `0x33` `MagicRecoilMissile` (751,220) and `0x16` `Reload` (509,657). The layout used to read them accounts for exactly all the bytes of all 42,571,551 messages.

The captures don't need `Command` for sidestepping or turning. Those change because ACE and GDLE use one type for all three.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u16(h, o) AS b(h,o) + 256*b(h,o+1);
CREATE MACRO u32(h, o) AS u16(h,o) + 65536*u16(h,o+2);
-- Movement type 0. The flags are at 20, then the 2-byte stance and commands
CREATE TEMP TABLE m AS SELECT size,
    CASE WHEN f & 2 > 0 THEN u16(h, 24 + 2*(f & 1)) END AS forward,
    CASE WHEN f & 8 > 0 THEN u16(h, 24 + 2*bit_count(f & 3)) END AS sidestep,
    CASE WHEN f & 32 > 0 THEN u16(h, 24 + 2*bit_count(f & 11)) END AS turn,
    -- Three speeds, 8 bytes for each queued command, padding, then the object to stick to
    ((24 + 2*bit_count(f & 43) + 4*bit_count(f & 84) + 8*((f >> 7) & 127) + 3) // 4)*4 + 4*(b(h, 17) & 1) AS expected
  FROM (SELECT size, h, u32(h, 20) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER AND size >= 24)
        WHERE b(h, 16) = 0);
SELECT count(*) AS messages, count(*) FILTER (size = expected) AS exact FROM m;
-- MovementCommand has 9 values. Command has every value from 0 to 0x197 (407)
SELECT field, count(*) AS n, count(*) FILTER (v NOT IN (1, 2, 5, 6, 7, 13, 14, 15, 16)) AS not_in_movement_command,
  count(*) FILTER (v > 407) AS not_in_command
FROM (SELECT unnest(['forward', 'sidestep', 'turn']) AS field, unnest([forward, sidestep, turn]) AS v FROM m)
WHERE v IS NOT NULL GROUP BY field ORDER BY field;
SELECT printf('0x%02X', forward) AS forward, count(*) AS n FROM m WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 6;
```

</details>

## 2025-12-14: Use `Command` for the commands in `RawMotionState`

- **Upstream:** Replaced by [4-byte fields](#2026-12-24-make-the-stance-and-commands-in-rawmotionstate-4-bytes)
- **Change:** part of [`f890264`](https://github.com/amoeba/ACProtocol/commit/f89026477917aef4b8d011ba4c6e170dfe2f81bc)
- **Before:** [`protocol.xml` L6385-L6406](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6385-L6406)

This made the same change as the entry above to the motion state that clients send. The type was still wrong: `Command` is 2 bytes, but these fields are 4. The entry that replaces this one has the evidence.

## 2025-12-10: Rename `InterpertedMotionState` to `InterpretedMotionState`

- **Upstream:** Not submitted
- **Change:** [`e5b0cef`](https://github.com/amoeba/ACProtocol/commit/e5b0cefe03dc201ee51c20b94a1bb0e107f07271)
- **Before:** [`protocol.xml` L1894](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1894), [`protocol.xml` L6465](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6465), [`protocol.xml` L6493](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6493)

Fixes a misspelling in the type and in the `MovementType` value. Nothing changes on the wire.

| Source | What it does | Citation |
|---|---|---|
| ACE | `InterpretedMotionState` | [`InterpretedMotionState.cs` L30](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L30) |
| GDLE | `InterpretedMotionState` | [`Movement.h` L139](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L139) |
| Chorizite | **Disagrees:** `InterpertedMotionState`, from its copy of the schema | [`protocol.xml` L1940](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1940), [`protocol.xml` L6535](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6535) |
| Pcaps | Doesn't apply: names aren't sent | |

**Breaking for generated code:** the type and enum value have new names.

## 2025-12-06: Use `SkillId` as the key of `ACQualities.Skills`

- **Upstream:** Merged on 2026-02-13 in [ACClientLib/ACProtocol#3](https://github.com/ACClientLib/ACProtocol/pull/3)
- **Change:** [`bd31c2d`](https://github.com/amoeba/ACProtocol/commit/bd31c2d6b6b24d1f73a996ade8280805841f1ace)
- **Before:** [`protocol.xml` L5487](https://github.com/amoeba/ACProtocol/blob/f02f873b01d14b73679647cabb250d765357c99e/protocol.xml#L5487)

The table's key was `Skill`, the 28-byte structure that's also its value. The key is a 4-byte skill ID.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the skill's ID as a `uint`, then its data | [`GameEventPlayerDescription.cs` L304-L320](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventPlayerDescription.cs#L304-L320) |
| GDLE | A hash table of `STypeSkill`, the skill ID enum, to `Skill` | [`Qualities.cpp` L4838-L4843](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L4838-4843), [`GameStatEnums.h` L929](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameStatEnums.h#L929) |
| Chorizite | `SkillId` | [`protocol.xml` L5525](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5525) |
| Pcaps | All 4,366 retail `Login_PlayerDescription` messages have distinct, valid skill IDs when read with a 4-byte key. None can be read with a 28-byte key | Below |

| Skill tables | Skills | Valid with a 4-byte key | Too short for a 28-byte key | Invalid training levels with a 28-byte key |
|---|---|---|---|---|
| 4,366 | 196,024 | 4,366 | 477 | 3,889 |

<details>
<summary>Query and script (prints counts only)</summary>

```sql
LOAD ac_pcap;
COPY (SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND size > 60
    AND hex(data[13:16]) = '13000000') TO '/tmp/player_descriptions.csv';
```

The file has character data in it, so delete it afterwards.

```python
# Checks the skill table in Login_PlayerDescription. Prints counts only, never character data.
import csv, struct, sys, collections
csv.field_size_limit(10**9); c = collections.Counter(); files = set()
def u16(d, o): return struct.unpack_from('<H', d, o)[0]
def u32(d, o): return struct.unpack_from('<I', d, o)[0]
for r in csv.DictReader(open(sys.argv[1])):
    d = bytes.fromhex(r['h']); o = 24; f = u32(d, 16)
    for bit, size in ((1, 8), (0x80, 12), (2, 8), (4, 12), (0x10, None), (8, 8), (0x40, 8), (0x20, 36)):
        if not f & bit: continue
        n = u16(d, o); o += 4
        for _ in range(n):
            if size: o += size
            else: l = 2 + u16(d, o + 4); o += 4 + l + -l % 4
    q = u32(d, o); has_health = u32(d, o + 4); o += 8
    c['messages'] += 1; files.add(r['filename'])
    if not q & 2: c['no skills'] += 1; continue
    if q & 1:
        c['attribute flags 0x1FF'] += u32(d, o) == 0x1FF; o += 4 + 6*12 + 3*16
    n = u16(d, o); o += 4; c['skills'] += n
    # 4-byte key, then PointsRaised, AdjustPP, TrainingLevel (0-3), ...: 32 bytes for each skill
    ok = all(1 <= u32(d, o + 32*i) <= 54 and u32(d, o + 32*i + 8) <= 3 for i in range(n))
    keys = {u32(d, o + 32*i) for i in range(n)}
    c['every key is a distinct skill ID'] += ok and len(keys) == n
    c['a 28-byte key would fit in the message'] += o + 56*n <= len(d)
    if o + 56*n <= len(d): c['28-byte key also gives valid training levels'] += all(u32(d, o + 56*i + 32) <= 3 for i in range(n))
print(len(files), dict(c))
```

</details>

## 2025-12-06: Remove `EnchantmentMask`

- **Upstream:** Not submitted. Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L5241-L5246](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5241-L5246)

All four values were `0x03912021`, which can't be right for a mask, and nothing in the schema used it. `EnchantmentRegistryFlags` already has the correct values ([`protocol.xml` L4430-L4435](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L4430-L4435)), and `EnchantmentRegistry` uses it ([`protocol.xml` L5618](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5618)).

| Source | What it does | Citation |
|---|---|---|
| ACE | `EnchantmentMask` is 1, 2, 4 and 8, the same as `EnchantmentRegistryFlags` | [`EnchantmentCategory.cs` L6-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EnchantmentCategory.cs#L6-L12), [`EnchantmentRegistry.cs` L86-L94](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/EnchantmentRegistry.cs#L86-L94) |
| GDLE | No such enum. Tests the bits directly, with 1 for multiplicative and 2 for additive | [`Qualities.cpp` L2125-L2145](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L2125-2145) |
| Chorizite | **Disagrees:** has the enum with the same four `0x03912021` values. Its `EnchantmentRegistryFlags` is 1, 2, 4 and 8 | [`EnchantmentMask.generated.cs` L14-L23](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Enums/EnchantmentMask.generated.cs#L14-L23), [`EnchantmentRegistryFlags.generated.cs` L18-L27](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Enums/EnchantmentRegistryFlags.generated.cs#L18-L27) |
| Pcaps | Not checked: no message used the enum | `grep EnchantmentMask protocol.xml` in the upstream version only finds the enum itself |

## 2025-12-06: Remove `Undef` from `PortalBitmask`

- **Upstream:** Not ready. ACE and GDLE suggest keeping `Undef` and removing `NotPassable` instead. Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L2879-L2881](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2879-L2881)

`Undef` and `NotPassable` were both 0. Languages such as Rust don't allow two enum values with the same number, so this kept only `NotPassable`.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** keeps `Undef` and comments out `NotPassable` | [`PortalBitmask.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/PortalBitmask.cs#L8-L9) |
| GDLE | **Disagrees:** 0 is `UNDEF`. It has no `NotPassable` | [`GameEnums.h` L5149-L5151](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L5149-5151) |
| Chorizite | Has both | [`protocol.xml` L2925-L2927](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2925-L2927) |
| Pcaps | Doesn't apply: they can't show which name is right | |

## 2025-12-06: Remove `Invalid_VendorEmoteType` from `EmoteType`

- **Upstream:** Not submitted. Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L1144-L1146](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1144-L1146)

It had the same value as `Invalid_EmoteType`, 0. Languages such as Rust don't allow that. Its name is also for a different enum: vendor emotes have their own types.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** has both `Invalid` and `InvalidVendor` as 0. Vendor emote types are a separate enum, `VendorType` | [`EmoteType.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EmoteType.cs#L8-L9), [`VendorType.cs` L4-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/VendorType.cs#L4-L12) |
| GDLE | Only has `Invalid_EmoteType`. Vendor emote types are a separate enum | [`GameEnums.h` L2575-L2578](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2575-2578), [`GameEnums.h` L2012-L2020](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2012-2020) |
| Chorizite | Only has `Invalid` | [`protocol.xml` L1191-L1193](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1191-L1193) |
| Pcaps | Doesn't apply: they can't show which name is right | |

## 2025-12-06: Remove `Observer` from `GameMessageGroup`

- **Upstream:** Not ready. ACE has `Observer` as `0x0B`, so correcting the value may be better than removing it. Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L58-L61](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L58-L61)

`Observer` was `0x0008`, the same as `SecureLogin`. It came after `SmartBox` (`0x000A`), so `0x0008` was probably a typo for `0x000B`.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** `SecureLoginQueue` is `0x08` and `ObserverQueue` is `0x0B` | [`GameMessageGroup.cs` L13-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L13-L16) |
| GDLE | Doesn't have either. Only names 5, 9 and 10 | [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | Has both as `0x0008`, like the old schema | [`protocol.xml` L63-L66](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L63-L66) |
| Pcaps | Neither 8 nor 11 appears in 236,558,276 fragments, so they don't settle it | The query under [the fragment header's group](#2026-12-22-use-gamemessagegroup-for-the-fragment-headers-group) |
