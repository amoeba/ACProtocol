**Title:** EmoteType: remove Invalid_VendorEmoteType, which has the same value as Invalid_EmoteType

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`EmoteType` has two names for 0:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1144-L1147

This removes `Invalid_VendorEmoteType`.

## Why this is right

Vendor emotes aren't a kind of `EmoteType`. They have a list of their own, and this schema already reads it as a separate field, `VendorType` in `EmoteSet`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5680-L5682

So a name for an invalid vendor emote doesn't belong in `EmoteType`, which already has a name for 0. Two names for one value also stop generated code from compiling in languages such as Rust, which don't allow it.

| Source | Says | Link |
|---|---|---|
| Retail client | Has no names for these values in its debug symbols | |
| Retail captures | Can't help, as names aren't sent | |
| ACE | **Has both names as 0**, but nothing uses `InvalidVendor`. Vendor emotes are a separate enum, `VendorType` | [`EmoteType.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EmoteType.cs#L8-L9), [`VendorType.cs` L4-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/VendorType.cs#L4-L12) |
| GDLE | Only has `Invalid_EmoteType`. Vendor emotes are a separate enum, `VendorTypeEmote` | [`GameEnums.h` L2575-L2578](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2575-2578), [`GameEnums.h` L2012-L2020](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2012-2020) |
| Chorizite | Doesn't have it: 0 is only `Invalid` | [`protocol.xml` L1191-L1193](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1191-L1193) |

## What I'm not sure about

Nothing shows why the second name was added.

## Effect

Nothing is read differently. Generated code loses `EmoteType.Invalid_VendorEmoteType`, and `Invalid_EmoteType` has the same value.
