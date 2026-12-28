**Title:** Qualities_PrivateUpdateFloat, Qualities_UpdateFloat: change Value to a double

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Value` is an 8-byte `double` in these two messages, but the schema has a 4-byte `float`. The value is wrong, and 4 bytes are left over:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8033-L8043

This changes both to `double`.

## Why this is right

All 4,135 of these messages in the retail captures are exactly the right size for a `double`, and 4 bytes too long for a `float`.

| Source | Says | Link |
|---|---|---|
| Retail client | Reads an 8-byte floating point number in both | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L712356-L712361), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L696487-L696501) |
| Retail captures | All 4,135 have 8 bytes, and all are sensible as a `double` | Query below |
| ACE | Writes a `double` in both | [`GameMessagePrivateUpdatePropertyFloat.cs` L8-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePrivateUpdatePropertyFloat.cs#L8-L13), [`GameMessagePublicUpdatePropertyFloat.cs` L16-L22](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePublicUpdatePropertyFloat.cs#L16-L22) |
| GDLE | Writes a `double` in both | [`WeenieObject.cpp` L1265](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1265), [`WeenieObject.cpp` L1274](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1274) |
| Chorizite | Has the same bug: a `float` | [`protocol.xml` L8079-L8089](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8079-L8089) |

## What I'm not sure about

Nothing.

## Effect

Both messages are read correctly. In generated code, `Value` changes from `float` to `double`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- If it's a double, its last two bytes have the exponent. This ignores the sign.
SELECT printf('0x%04X', opcode) AS message, size, count(*) AS messages,
       count(DISTINCT filename) AS captures,
       count(*) FILTER (
         hex(data[size - 7:size]) = '0000000000000000'
         OR ('0x' || hex(data[size:size]) || hex(data[size - 1:size - 1]))::UINTEGER // 16 % 2048
            BETWEEN 1023 - 20 AND 1023 + 31
       ) AS sensible_double,
       count(*) FILTER (hex(data[size - 7:size]) = '0000000000000000') AS zero
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated
  AND opcode IN ('0x02D3'::UINTEGER, '0x02D4'::UINTEGER)
GROUP BY ALL ORDER BY 1, 2;
```

The result, over 4,257 captures. "Sensible" means 0, or from 2<sup>-20</sup> to 2<sup>32</sup> without its sign.

| Message | Size | Size with a `float` | Messages | Captures | Sensible as a `double` | Exactly 0 |
|---|---|---|---|---|---|---|
| `0x02D3` | 17 | 13 | 4,085 | 1,528 | 4,085 | 693 |
| `0x02D4` | 21 | 17 | 50 | 26 | 50 | 7 |

</details>
