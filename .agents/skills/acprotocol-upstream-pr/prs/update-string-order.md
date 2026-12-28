**Title:** Qualities_UpdateString: read the property before the object

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

Retail servers sent the property first in this message, and then the object. The schema has them the other way round:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8050-L8055

This swaps them, and notes in the text that the client reads them the other way round. Both are 4 bytes, so nothing else moves.

The other updates of objects, such as `Qualities_UpdateInt`, do have the object first, and stay as they are.

## Why this is right

In all 6,396 of these messages in the retail captures, the first number is a small `PropertyString`, such as 1 (`Name`) or 39 (`TinkerName`). The second is `0x73B9C051` or more, which can only be an object. For 6,372 of them, the server had sent that object in the same capture.

| Source | Says | Link |
|---|---|---|
| Retail captures | The property is first in all 6,396 messages, on all 9 servers | Queries below |
| Retail client | **Reads the object first,** so it ignores what retail servers sent. See below | [2015: reads it](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394012-L394017), [2015: looks it up](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L391547-L391551), [2013: reads it](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L394017-L394022), [2013: its name, `sender`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L392178), [2013: looks it up](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L391592-L391596) |
| ACE | Writes the property first | [`GameMessagePublicUpdatePropertyString.cs` L19-L23](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePublicUpdatePropertyString.cs#L19-L23) |
| GDLE | **Writes the object first** | [`WeenieObject.cpp` L1319-L1323](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1319-1323) |
| Chorizite | Has the same order as the schema has now | [`protocol.xml` L8096-L8100](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8096-L8100) |

## Why the client disagrees

It looks like a bug in the retail game that nobody noticed. The client takes the first number as the object's ID and looks it up. Retail servers sent the property there, so for a name it looks for object 1. There's no such object, and the client then ignores the message without an error.

That's easy to miss, because players had the right name anyway: 5,916 of the 5,968 names in these messages are also in the `Item_CreateObject` for the same object.

## What I'm not sure about

Whether you want the schema to follow what servers sent or what the client reads, as the two differ here. I chose what servers sent, since that's what a reader of real traffic gets.

## Effect

The property and the object get the right values. In generated code, the two fields change places, and no names or types change. Traffic from GDLE has the old order, so it would be misread after this.

**For servers:** the retail client only acts on this message if the object comes first. With this change, code that writes it does what retail servers did, and the client ignores it.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE m AS
SELECT filename, opcode, size,
       '0x' || hex(data[9:9]) || hex(data[8:8]) || hex(data[7:7]) || hex(data[6:6]) AS a,
       '0x' || hex(data[13:13]) || hex(data[12:12]) || hex(data[11:11]) || hex(data[10:10]) AS b,
       ('0x' || hex(data[18:18]) || hex(data[17:17]))::UINTEGER AS length
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0x02D6'::UINTEGER;
-- Objects that the server had shown to the client in the same capture
CREATE TEMP TABLE objects AS
SELECT DISTINCT filename,
       '0x' || hex(data[8:8]) || hex(data[7:7]) || hex(data[6:6]) || hex(data[5:5]) AS id
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER
  AND filename IN (SELECT filename FROM m);
SELECT a::UINTEGER AS first, count(*) AS messages,
       count(*) FILTER (size = (18 + length + 3) // 4 * 4) AS exact_size,
       min(b) AS lowest_second, max(b) AS highest_second,
       count(*) FILTER (EXISTS (FROM objects o WHERE o.filename = m.filename AND o.id = m.b)) AS second_is_object,
       count(*) FILTER (EXISTS (FROM objects o WHERE o.filename = m.filename AND o.id = m.a)) AS first_is_object
FROM m GROUP BY 1 ORDER BY 1;
SELECT count(*) AS messages, count(DISTINCT filename) AS captures, count(DISTINCT split_part(filename, '/', -2)) AS servers FROM m;
```

The result, over 4,257 captures:

| First number | `PropertyString` | Messages | Exact size | Lowest second number | The second is an object in the capture | The first is |
|---|---|---|---|---|---|---|
| 1 | `Name` | 5,968 | 5,968 | `0x73B9C051` | 5,961 | 0 |
| 7 | `Inscription` | 1 | 1 | `0xDC8A5F8A` | 1 | 0 |
| 8 | `ScribeName` | 1 | 1 | `0xDC8A5F8A` | 1 | 0 |
| 14 | `Use` | 14 | 14 | `0x9BCDE846` | 11 | 0 |
| 16 | `LongDesc` | 47 | 47 | `0x80014CF2` | 46 | 0 |
| 23 | `ScribeAccount` | 1 | 1 | `0xDC8A5F8A` | 1 | 0 |
| 25 | `CraftsmanName` | 44 | 44 | `0x800081D2` | 41 | 0 |
| 39 | `TinkerName` | 260 | 260 | `0x80012168` | 255 | 0 |
| 40 | `ImbuerName` | 46 | 46 | `0x805BDF0B` | 44 | 0 |
| 52 | `GearPlatingName` | 14 | 14 | `0x9BCDE846` | 11 | 0 |

```sql
SELECT printf('0x%04X', opcode) AS message, count(*) AS messages,
       count(*) FILTER (('0x' || hex(data[9:9]))::UINTEGER >= 16) AS object_first
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode % 2 = 0
  AND opcode BETWEEN '0x02CE'::UINTEGER AND '0x02EA'::UINTEGER
GROUP BY opcode ORDER BY opcode;
```

The result, over the same captures, shows that only this message (`0x02D6`) doesn't have the object first:

| Message | Messages | Object first |
|---|---|---|
| `0x02CE` | 620,868 | 620,868 |
| `0x02D2` | 622,609 | 622,609 |
| `0x02D4` | 50 | 50 |
| `0x02D6` | 6,396 | 0 |
| `0x02D8` | 20,055 | 20,055 |
| `0x02DA` | 875,858 | 875,858 |
| `0x02E2` | 359 | 359 |

This one counts the names that the server had also sent, or sent later, when it created the object:

```sql
-- Names that servers sent in this message, and whether the server also created the object with that name
CREATE TEMP TABLE names AS
SELECT filename, hex(data[10:13]) AS object, hex(data[17:]) AS name FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0x02D6'::UINTEGER AND hex(data[6:9]) = '01000000';
CREATE TEMP TABLE created AS
SELECT filename, hex(data[5:8]) AS object, hex(data) AS message FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER AND filename IN (SELECT filename FROM names);
SELECT count(*) AS names, count(*) FILTER (EXISTS (FROM created c
  WHERE c.filename = n.filename AND c.object = n.object AND contains(c.message, n.name))) AS created_with_that_name
FROM names n;
```

The result, over the same captures, is 5,916 of 5,968.

</details>
