**Title:** PortalBitmask: remove NotPassable, which has the same value as Undef

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`PortalBitmask` has two names for 0:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2879-L2882

This removes `NotPassable` and keeps `Undef`.

## Why this is right

ACE made the same choice. It keeps `Undef` and has `NotPassable` commented out ([`PortalBitmask.cs` L8-L10](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/PortalBitmask.cs#L8-L10)):

```csharp
Undef           = 0x00,
//NotPassable     = 0x00,
Unrestricted    = 0x01,
```

GDLE calls it `UNDEF` too. Two names for one value stop generated code from compiling in languages such as Rust, which don't allow it.

| Source | Says | Link |
|---|---|---|
| Retail client | Has no names for these values in its debug symbols | |
| Retail captures | Can't help, as names aren't sent | |
| ACE | `Undef` is 0. `NotPassable` is commented out | [`PortalBitmask.cs` L8-L10](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/PortalBitmask.cs#L8-L10) |
| GDLE | `UNDEF` is 0. It has no `NotPassable` | [`GameEnums.h` L5149-L5151](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L5149-5151) |
| Chorizite | Has the same bug: both names are 0 | [`protocol.xml` L2925-L2927](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2925-L2927) |

## What I'm not sure about

I don't know where `NotPassable` came from. It does describe what 0 means (a portal that nobody can pass), so if you'd rather keep that name and remove `Undef`, that fixes the problem too.

## Effect

Nothing is read differently. Generated code loses `PortalBitmask.NotPassable`, and `Undef` has the same value.
