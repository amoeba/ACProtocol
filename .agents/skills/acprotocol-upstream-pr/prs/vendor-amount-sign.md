**Title:** ItemProfile: read PackedAmount as signed, so that -1 works in Amount and PwdType

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

In `ItemProfile`, `Amount` and `PwdType` can both be -1, but neither can ever come out as -1:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6083-L6095

- **`Amount`:** the mask drops the sign, so an unlimited supply is 16777215 instead of -1.
- **`PwdType`:** `PackedAmount` is unsigned, so the shift gives 255 instead of -1, and the first case never matches. The item's description isn't read.

This makes `PackedAmount` an `int`, and takes `Amount` from it with shifts that keep the sign.

## Why this is right

The retail client does the same. It treats the 4 bytes as a signed number, and extends the sign of the low 24 bits into `amount`, which is an `int`. It then shifts the number right by 24 and compares it with -1 and 1.

In the retail captures, all 10,004 vendor messages with items have `0xFFFFFFFF` as the first item's `PackedAmount`. That's -1 for both: an unlimited supply, and the first case.

| Source | Says | Link |
|---|---|---|
| Retail client | `ItemProfile::UnPack` extends the sign, and compares the high byte with -1 | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L509749-L509771), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L507021-L507043), [`acclient.h` L37209-L37214](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37209-L37214) |
| Retail captures | The first `PackedAmount` is `0xFFFFFFFF` in all 10,004 messages | Query below |
| ACE | Writes the low 24 bits of a signed amount, where -1 is unlimited | [`GameEventApproachVendor.cs` L54-L58](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventApproachVendor.cs#L54-L58) |
| GDLE | Extends the sign from bit 23 | [`VendorProfile.cpp` L33-L37](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L33-37) |
| Chorizite | Has the same bug, in both | [`ItemProfile.generated.cs` L22-L33](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L22-L33) |

## What I'm not sure about

The query only checks the first item in each message, as finding the others means reading every description.

This relies on `>>` keeping the sign of a signed number. It does in C#, Java, JavaScript, Rust and Go, and in practice in C++.

## Effect

The same bytes are read, but items from vendors now get their descriptions. In generated code, `PackedAmount` changes from unsigned to signed.

I regenerated Chorizite's bindings with this change, and they compile. `Amount` becomes `(int)((PackedAmount << 8) >> 8)`, on an `int`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, target, sequence, event, then the vendor. The category string is at 52, then the number of items
SELECT printf('0x%08X', u32(h, item)) AS packed_amount, count(*) AS messages, count(DISTINCT filename) AS captures
FROM (SELECT filename, h, 52 + 4*((2 + b(h,52) + 256*b(h,53) + 3) // 4) + 4 AS item
      FROM (SELECT filename, hex(data) AS h FROM read_ac_messages('**/*.pcap')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '62000000'))
WHERE u32(h, item - 4) > 0
GROUP BY ALL ORDER BY messages DESC;
```

The result, over 4,257 captures:

| The first item's `PackedAmount` | Messages | Captures |
|---|---|---|
| `0xFFFFFFFF` | 10,004 | 852 |

</details>
