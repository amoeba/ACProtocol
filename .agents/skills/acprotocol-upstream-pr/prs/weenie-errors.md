**Title:** WeenieError: add four reasons that servers send when an attempt fails

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Character_ServerSaysAttemptFailed` has a `WeenieError` as its reason:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7913-L7916

Retail servers also send four reasons there that the schema only has in `WeenieErrorWithString`. This adds them to `WeenieError`, with the same names.

## Why this is right

These four are in 3,718 of the 34,422 messages in the retail captures. The server usually sends the same number in `Communication_WeenieErrorWithString` within a second, so it means the same in both:

| Value | Name | Messages | With the same number in `Communication_WeenieErrorWithString` |
|---|---|---|---|
| `0x001E` | `IsTooBusyToAcceptGifts` | 512 | 512 |
| `0x002B` | `CannotCarryAnymore` | 240 | 240 |
| `0x03EF` | `IsNotAcceptingGiftsRightNow` | 31 | 11 |
| `0x04CE` | `AiRefuseItemDuringEmote` | 2,935 | 2,935 |

The retail client expects them too. It has a list of 7 reasons in this message for which it doesn't show its general error text, and these are 4 of the 7.

| Source | Says | Link |
|---|---|---|
| Retail client | Checks for 30, 43, 1007 and 1230, which are these four, in this message | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394926-L394932) |
| Retail captures | Servers send all four in this message | Query below |
| ACE | Only has them in `WeenieErrorWithString`. It doesn't send them in this message | [`WeenieErrorWithString.cs` L19](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L19), [`WeenieErrorWithString.cs` L24](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L24), [`WeenieErrorWithString.cs` L64](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L64), [`WeenieErrorWithString.cs` L134](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L134) |
| GDLE | Has one list for both kinds, with all four. It sends `0x03EF` in this message | [`GameEnums.h` L875](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L875), [`GameEnums.h` L888](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L888), [`GameEnums.h` L936](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L936), [`GameEnums.h` L1129](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L1129), [`Monster.cpp` L1595](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Monster.cpp#L1595) |
| Chorizite | Has the same bug: only in `WeenieErrorWithString` | [`protocol.xml` L710-L711](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L710-L711), [`protocol.xml` L722-L723](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L722-L723), [`protocol.xml` L762-L763](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L762-L763), [`protocol.xml` L942-L943](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L942-L943) |

## What I'm not sure about

For 20 of the 31 messages with `0x03EF`, no message with the text came within a second. Its name rests on the other 11, and on GDLE.

## Effect

The same bytes are read. Readers that reject unknown enum values can now read these messages.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE events AS
  SELECT filename, ts, hex(data[13:16]) AS event, hex(data[17:20]) AS first, hex(data[21:24]) AS second
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('A0000000', '8B020000');

-- the reason is the second field of 0x00A0, and the first of Communication_WeenieErrorWithString
SELECT failed.second AS reason, count(*) AS events, count(DISTINCT filename) AS captures,
  count(*) FILTER (EXISTS (SELECT 1 FROM events AS text
    WHERE text.event = '8B020000' AND text.filename = failed.filename AND text.first = failed.second
      AND text.ts BETWEEN failed.ts - INTERVAL 1 SECOND AND failed.ts + INTERVAL 1 SECOND)) AS with_text
FROM events AS failed WHERE event = 'A0000000' GROUP BY reason ORDER BY reason;
```

The result, over 4,257 captures. The bytes are in the order of the message. This leaves out the 29 reasons that `WeenieError` already has.

| Reason | Messages | Captures | With the text |
|---|---|---|---|
| `1E000000` | 512 | 74 | 512 |
| `2B000000` | 240 | 33 | 240 |
| `CE040000` | 2,935 | 23 | 2,935 |
| `EF030000` | 31 | 23 | 11 |

</details>
