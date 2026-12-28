**Title:** Command: update from the 2013 client's list to the last client's

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Command` has the motions of the 2013 retail client. The last client has four more. Three of those were inserted in the middle, at `0x10F`, so every value from there on is 3 too low in the schema:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2175-L2186

This inserts `SkillHealOther`, `CombatEat` and `CombatDrink`, which moves the 137 values after them up by 3. It also adds `AI_TelegraphCast` at the end, and corrects `Magi` to `Magic`.

## Why this is right

Both clients have a table of every motion's name, in order, so the whole list can be checked:

| Client | Motions | Compared with the schema now |
|---|---|---|
| 2013 | 408 | The same, even `Magi`. Only `2HandedSwordCombat` and `2HandedStaffCombat` are spelled differently |
| 2015, the last one | 412 | 144 are different |

With this change, the schema matches the 2015 client. The only names that differ are those two, which can't start with a digit in code, and one that I explain below. The script at the end shows this.

The retail captures are from 2017, and they use the new numbers. For example, when a player uses an emote, the client sends the game's text and the pose at the same time:

| Text | Pose sent | New name | Old name |
|---|---|---|---|
| makes a snow angel. | `0x118` | `SnowAngelState` | `AFKState` |
| sits down. | `0x13D` | `SitState` | `PointLeftState` |
| plays dead. | `0x145` | `PossumState` | `HaveASeatState` |

| Source | Says | Link |
|---|---|---|
| Retail client | The 2013 build has 408 motions, and the 2015 build has 412 | [2013 names](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L43453-L43455), [2015 IDs](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L39574), script below |
| Retail captures | Emote texts match the new names. Servers also sent `0x198` to `0x19B`, which the old list doesn't have | Queries below |
| ACE | Has the new values. **It still has the 2013 numbers for the five from `PreviousMonster` to `ClosestPlayer`,** and calls `0x19B` `WoahDuplicate2` | [`MotionCommand.cs` L277-L288](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L277-L288), [`MotionCommand.cs` L418-L419](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L418-L419) |
| GDLE | Has the new values from `0x118` on. **It still has the 2013 numbers from `0x10F` to `0x114`** | [`GameEnums.h` L2295-L2308](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2295-2308), [`GameEnums.h` L2438](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2438) |
| Chorizite | Has the same bug: the 2013 list | [`protocol.xml` L2229-L2359](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2229-L2359) |

Where ACE and GDLE disagree with the client, it's only about the keys that select monsters and players. The client's own table settles those.

## What I'm not sure about

The last client calls `0x161` `StretchUI`. ACE and GDLE still call it `SideBySideVitals`, like the schema, so I left that name alone.

## Effect

The same bytes are read, but motions from `0x10F` up now get the right names. In generated code, 137 names have new values and `Magi` is renamed. Code that uses the names is fixed by this. Code that has the old numbers needs to change.

The diff looks big, but it's the same names in the same order, with 3 added to each number.

<details>
<summary>How to check this yourself</summary>

**The client's table.** Run this Python script with the last `acclient.exe` (SHA-256 `bca95bbebed4b9ed1ff09d0da83144e2fc4208f63ad7ada5cb47c3ca207ccba9`) and `protocol.xml`:

```python
# Compares Command in protocol.xml with the last retail client's own table.
# Usage: commands.py acclient.exe protocol.xml
import re, struct, sys
exe, xml = open(sys.argv[1], 'rb').read(), open(sys.argv[2]).read()
u32 = lambda o: struct.unpack_from('<I', exe, o)[0]
pe = u32(0x3c); base = u32(pe + 52); first = pe + 24 + (u32(pe + 20) & 0xffff)
sections = [struct.unpack_from('<4I', exe, first + 40 * i + 8) for i in range(u32(pe + 4) >> 16)]
def offset(address):
    return next(o + address - base - v for _, v, size, o in sections if v <= address - base < v + size)
def text(address):
    o = offset(address); return exe[o:exe.index(b'\0', o)].decode()
