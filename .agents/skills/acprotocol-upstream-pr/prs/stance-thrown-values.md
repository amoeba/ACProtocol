**Title:** StanceMode: change AtlatlCombat to 0x13B and ThrownShieldCombat to 0x13C

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`AtlatlCombat` and `ThrownShieldCombat` have the values from the 2013 retail client. In the last one, both are 3 higher:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2330-L2331

This changes them to `0x13B` and `0x13C`.

## Why this is right

A stance is the low 2 bytes of a motion's ID. The last client added three motions before these, which moved both up by 3. In its `acclient.exe`, `AtlatlCombat` is `0x8000013B` and `ThrownShieldCombat` is `0x8000013C`.

The retail captures only have the new values. Servers sent `0x13B` 4,119 times and `0x13C` 1,486 times, and never sent `0x138` or `0x139`.

| Source | Says | Link |
|---|---|---|
| Retail client | `0x8000013B` and `0x8000013C` in the 2015 build | Script below |
| Retail captures | Only the new values were sent | Query below |
| ACE | Has the new values, and says that the old ones are from "PY16" | [`MotionStance.cs` L26-L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L26-L27) |
| GDLE | Has the new values. The old ones are in a comment | [`GameEnums.h` L2343-L2344](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2343-2344), [`GameEnums.h` L2476-L2477](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2476-2477) |
| Chorizite | Has the same bug: the old values | [`protocol.xml` L2376-L2377](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2376-L2377) |

## What I'm not sure about

Nothing.

## Effect

The same bytes are read, but these two stances now get their names. In generated code, both names have new values.

`Command` has the same problem from `0x10F` on. That's in #39.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE TEMP TABLE stances AS
  SELECT le16(h, 18) AS stance,                            -- MovementData's Stance
    CASE WHEN substr(h, 33, 2) = '00' AND le16(h, 20) & 1 = 1
      THEN le16(h, 24) END AS current_style,               -- InterpretedMotionState's CurrentStyle
    count(*) AS n
  FROM (SELECT hex(data) AS h FROM read_ac_messages('**/*.pcap')
        WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER)
  GROUP BY ALL;
SELECT 'Stance' AS field, printf('0x%X', stance) AS value, sum(n) AS messages FROM stances GROUP BY ALL
UNION ALL
SELECT 'CurrentStyle', printf('0x%X', current_style), sum(n) FROM stances WHERE current_style IS NOT NULL GROUP BY ALL
ORDER BY ALL;
```

The result, over 4,257 captures. This leaves out the rows for `CurrentStyle`, which has the same values.

| `Stance` | Name | Messages |
|---|---|---|
| `0x0` | `Invalid`, in #13 | 31 |
| `0x13B` | `AtlatlCombat` | 4,119 |
| `0x13C` | `ThrownShieldCombat` | 1,486 |
| `0x3C` | `HandCombat` | 13,201,004 |
| `0x3D` | `NonCombat` | 14,104,014 |
| `0x3E` | `SwordCombat` | 6,104,720 |
| `0x3F` | `BowCombat` | 1,516,610 |
| `0x40` | `SwordShieldCombat` | 1,837,786 |
| `0x41` | `CrossbowCombat` | 355,371 |
| `0x44` | `TwoHandedSwordCombat` | 677,941 |
| `0x46` | `DualWieldCombat` | 153,902 |
| `0x47` | `ThrownWeaponCombat` | 744,126 |
| `0x49` | `Magic` | 14,002,834 |
| `0x61` |  | 9 |
| `0x746F` |  | 8 |
| `0x75` |  | 104 |

The three without a name aren't in the client's list as stances either. They're in 121 messages, and I don't know what they are.

For the client's names, run this Python script with the last `acclient.exe` (SHA-256 `bca95bbebed4b9ed1ff09d0da83144e2fc4208f63ad7ada5cb47c3ca207ccba9`):

```python
# Prints the client's own name and full ID for motions 0x47 to 0x49, 0x13B and 0x13C.
# Usage: stances.py acclient.exe
import struct, sys
exe = open(sys.argv[1], 'rb').read()
u32 = lambda o: struct.unpack_from('<I', exe, o)[0]
pe = u32(0x3c); base = u32(pe + 52); first = pe + 24 + (u32(pe + 20) & 0xffff)
sections = [struct.unpack_from('<4I', exe, first + 40 * i + 8) for i in range(u32(pe + 4) >> 16)]
def offset(address):
    return next(o + address - base - v for _, v, size, o in sections if v <= address - base < v + size)
names, ids = offset(0x804F48), offset(0x8055B8)  # 412 names, and their IDs
for i in (0x47, 0x48, 0x49, 0x13B, 0x13C):
    o = offset(u32(names + 4 * i))
    print(f'0x{u32(ids + 4 * i):08X}', exe[o:exe.index(b'\0', o)].decode())
```

It prints:

```
0x80000047 ThrownWeaponCombat
0x80000048 Graze
0x80000049 Magic
0x8000013B AtlatlCombat
0x8000013C ThrownShieldCombat
```

</details>
