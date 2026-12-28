**Title:** S2CPacket: add the five missing optional headers, and order all of them by flag

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

`S2CPacket` is missing five optional headers that retail servers sent, so their bytes are read as whatever comes next, such as fragments:

https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8483-L8492

This adds `ServerSwitch`, `RequestRetransmit`, `RejectRetransmit`, `TimeSync` and `Flow`. It also puts all optional headers in the order of their flags, which moves `LogonServerAddr` and `Referral` before `AckSequence`.

## Why this is right

In the retail captures, 29,282,575 packets from servers have at least one of the five. With this change, the headers and fragments use exactly all bytes of every one. Without it, they do for 1,843.

For example, this packet has the flags `RejectRetransmit` and `Flow`. After the 20-byte header come one rejected sequence (`0xB7A`), and then 598 bytes in the interval `0x363`:

```
840B0000 02200008 C6CF2E76 1100 6503 0E00 0200
01000000 7A0B0000
56020000 6303
```

| Source | Says | Link |
|---|---|---|
| Retail captures | All 29,282,575 packets fit the new layout | Script below |
| Retail client | Has a reader for each of the five. It sorts the readers by flag, lowest first, and runs them in that order | [readers](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L793520-L793675), [sorting](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466128-L466153), [running](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466174-L466203) |
| ACE | Reads all five in this order, with the time as a `double` | [`PacketHeaderOptional.cs` L46-L123](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderOptional.cs#L46-L123) |
| GDLE | Writes both lists as a count and that many sequences, and the time as a `double`. Reads `Flow` as 4 and 2 bytes. Doesn't have `ServerSwitch` | [lists](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L218-230), [L509-L517](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L509-517), [time](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L341-349), [`Flow`](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L700-713) |
| Chorizite | Has the same bug: the five are missing, and the order is the same as here | [`protocol.xml` L8534-L8559](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8534-L8559) |

## What I'm not sure about

- **The new place of `LogonServerAddr` and `Referral`:** only the client's code shows it. In the captures, 27,539 packets have `Referral`, but never with another optional header, and none have `LogonServerAddr`. So the order makes no difference to any of them.
- **The time in `C2SPacket`:** `TimeSync` is a `ulong` there, and I left it. ACE reads it as a `double` in both directions, so it may be wrong too.

## Effect

Packets with any of the five are now read correctly. In generated code, `S2CPacket` gets the fields `ServerSwitch`, `RetransmitSequences`, `RejectSequences`, `Time` and `Flow`. Chorizite's generated code doesn't change.

<details>
<summary>How to check this yourself</summary>

Run this Python script on `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net). It takes a while, as it reads every packet:

```python
# Usage: s2c_headers.py */*.pcap, from the folder that holds the server folders
import collections, struct, subprocess, sys

# Optional headers in the order of their flags, with their sizes. Those of -1 are a
# count and that many u32s.
SIZES = [(0x100, 8), (0x200, 16), (0x1000, -1), (0x2000, -1), (0x4000, 4), (0x40000, 32),
         (0x1000000, 8), (0x4000000, 8), (0x8000000, 6)]
ADDED = 0x100 | 0x1000 | 0x2000 | 0x1000000 | 0x8000000  # what S2CPacket didn't have

def fits(flags, body, without=0):
    """Whether the headers and then whole fragments use exactly all bytes."""
    at = 0
    try:
        for flag, size in SIZES:
            if flags & flag & ~without:
                at += size if size >= 0 else 4 + 4 * struct.unpack_from('<I', body, at)[0]
        while flags & 4 and at < len(body):
            count, size, index = struct.unpack_from('<HHH', body, at + 8)
            if size < 16 or index >= count:
                return False
            at += size
    except struct.error:
        return False
    return at == len(body)

def offset(flags, body, wanted):
    at = 0
    for flag, size in SIZES:
        if flag == wanted:
            return at
        if flags & flag:
            at += size if size >= 0 else 4 + 4 * struct.unpack_from('<I', body, at)[0]

def server_packets(path):
    if path.endswith('.zst'):
        data = subprocess.run(['zstd', '-dc', path], stdout=subprocess.PIPE).stdout
    else:
        data = open(path, 'rb').read()
    if data[:4] not in (b'\xd4\xc3\xb2\xa1', b'\x4d\x3c\xb2\xa1'):
        return
    unit = 1e6 if data[:4] == b'\xd4\xc3\xb2\xa1' else 1e9
    at = 24
    while at + 16 <= len(data):
        seconds, part, length, _ = struct.unpack_from('<4I', data, at)
        frame = data[at + 16:at + 16 + length]
        at += 16 + length
        if len(frame) < 62 or frame[12:14] != b'\x08\x00' or frame[23] != 17:
            continue
        udp = 14 + (frame[14] & 15) * 4
        source, target, size = struct.unpack_from('>3H', frame, udp)
        packet = frame[udp + 8:udp + size]
        if 9000 <= source <= 9020 and not 9000 <= target <= 9020 and len(packet) >= 20:
            if struct.unpack_from('<H', packet, 16)[0] == len(packet) - 20:
                yield seconds + part / unit, packet

total, new, old, times, switches, files, moved = (collections.Counter() for _ in range(7))
for path in sys.argv[1:]:
    for when, packet in server_packets(path):
        flags, body = struct.unpack_from('<I', packet, 4)[0], packet[20:]
        files[path] = 1
        if flags & 0xA00:  # LogonServerAddr, Referral
            moved[hex(flags & ~3)] += 1
        if not flags & ADDED:
            continue
        flags &= ~3  # sent again, and encrypted: these have no data
        total[flags] += 1
        new[flags] += fits(flags, body)
        old[flags] += fits(flags, body, ADDED)
        if flags & 0x1000000:
            # A double in seconds. Read as an integer, it couldn't be this close.
            time = struct.unpack_from('<d', body, offset(flags, body, 0x1000000))[0]
            times[0 < time < 1e9] += 1
        if flags & 0x100:
            switches[struct.unpack_from('<I', body, offset(flags, body, 0x100) + 4)[0]] += 1
print('files', len(files), 'packets', sum(total.values()), 'new', sum(new.values()), 'old', sum(old.values()))
for flag in (0x100, 0x1000, 0x2000, 0x1000000, 0x8000000):
    print(f'0x{flag:08X}', *(sum(n for flags, n in c.items() if flags & flag) for c in (total, new, old)))
print('times', dict(times), 'switches', dict(switches), 'moved', dict(moved))
for flags, n in sorted(total.items()):
    print(f'0x{flags:08X} {n} {new[flags]} {old[flags]}')
```

The result, over the 4,190 captures that have packets from a server. A packet with several of the headers is in several rows:

| Header | Packets | Fit with this change | Fit without it |
|---|---|---|---|
| `ServerSwitch` (`0x00000100`) | 22,225 | 22,225 | 8 |
| `RequestRetransmit` (`0x00001000`) | 203,131 | 203,131 | 105 |
| `RejectRetransmit` (`0x00002000`) | 4,075 | 4,075 | 11 |
| `TimeSync` (`0x01000000`) | 1,543,645 | 1,543,645 | 1,679 |
| `Flow` (`0x08000000`) | 28,690,189 | 28,690,189 | 40 |

Those that fit without it have fragments, and the bytes of the missing header look like the start of one by chance. As a `double`, the time is between 0 and 1,000,000,000 in every packet with `TimeSync`.

</details>