names, ids = offset(0x804F48), offset(0x8055B8)  # 412 names, and their IDs
client = {u32(ids + 4 * i) & 0xffff: text(u32(names + 4 * i)) for i in range(412)}
enum = re.search(r'<enum name="Command".*?</enum>', xml, re.S)[0]
schema = {int(v, 16): n for v, n in re.findall(r'value="(0x\w+)" name="(\w+)"', enum)}
different = [i for i in client if client[i] != schema.get(i)]
for i in different:
    print(f'0x{i:X} client: {client[i]}, schema: {schema.get(i)}')
print(len(client), 'in the client,', len(schema), 'in the schema,', len(different), 'different')
```

Before, it ends with `412 in the client, 408 in the schema, 144 different`. After, it prints:

```
0x44 client: 2HandedSwordCombat, schema: TwoHandedSwordCombat
0x45 client: 2HandedStaffCombat, schema: TwoHandedStaffCombat
0x161 client: StretchUI, schema: SideBySideVitals
412 in the client, 412 in the schema, 3 different
```

**The captures.** Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE TEMP TABLE actions AS
  SELECT filename, ts, hex(data) AS h FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER
    AND hex(data[9:12]) IN ('1CF60000', 'E1010000');
CREATE TEMP TABLE texts AS
  SELECT filename, ts, decode(from_hex(substr(h, 29, le16(h, 12) * 2))) AS text FROM actions
  WHERE le32(h, 8) = 481;
CREATE TEMP TABLE poses AS
  SELECT filename, ts, le32(h, (16 + 4 * bit_count(le32(h, 12) & 3))::INT) AS pose FROM actions
  WHERE le32(h, 8) = 63004 AND (le32(h, 12) & 4) > 0;
SELECT text, printf('0x%x', pose) AS pose, count(*) AS messages, count(DISTINCT t.filename) AS captures
FROM texts t JOIN poses p ON t.filename = p.filename AND abs(epoch_ms(p.ts) - epoch_ms(t.ts)) <= 300
WHERE pose >> 24 = 67 AND (pose & 65535) >= 277
GROUP BY ALL HAVING captures >= 2 ORDER BY messages DESC;
```

The result, over 4,257 captures:

| Text | Pose | Messages | Captures |
|---|---|---|---|
| dances, "Look at me! I'm dancin crazy!" | `0x43000144` | 71 | 38 |
| decides to rest for a while. | `0x4300011B` | 53 | 26 |
| sits down. | `0x4300013D` | 49 | 34 |
| plays dead. | `0x43000145` | 22 | 14 |
| gets really comfortable. | `0x4300013F` | 7 | 6 |
| makes a snow angel. | `0x43000118` | 6 | 5 |
| ponders life for a while. | `0x4300011C` | 5 | 4 |

```sql
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE TEMP TABLE motions AS
  SELECT hex(data) AS h, le32(hex(data[21:24]), 0) AS flags FROM read_ac_messages('**/*.pcap')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER
    AND data[17:17] = '\x00'::BLOB AND le32(hex(data[21:24]), 0) & 16383 > 0;
WITH fields AS (
  SELECT 'forward command' AS field, le16(h, (24 + 2 * (flags & 1))::INT) AS command
  FROM motions WHERE (flags & 2) > 0
  UNION ALL
  SELECT 'command in the list',
    le16(h, (24 + 2 * bit_count(flags & 43) + 4 * bit_count(flags & 84) + 8 * i)::INT)
  FROM (SELECT *, unnest(range((flags >> 7) & 127)) AS i FROM motions)
)
SELECT printf('0x%x', command) c, field, count(*) n FROM fields WHERE command >= 408 GROUP BY ALL ORDER BY 1;
```

The result, over the same captures:

| Command | Sent | Messages |
|---|---|---|
| `0x198` | command in the list | 103 |
| `0x199` | command in the list | 274 |
| `0x19A` | command in the list | 266 |
| `0x19B` | command in the list | 86 |

</details>
