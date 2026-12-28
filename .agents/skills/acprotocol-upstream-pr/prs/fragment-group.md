**Title:** BlobFragments: use GameMessageGroup for Group, and remove FragmentGroup

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The `Group` field in a fragment's header uses `FragmentGroup`, which only has 5, 9 and 10. Most of what clients send is in group 3, which it doesn't have:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L29-L33

`GameMessageGroup` lists the groups in full. This uses it for the field and removes `FragmentGroup`. It also changes the parent of `GameMessageGroup` from `uint` to `ushort`, as the field is 2 bytes.

## Why this is right

In the retail captures, `Group` is 2, 3 or 4 in 26,106,773 fragments. `FragmentGroup` has none of those, and `GameMessageGroup` has every value that appears:

| Group | In `FragmentGroup` | In `GameMessageGroup` | Fragments |
|---|---|---|---|
| 2 | | `Control` | 1,003,182 |
| 3 | | `Weenie` | 24,373,527 |
| 4 | | `Logon` | 730,064 |
| 5 | `Event` | `Database` | 250,714 |
| 9 | `Private` | `UIQueue` | 40,427,542 |
| 10 | `Object` | `SmartBox` | 169,773,247 |

| Source | Says | Link |
|---|---|---|
| Retail client | The field is 2 bytes, and is called `queueID` | [`acclient.h` L33210-L33217](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L33210-L33217) |
| Retail captures | Uses 2, 3, 4, 5, 9 and 10 | Query below |
| ACE | Has one enum for all of the groups, and reads the field as a `ushort` | [`GameMessageGroup.cs` L3-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L3-L18), [`PacketFragmentHeader.cs` L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketFragmentHeader.cs#L27) |
| GDLE | The field is a `WORD`. Only names the groups that it sends: 5, 9 and 10 | [`NetworkDefs.h` L38](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L38), [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | Has the same bug: both enums, and the field uses `FragmentGroup` | [`protocol.xml` L29-L33](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L29-L33), [`protocol.xml` L5885](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5885) |

## What I'm not sure about

The two enums disagree about the names of 5, 9 and 10. I kept those from `GameMessageGroup`, which are the names that ACE has too. The captures only have the numbers.

## Effect

The same 2 bytes are read. In generated code, `FragmentGroup` is gone, `Group` is a `GameMessageGroup`, and `Event`, `Private` and `Object` become `Database`, `UIQueue` and `SmartBox`.

I regenerated Chorizite's bindings with this change, and they compile. It has its own handwritten `FragmentGroup` as well, so that one stays.

<details>
<summary>How to check this yourself</summary>

Run the following SQL query using `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net) and my DuckDB extension that reads AC Pcaps, [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap):

```sql
SELECT fragment_group, count(*) AS fragments, count(DISTINCT filename) AS captures
FROM read_ac_fragments('**/*.pcap')
WHERE problem IS NULL
GROUP BY ALL
ORDER BY ALL;
```

The result, over 4,257 captures. The names aren't from the captures.

| Group | Name | Fragments | Captures |
|---|---|---|---|
| 2 | `Control` | 1,003,182 | 2,981 |
| 3 | `Weenie` | 24,373,527 | 3,646 |
| 4 | `Logon` | 730,064 | 3,233 |
| 5 | `Database` | 250,714 | 2,506 |
| 9 | `UIQueue` | 40,427,542 | 4,098 |
| 10 | `SmartBox` | 169,773,247 | 3,666 |

</details>
