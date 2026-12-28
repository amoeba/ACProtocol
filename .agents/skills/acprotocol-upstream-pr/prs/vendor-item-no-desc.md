**Title:** ItemProfile: add an empty case for items without a description

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`ItemProfile` has no case for `PwdType` 0, which clients send for every item they buy or sell:

https://github.com/ACClientLib/ACProtocol/blob/1263dbe4ba204335dc7860b72f309013db79d8f9/protocol.xml#L6097-L6104

This adds an empty case for 0, and says in the text that 0 means neither description.

## Why this is right

In the retail captures, all 9,074 items that players bought or sold have 0 there. The sizes of the messages leave no room for a description.

A generator can't tell from the schema whether a value without a case is valid. Mine, [asheron-rs](https://github.com/amoeba/asheron-rs), returns an error for one, so it couldn't read these messages.

| Source | Says | Link |
|---|---|---|
| Retail captures | All 9,074 items have 0, and no description | Query below |
| ACE | Reads only an amount and an ID for each item | [`GameActionBuyItems.cs` L17-L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionBuyItems.cs#L17-L27), [`GameActionSellItems.cs` L17-L25](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionSellItems.cs#L17-L25) |
| GDLE | Writes 0 when there's no description | [`VendorProfile.cpp` L17-L27](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L17-27) |
| Chorizite | Doesn't have the case either, but its reader skips values without one | [`ItemProfile.generated.cs` L56-L65](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L56-L65) |

## What I'm not sure about

Whether you want empty cases in the schema. `LoginRequestHeader` doesn't have one for the auth type without a password or ticket.

## Effect

The same bytes are read. Generators that reject unknown values now accept 0. In Chorizite's generated code, this adds a `case 0:` that does nothing, and it compiles.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, sequence, action, vendor and count (20 bytes), then an amount and ID for each item. Buying
-- ends with the alternate currency
SELECT CASE u32(h,8) WHEN 95 THEN 'Vendor_Buy' ELSE 'Vendor_Sell' END AS action,
  count(*) AS messages, count(DISTINCT filename) AS captures, sum(u32(h,16)) AS items,
  count(*) FILTER (size = 20 + 8*u32(h,16) + CASE u32(h,8) WHEN 95 THEN 4 ELSE 0 END) AS exact_without_descriptions,
  sum(len(list_filter(range(0, u32(h,16)), lambda i: b(h, 23 + 8*i) = 0))) AS items_with_high_byte_0
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER
        AND hex(data[9:12]) IN ('5F000000', '60000000'))
GROUP BY ALL ORDER BY action;
```

The result, over 4,257 captures:

| Action | Messages | Captures | Items | Messages with the exact size without descriptions | Items with 0 |
|---|---|---|---|---|---|
| `Vendor_Buy` | 4,456 | 522 | 4,534 | 4,456 | 4,534 |
| `Vendor_Sell` | 1,474 | 320 | 4,540 | 1,474 | 4,540 |

</details>
