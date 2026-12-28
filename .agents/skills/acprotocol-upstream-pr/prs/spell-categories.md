**Title:** SpellCategory: add the four missing categories, 700 to 703

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`SpellCategory` goes from 699 to 704:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5135-L5136

The retail client's spell table has four categories in between. This adds them.

## Why this is right

The table is in `client_portal.dat`. It has 6,266 spells in 556 categories, and the schema has all but these four. Each belongs to one spell:

| Category | Spell | Name here |
|---|---|---|
| 700 | 6170, Honeyed Life Mead | `HoneyedLifeMead` |
| 701 | 6171, Honeyed Mana Mead | `HoneyedManaMead` |
| 702 | 6172, Honeyed Vigor Mead | `HoneyedVigorMead` |
| 703 | 6174, Twisting Wounds | `TwistingWounds` |

Retail servers sent the first three, for the same spells.

| Source | Says | Link |
|---|---|---|
| Retail client | Has the four categories in its spell table | Script below |
| Retail captures | 39 messages have 700, 701 or 702 | Query below |
| ACE | Doesn't have the categories: goes from 699 to 704. Has the four spells, with the names used here | [`SpellCategory.cs` L703-L704](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/SpellCategory.cs#L703-L704), [`SpellId.cs` L6179-L6183](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/SpellId.cs#L6179-L6183) |
| GDLE | Doesn't have them: its list ends at 699 | [`GameEnums.h` L5143-L5147](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L5143-5147) |
| Chorizite | Has the same bug: goes from 699 to 704 | [`protocol.xml` L5181-L5182](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5181-L5182) |

## What I'm not sure about

**The names are made up, and the text of each value says so.** I found no source that names these categories. Each has only one spell, so I used that spell's name, spelled as in ACE's `SpellId`.

The real names were probably different. The schema already names 94 other categories that have only one spell, and only one of those has its spell's name. Most describe the effect instead, such as `BowRangeRaising` for "Strong Pull". I didn't want to guess at names like that, but I'm happy to change these.

ACE's history suggests that the gap is an oversight. Its list was added in two parts: 0 to 699 in [July 2018](https://github.com/ACEmulator/ACE/commit/e2f21ae48f89b44807bb1e44590fb8990817623b), and 704 to 733 in [March 2019](https://github.com/ACEmulator/ACE/commit/f46401248b11b160ba8a00a8d38504dc62a136d4), which was about items that level up.

## Effect

The same bytes are read, and nothing else changes. Until #19 is merged, these values are read as `HasEquipmentSet` instead of as the category.

<details>
<summary>How to check this yourself</summary>

**The spell table.** Run this Python script with the retail client's `client_portal.dat` (SHA-256 `dc6e500ba22e6b186db7171e3f3345238b6444c85d798adc85e550973b8d12e4`) and `protocol.xml`:

```python
# Lists the spells whose category is missing from SpellCategory in protocol.xml.
# Usage: spells.py client_portal.dat protocol.xml
import re, struct, sys
dat, xml = open(sys.argv[1], 'rb'), open(sys.argv[2]).read()
dat.seek(0x140); header = dat.read(0x24)
block, root = struct.unpack_from('<I', header, 4)[0], struct.unpack_from('<I', header, 0x20)[0]
def read(at, size):
    out = b''
    while at and len(out) < size:
        dat.seek(at); data = dat.read(block)
        at = struct.unpack_from('<I', data)[0] & 0x7fffffff; out += data[4:]
    return out[:size]
def find(at, file):  # a tree of files: 62 branches, a count, then 24 bytes for each file
    node = read(at, 62 * 4 + 4 + 61 * 24)
    branch, count = struct.unpack_from('<62I', node), struct.unpack_from('<I', node, 248)[0]
    for i in range(count):
        _, id, start, size = struct.unpack_from('<4I', node, 252 + 24 * i)
        if id == file: return read(start, size)
        if file < id: return find(branch[i], file)
    return find(branch[count], file)
table = find(root, 0x0E00000E)  # the spell table
at = 8
def string():  # every byte has its two halves swapped
    global at
    size = struct.unpack_from('<H', table, at)[0]
    text = bytes((b >> 4 | b << 4) & 255 for b in table[at + 2:at + 2 + size])
    at = (at + 2 + size + 3) // 4 * 4
    return text.decode('cp1252')
known = {int(v, 0) for v in re.findall(r'value="(\w+)"', re.search(r'<enum name="SpellCategory".*?</enum>', xml, re.S)[0])}
spells = []
for _ in range(struct.unpack_from('<H', table, 4)[0]):
    id = struct.unpack_from('<I', table, at)[0]; at += 4
    name = string(); string()
    category, kind = struct.unpack_from('<I', table, at + 8)[0], struct.unpack_from('<I', table, at + 44)[0]
    assert struct.unpack_from('<I', table, at + 48)[0] == id  # the ID is there twice
    at += 52 + {1: 16, 12: 16, 7: 8}.get(kind, 0) + 32 + 36  # some types have a duration
    spells.append((category, id, name))
print(len(spells), 'spells,', len({c for c, _, _ in spells}), 'categories')
for spell in sorted(s for s in spells if s[0] not in known): print(*spell)
```

Before this change, it prints the four. After, it prints only the first line:

```
6266 spells, 556 categories
700 6170 Honeyed Life Mead
701 6171 Honeyed Mana Mead
702 6172 Honeyed Vigor Mead
703 6174 Twisting Wounds
```

**The captures.** Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT hex(data[21:22]) AS category, hex(data[17:18]) AS spell, count(*) AS updates, count(DISTINCT filename) AS captures
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
  AND hex(data[13:16]) = 'C2020000'
  AND hex(data[21:22]) IN ('0080', 'BC02', 'BD02', 'BE02', 'BF02')
GROUP BY ROLLUP (category, spell) ORDER BY category, spell;
```

The result, over 4,257 captures, is every category that the schema doesn't have. The bytes are in the order of the message, so `BC02` is 700 and `1A18` is spell 6170. This leaves out `0x8000`, which is in another PR.

| Category | Spell | Messages | Captures |
|---|---|---|---|
| `BC02` | `1A18` | 33 | 18 |
| `BD02` | `1B18` | 3 | 3 |
| `BE02` | `1C18` | 3 | 3 |

</details>
