**Title:** InterpertedMotionState: fix the spelling, to InterpretedMotionState

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`InterpertedMotionState` is a misspelling of `InterpretedMotionState`. It's in the name of a type, in the field that uses it, and in `MovementType`:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6493

This corrects all three.

## Why this is right

It's a plain typo, and the retail client's debug symbols have the correct spelling ([`acclient.h` L31389](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L31389)).

| Source | Says | Link |
|---|---|---|
| Retail client | `InterpretedMotionState` | [`acclient.h` L31389](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.h#L31389) |
| Retail captures | Can't help, as names aren't sent | |
| ACE | `InterpretedMotionState` | [`InterpretedMotionState.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L12) |
| GDLE | `InterpretedMotionState` | [`Movement.h` L139](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L139) |
| Chorizite | Has the same bug: the same spelling, in the same three places | [`protocol.xml` L1940](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1940), [`protocol.xml` L6507](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6507), [`protocol.xml` L6535](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6535) |

## What I'm not sure about

Nothing about the spelling. It does rename things in generated code, so you may want to choose when to take it.

## Effect

Nothing is read differently. In generated code, the type `InterpertedMotionState` and the value `MovementType.InterpertedMotionState` get the corrected name, so code that uses the old one has to change.
