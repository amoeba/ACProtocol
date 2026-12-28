**Title:** GameMessageGroup: change Observer from 0x0008 to 0x000B

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`Observer` and `SecureLogin` are both `0x0008` in `GameMessageGroup`, so a reader can't tell them apart:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L58-L61

This changes `Observer` to `0x000B`.

## Why this is right

The retail client makes room for exactly 12 groups, numbered 0 to 11. The schema names 1 to 10, and `Observer` is listed right after 10 (`SmartBox`). That leaves `0x000B` as the only number after `SmartBox`, and it's the value ACE has for `Observer` ([`GameMessageGroup.cs` L13-L17](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L13-L17)):

```csharp
SecureLoginQueue    = 0x08,
UIQueue             = 0x09,
SmartboxQueue       = 0x0A,
ObserverQueue       = 0x0B,
QueueMax            = 0x0C
```

| Source | Says | Link |
|---|---|---|
| Retail client | `Client::InitNet` creates an array of 12 queues, indexed by group. It doesn't name them | [2015 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L77099-L77114), [2013 build](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L77843-L77858) |
| Retail captures | Neither 8 nor 11 is ever used, in 236,558,276 fragments | Query below |
| ACE | `SecureLoginQueue` is `0x08`, `ObserverQueue` is `0x0B` and `QueueMax` is `0x0C` | [`GameMessageGroup.cs` L13-L17](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L13-L17) |
| GDLE | Only names 5, 9 and 10 | [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | Has the same duplicate, as it's generated from a copy of this file | [`protocol.xml` L63-L66](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L63-L66) |

## What I'm not sure about

Only ACE connects the name `Observer` to `0x000B`. The client shows that group 11 exists, but not what it's called, and no capture uses it.

## Effect

No message in `protocol.xml` uses `Observer`, so nothing is read differently. In generated code, the value of `Observer` changes and its name stays the same.

**Does Chorizite's `protocol.xml` have this bug?** Yes, `Observer` is `0x0008` there too: [`protocol.xml` L63-L66](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L63-L66).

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

The result, over 4,257 captures. I added the names but the Group is what was in the PCAP.

| Group | Name | Fragments | Captures |
|---|---|---|---|
| 2 | `Control` | 1,003,182 | 2,981 |
| 3 | `Weenie` | 24,373,527 | 3,646 |
| 4 | `Logon` | 730,064 | 3,233 |
| 5 | `Database` | 250,714 | 2,506 |
| 9 | `UIQueue` | 40,427,542 | 4,098 |
| 10 | `SmartBox` | 169,773,247 | 3,666 |

</details>
