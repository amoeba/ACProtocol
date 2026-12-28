**Title:** Add the S2C event Writing_BookModifyPageResponse (0x00B5)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The schema has the server's answers to adding and deleting a page of a book, but not its answer to editing one, `0x00B5`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L189-L191

This adds it, with the same three fields as the other two: the book, the page and whether it worked.

## Why this is right

In the retail captures, clients edited a page 246 times, and servers sent `0x00B5` 246 times. Each one has the same book and page as an edit in the 30 seconds before it. All of them are exactly the size of these three fields.

The number and the name also fit. These four requests each have an answer that's exactly 10 higher, and this is the only one that the schema doesn't have:

| Client asks | Server answers |
|---|---|
| `0x00AB` `BookModifyPage` | **`0x00B5`, missing** |
| `0x00AC` `BookAddPage` | `0x00B6` `BookAddPageResponse` |
| `0x00AD` `BookDeletePage` | `0x00B7` `BookDeletePageResponse` |
| `0x00AE` `BookPageData` | `0x00B8` `BookPageDataResponse` |

The schema calls `0x00AC` `BookData` now. #37 fixes that, and this table has the fixed name.

| Source | Says | Link |
|---|---|---|
| Retail client | Ignores it: goes from `0x00B4` to `0x00B6`. The text of the message says so | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394945-L394966), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L394966-L394993) |
| Retail captures | 246 messages, one for each edit | Query below |
| ACE | Sends it after each edit, with these fields | [`GameEventType.cs` L22](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L22), [`GameEventBookModifyPageResponse.cs` L7-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventBookModifyPageResponse.cs#L7-L13) |
| GDLE | Doesn't have it, as it ignores edits | [`ClientEvents.cpp` L2967-L2971](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2967-2971) |
| Chorizite | Has the same bug: goes from `0x00B4` to `0x00B6` | [`protocol.xml` L194-L196](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L194-L196) |

## What I'm not sure about

Whether the last field is really `Success`. Every edit in the captures worked, so it's always 1. The name is from ACE and the two events after this one.

## Effect

Readers that stop at unknown events can now read this one. Generated code gets a new message, and nothing else changes.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE pages AS
  SELECT filename, ts, size, opcode = '0xF7B0'::UINTEGER AS answer,
    CASE WHEN answer THEN hex(data[17:24]) ELSE hex(data[13:20]) END AS book_and_page,
    hex(data[25:28]) AS success
  FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'B5000000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'AB000000'));
SELECT count(*) AS answers, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (success = '01000000') AS success,
  (SELECT count(*) FROM pages WHERE NOT answer) AS edits,
  count(*) FILTER (EXISTS (SELECT 1 FROM pages e WHERE NOT e.answer AND e.filename = p.filename
    AND e.book_and_page = p.book_and_page AND e.ts BETWEEN p.ts - INTERVAL 30 SECOND AND p.ts)) AS after_that_edit
FROM pages p WHERE answer;
```

The result, over 4,257 captures:

| Answers | Captures | Size | `Success` is 1 | Edits | Answers after an edit to the same page |
|---|---|---|---|---|---|
| 246 | 40 | 28, all of them | 246 | 246 | 246 |

The 28 bytes are 16 of header and 12 for the three fields.

</details>
