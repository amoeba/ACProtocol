**Title:** Swap the names of Writing_BookAddPage and Writing_BookData (C2S)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The names of `0x00AA` and `0x00AC` are the wrong way round. Their descriptions are right: `0x00AA` asks for the book's data, and `0x00AC` adds a page:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7072-L7074

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7080-L7082

This swaps the two names. Each number keeps its description and its field.

## Why this is right

The retail client has a function for each. `Event_BookAddPage` sends 172, which is `0x00AC`. `Event_BookData` sends 170, which is `0x00AA`.

The retail captures agree. All 28 of the `0x00AC` actions were answered within 5 seconds with `Writing_BookAddPageResponse`, for the same book.

| Source | Says | Link |
|---|---|---|
| Retail client | `BookAddPage` is `0x00AC`, and `BookData` is `0x00AA` | [2013 `BookAddPage`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L706080-L706102), [2013 `BookData`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L706130-L706152), [2015 `BookAddPage`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L690818-L690841), [2015 `BookData`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L690869-L690892) |
| Retail captures | `0x00AC` is answered as adding a page. None have `0x00AA` | Query below |
| ACE | `BookData` is `0x00AA`, and `BookAddPage` is `0x00AC` | [`GameActionType.cs` L60-L62](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/GameActionType.cs#L60-L62) |
| GDLE | **Has the old names,** but ignores both actions, so nothing there depends on them | [`GameEnums.h` L4126-L4128](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4126-4128), [`ClientEvents.cpp` L2962-L2976](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2962-2976) |
| Chorizite | Has the same bug: the old names, with these descriptions | [`protocol.xml` L337-L339](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L337-L339), [`protocol.xml` L7114](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7114), [`protocol.xml` L7122](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7122) |

## What I'm not sure about

Nothing.

## Effect

The same bytes are read. **Code that uses these names still compiles, but it now means the other action,** as both have the same field. Check any code that sends or handles either of them.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE books AS
  SELECT filename, ts, size, opcode = '0xF7B0'::UINTEGER AS answer,
    CASE WHEN answer THEN 'B6' ELSE hex(data[9:9]) END AS kind,
    CASE WHEN answer THEN hex(data[17:20]) ELSE hex(data[13:16]) END AS book
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'B6000000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) IN ('AA000000', 'AC000000')));
SELECT kind, count(*) AS messages, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (EXISTS (SELECT 1 FROM books o WHERE o.answer <> b.answer
    AND o.filename = b.filename AND o.book = b.book
    AND CASE WHEN b.answer THEN b.ts - o.ts ELSE o.ts - b.ts END
      BETWEEN INTERVAL 0 SECOND AND INTERVAL 5 SECOND)) AS paired
FROM books b GROUP BY kind ORDER BY kind;
```

The result, over 4,257 captures. `B6` is `Writing_BookAddPageResponse`.

| Message | Messages | Captures | Size | With the other one, for the same book within 5 seconds |
|---|---|---|---|---|
| `AC` | 28 | 20 | 16 | 28 |
| `B6` | 28 | 20 | 28 | 28 |

</details>
