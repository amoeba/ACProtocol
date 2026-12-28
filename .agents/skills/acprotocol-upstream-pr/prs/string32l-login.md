**Title:** LoginRequestHeader: read Password and GlsTicket as a new String32L type

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`LoginRequestHeader` reads the password as a `WString` and the ticket as a `string`. Neither is right:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5413-L5420

Both have the same third format: a 4-byte length of what follows, then a packed length, then 1-byte characters. This adds a type for it, `String32L`, which is ACE's name, and uses it for both fields. It also describes `WString`, so that it's clear how the two differ.

## Why this is right

The retail client builds both fields with the same code. `gmClient::InitAuth` writes the password or the ticket as a normal 1-byte string, with its packed length, and then gives the bytes to the login packet, which puts their size first.

The retail captures have 3,028 ticket logins. The ticket ends exactly where the login's `Length` says it does in all of them when it's read as `String32L`, and in none of them as `string`.

This is how each format has the text "testing":

```
String32L  08000000 07 74657374696e67
WString             07 740065007300740069006e006700
string            0700 74657374696e67 000000
```

| Source | Says | Link |
|---|---|---|
| Retail client | `gmClient::InitAuth` treats the password and the ticket the same, and `CGrowBuffer::StreamPack` writes the 4-byte size and then the bytes | [2015 `InitAuth`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L62045-L62082), [2015 `StreamPack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L367965-L367985), [2013 `InitAuth`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L62573-L62610), [2013 `StreamPack`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L367925-L367945) |
| Retail captures | All 3,028 tickets fit as `String32L`. There are no password logins | Script below |
| ACE | Reads both with `ReadString32L()` | [`PacketInboundLoginRequest.cs` L31-L34](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketInboundLoginRequest.cs#L31-L34), [`BinaryReaderExtensions.cs` L12-L39](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Common/Extensions/BinaryReaderExtensions.cs#L12-L39) |
| GDLE | Reads the password as a 4-byte length, a packed length and the characters. It doesn't support tickets | [`Network.cpp` L844-L850](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Network.cpp#L844-850) |
| Chorizite | Has the same bug in its `protocol.xml`, but its handwritten `LoginRequestHeader` reads both with `ReadString32L` | [`protocol.xml` L5455-L5462](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5455-L5462), [`LoginRequestHeader.cs` L45-L52](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Packets/LoginRequestHeader.cs#L45-L52) |

ACE's reader differs in one case. It only expects the 2-byte packed length from 255 characters up, not from 128, so it would read a string of 128 to 254 characters with an extra one at the start. The description of `String32L` here has the client's rule ([2015 `SB_As32Bit_Compressed::Serialize`](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L60787-L60818)).

## What I'm not sure about

No retail capture has a password login, so the password rests on the client's code, ACE and GDLE.

## Effect

Logins are now read correctly. In generated code, the two fields change type.

**Generators need to know the new type.** I tried this with Chorizite's generator. Its output doesn't compile until `String32L` is treated as a string, the way that `WString` already is. It already has functions to read one.

<details>
<summary>How to check this yourself</summary>

Extract `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net), and run this Python script in its folder. It only prints counts, as these packets have account names:

```python
import collections, glob, struct

total, files = collections.Counter(), glob.glob('**/*.pcap', recursive=True)
for path in files:
    d = open(path, 'rb').read()
    i = -1
    while (i := d.find(b'\x04\x001802\0\0', i + 1)) >= 0:  # the protocol version, "1802"
        # The packet header before it must have only the LoginRequest flag
        if i < 20 or i + 32 > len(d) or struct.unpack_from('<I', d, i - 16)[0] != 0x10000:
            continue
        size, auth = struct.unpack_from('<II', d, i + 8)
        end, o = i + 12 + size, i + 24
        for _ in range(2):  # Account and AccountToLoginAs, both `string`
            o += (2 + struct.unpack_from('<H', d, o)[0] + 3) // 4 * 4
        # String32L: 32-bit length, packed length, then 1-byte characters
        data_len, b = struct.unpack_from('<IB', d, o)
        n, prefix = ((b & 0x7F) << 8 | d[o + 5], 2) if b & 0x80 else (b, 1)
        total[hex(auth), 'logins'] += 1
        total[hex(auth), 'exact as String32L'] += o + 4 + data_len == end and data_len == prefix + n
        # string: 16-bit length, 1-byte characters, padded to 4 bytes
        n = struct.unpack_from('<H', d, o)[0]
        total[hex(auth), 'exact as string'] += o + (2 + n + 3) // 4 * 4 == end
print(len(files), 'captures', dict(total))
```

The result, over 4,257 captures:

| Login with | Logins | Exact as `String32L` | Exact as `string` |
|---|---|---|---|
| A ticket (`0x40000002`) | 3,028 | 3,028 | 0 |
| Only an account (`0x1`), so there's no field to read | 2 | | |

</details>
