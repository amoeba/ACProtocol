**Title:** Social_CharacterTitleTable: add the missing first field

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Social_CharacterTitleTable` starts with 4 bytes that the schema doesn't have, so every field is read 4 bytes early:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7408-L7411

This adds them as `Version`, a `uint` that's always 1.

## Why this is right

All 4,412 of these messages in the retail captures start with 1, and all of them fit exactly with this field. For example, a server sent this for a character with one title, after the event's opcode:

```
01000000  Version       1
89000000  DisplayTitle  137
01000000  Titles        1 title
89000000                137
```

Without `Version`, that's display title 1, and then 137 titles in the 8 bytes that are left.

| Source | Says | Link |
|---|---|---|
| Retail client | `CharacterTitleTable::UnPack` skips 4 bytes, then reads the display title and the list. `Pack` writes 1 there | [2015 `UnPack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L495769-L495783), [2015 `Pack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L495748-L495766), [2013 `UnPack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L498080-L498095), [2013 `Pack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L498059-L498077) |
| Retail captures | All 4,412 messages fit with this field. 3 fit without it | Query below |
| ACE | Writes 1, then the display title | [`GameEventCharacterTitle.cs` L10-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventCharacterTitle.cs#L10-L18) |
| GDLE | Writes 1, then the display title | [`Player.cpp` L3490-L3498](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L3490-3498) |
| Chorizite | Has the same bug: starts with the display title | [`protocol.xml` L7450-L7453](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7450-L7453) |

The 3 that also fit without it are coincidences. It happens when the display title's ID is one more than the number of titles.

## What I'm not sure about

The name `Version`. The client writes 1 and ignores it when reading, and nothing names it.

## Effect

The message is now read correctly. Before, `DisplayTitle` was always 1, and `Titles` was wrong. Generated code gets the new field.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE OR REPLACE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE OR REPLACE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);

SELECT count(*) AS messages,
  count(DISTINCT filename) AS captures,
  count(*) FILTER (u32(h,16) = 1) AS version_is_1,
  count(*) FILTER (28 + 4*u32(h,24) = size) AS with_version_exact,
  count(*) FILTER (24 + 4*u32(h,20) = size) AS without_version_exact
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('**/*.pcap')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND size >= 28)
WHERE u32(h,12) = 41;
```

The result, over 4,257 captures:

| Messages | Captures | Version is 1 | Exact with it | Exact without it |
|---|---|---|---|---|
| 4,412 | 2,106 | 4,412 | 4,412 | 3 |

</details>
