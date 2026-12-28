**Title:** PHashTable: replace Buckets, which was wrong, with BucketSizeIndex

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The top byte of a `PHashTable`'s size isn't a power of two. It's an index into a list of bucket counts in the client, so 3 means 89 buckets, not 8:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5357-L5363

This replaces `Buckets` with `BucketSizeIndex`. Its text has the list, and says that the entries must be in the order of their buckets. `Count` and the entries stay as they are.

## Why this is right

It matters to code that writes these tables. The retail client uses the index to look up the number of buckets. It then expects the entries in the order of their buckets, and drops any whose bucket is lower than that of the entry before.

The retail captures show the same. Every table of a house's guests has 3 in the top byte. 64 of them have two or more entries, and all 64 are sorted by ID modulo 89. No other number of buckets fits more than 6 of them.

| Source | Says | Link |
|---|---|---|
| Retail client | Looks up the top byte in `g_bucketSizesBegin`, and packs it as an index into that | [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L473391-L473396), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L473434-L473436), [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L447801-L447804) |
| Retail client | `add_for_unpacking` refuses an entry with a lower bucket than the one before | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L447914-L447926) |
| Retail captures | All 64 tables are in the order of 89 buckets | Query below |
| ACE | Writes 3 in the top byte, as 768 in a 16-bit field, and sorts by ID modulo 89. Its comments say that 89 is from the client's list, but that the 768 is unused | [`RestrictionDB.cs` L82-L98](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/RestrictionDB.cs#L82-L98) |
| GDLE | **Uses the top byte as the number of buckets itself,** and ignores it when reading | [`Packable.h` L448](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/Packable.h#L448), [`Packable.h` L483-L486](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/Packable.h#L483-486) |
| Chorizite | Has the same bug: the power of two. Its reader doesn't use it | [`protocol.xml` L5401](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5401), [`BinaryReaderExtensions.cs` L90-L104](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Extensions/BinaryReaderExtensions.cs#L90-L104) |

GDLE's way doesn't fit the captures: only 4 of the 64 tables are in the order of 3 buckets.

## What I'm not sure about

The other `PHashTable`, `Officers` in `AllegianceHierarchy`, is always empty in the captures, so they only confirm this for houses. The client has the same type of table for both ([`acclient.h` L36289](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L36289), [`acclient.h` L37159](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L37159)).

The text with the list is long. I can move it somewhere else if you prefer.

## Effect

The same bytes are read, and `Count` doesn't change. Generated code that has `Buckets` gets `BucketSizeIndex` instead, with a different value. Chorizite's generated code doesn't change.

<details>
<summary>How to check this yourself</summary>

**The client's list.** Run this Python script with the last `acclient.exe` (SHA-256 `bca95bbebed4b9ed1ff09d0da83144e2fc4208f63ad7ada5cb47c3ca207ccba9`):

```python
# Prints the retail client's list of bucket counts, and how many there are.
# Usage: buckets.py acclient.exe
import struct, sys
exe = open(sys.argv[1], 'rb').read()
u32 = lambda o: struct.unpack_from('<I', exe, o)[0]
pe = u32(0x3c); base = u32(pe + 52); first = pe + 24 + (u32(pe + 20) & 0xffff)
sections = [struct.unpack_from('<4I', exe, first + 40 * i + 8) for i in range(u32(pe + 4) >> 16)]
def offset(address):
    return next(o + address - base - v for _, v, size, o in sections if v <= address - base < v + size)
print(struct.unpack_from('<23I', exe, offset(0x795670)), u32(offset(0x7956CC)))
```

It prints:

```
(11, 23, 47, 89, 191, 383, 761, 1531, 3067, 6143, 12281, 24571, 49139, 98299, 196597, 393209, 786431, 1572853, 3145721, 6291449, 12582893, 25165813, 50331599) 23
```

**The captures.** Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE TEMP TABLE m AS
SELECT row_number() OVER () AS id, filename, size, data,
       TRY_CAST('0x' || hex(data[25:25]) AS UINTEGER) AS top,
       TRY_CAST('0x' || hex(data[24:24]) || hex(data[23:23]) || hex(data[22:22]) AS UINTEGER) AS entries
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0x0248'::UINTEGER;
SELECT top, count(*) AS messages, count(DISTINCT filename) AS captures, max(entries) AS most_entries,
       count(*) FILTER (size = 25 + 8 * entries) AS exact_size, count(*) FILTER (entries > 1) AS with_two_or_more
FROM m GROUP BY 1;
CREATE TEMP TABLE keys AS
SELECT id, i, CAST('0x' || hex(data[29+8*i:29+8*i]) || hex(data[28+8*i:28+8*i]) || hex(data[27+8*i:27+8*i]) || hex(data[26+8*i:26+8*i]) AS UINTEGER) AS key
FROM (SELECT id, data, unnest(range(entries::BIGINT)) AS i FROM m WHERE entries > 1);
SELECT buckets, count(*) AS tables, count(*) FILTER (sorted) AS sorted
FROM (SELECT buckets, id, list(key % buckets ORDER BY i) = list(key % buckets ORDER BY key % buckets) AS sorted
      FROM keys, unnest([3, 8, 11, 23, 47, 89, 191, 383, 761, 768]) AS b(buckets) GROUP BY ALL)
GROUP BY 1 ORDER BY 1;
```

The first result, over 4,257 captures, is about all of the tables in `House_UpdateRestrictions`:

| Top byte | Messages | Captures | Most entries | Exact size | With two or more entries |
|---|---|---|---|---|---|
| 3 | 122 | 55 | 41 | 122 | 64 |

The second is how many of those 64 are in order for each number of buckets. 8 is what the schema says now, and 3 is GDLE's way.

| Buckets | Tables | In order |
|---|---|---|
| 3 | 64 | 4 |
| 8 | 64 | 6 |
| 11 | 64 | 6 |
| 23 | 64 | 3 |
| 47 | 64 | 3 |
| **89** | 64 | **64** |
| 191 | 64 | 3 |
| 383 | 64 | 5 |
| 761 | 64 | 5 |
| 768 | 64 | 4 |

</details>
