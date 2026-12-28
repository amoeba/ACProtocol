**Title:** EnchantmentMask: remove this unused enum, whose four values are all the same

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

All four values of `EnchantmentMask` are `0x03912021`, which can't work as a mask, and nothing in `protocol.xml` uses the enum:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5241-L5246

This removes it. The schema already has the right values in another enum, `EnchantmentRegistryFlags`.

## Why this is right

The mask says which lists an `EnchantmentRegistry` has. The names of its bits in the retail client's debug symbols are `Packed_MultList` (1), `Packed_AddList` (2), `Packed_Vitae` (4) and `Packed_Cooldown` (8) ([`acclient.h` L7586-L7594](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L7586-L7594)). `EnchantmentRegistryFlags` has those four values, and it's the enum that `EnchantmentRegistry` uses:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L4430-L4435

| Source | Says | Link |
|---|---|---|
| Retail client | `EnchantmentRegistryPackHeader` is 1, 2, 4 and 8 | [`acclient.h` L7586-L7594](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L7586-L7594) |
| Retail captures | Not needed, as no message uses the enum | |
| ACE | `EnchantmentMask` is 1, 2, 4 and 8 | [`EnchantmentCategory.cs` L6-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EnchantmentCategory.cs#L6-L12) |
| GDLE | Has no such enum. Tests for 1 and 2 directly | [`Qualities.cpp` L2125-L2145](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L2125-2145) |
| Chorizite | Has the same bug: the same four values, and nothing uses them | [`protocol.xml` L5287-L5292](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5287-L5292) |

## What I'm not sure about

Whether you'd rather keep the enum. If so, the alternative is to correct its values to 1, 2, 4 and 8, but then it's a copy of `EnchantmentRegistryFlags`.

## Effect

Nothing is read differently. Generated code loses `EnchantmentMask`.

<details>
<summary>How to check this yourself</summary>

`grep -n EnchantmentMask protocol.xml` only finds the line that defines it.

</details>
