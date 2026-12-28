**Title:** SkillId: add Shield (0x30)

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`SkillId` goes from `0x2F` to `0x31`, and leaves out the Shield skill:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1122-L1123

This adds `Shield`, as `0x30`.

## Why this is right

The client's own data has it. The skill table in `client_portal.dat` (file `0x0E000004`) has these skills around the gap:

| ID | Name in `client_portal.dat` |
|---|---|
| `0x2F` | Missile Weapons |
| `0x30` | Shield |
| `0x31` | Dual Wield |

Retail servers also sent skill `0x30` in 376 messages.

| Source | Says | Link |
|---|---|---|
| Retail client | Skill `0x30` is "Shield" in its data file | `client_portal.dat`, file `0x0E000004` |
| Retail captures | 376 messages have skill `0x30`, with the same sizes as for other skills | Query below |
| ACE | `Shield` is between `MissileWeapons` and `DualWield` | [`Skill.cs` L60-L62](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/Skill.cs#L60-L62) |
| GDLE | `SHIELD_SKILL` is the 48th after `UNDEF_SKILL` (0) | [`GameStatEnums.h` L929-L979](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameStatEnums.h#L929-979) |
| Chorizite | Has the same bug: goes from `0x2F` to `0x31` | [`protocol.xml` L1169-L1170](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1169-L1170) |

## What I'm not sure about

Nothing.

## Effect

The same bytes are read. Readers that reject unknown enum values can now read messages with this skill, such as `Qualities_PrivateUpdateSkill`.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
-- Opcode, sequence (1 byte), then the skill
SELECT printf('0x%04X', opcode) AS opcode, hex(data)[11:18] = '30000000' AS is_48, size,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('**/*.pcap')
WHERE problem IS NULL AND NOT repeated AND opcode IN ('0x02DD'::UINTEGER, '0x02E1'::UINTEGER)
GROUP BY ALL ORDER BY ALL;
```

The result, over 4,257 captures:

| Opcode | Skill is `0x30` | Size | Messages | Captures |
|---|---|---|---|---|
| `0x02DD` `Qualities_PrivateUpdateSkill` | No | 37 | 222,417 | 2,313 |
| `0x02DD` `Qualities_PrivateUpdateSkill` | Yes | 37 | 294 | 29 |
| `0x02E1` `Qualities_PrivateUpdateSkillAC` | No | 13 | 949 | 45 |
| `0x02E1` `Qualities_PrivateUpdateSkillAC` | Yes | 13 | 82 | 44 |

</details>
