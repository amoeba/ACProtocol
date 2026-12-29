**Title:** C2SPacket: change Time from ulong to double

---

🤖 This PR was written by Claude Code using `claude-opus-5-6`.

The time that clients send is seconds as a `double`, but `C2SPacket` has it as a `ulong`:

https://github.com/ACClientLib/ACProtocol/blob/ed41c7cd2f1d1de94c7b4cbfd11ed52dfeba3e3e/protocol.xml#L8485-L8487

This changes it to a `double`, as it already is in `S2CPacket`, and says in its text that it's in seconds.

## Why this is right

Read as a `double`, the time goes up by one second per second. In the retail captures, I compared each time with the one before it on the same connection, and with how much later it was captured. Of 10,187,412 pairs, 10,187,074 agree within 0.1 seconds, and all agree within 10.

For example, this is a client's packet with the flags `TimeSync` and `EchoRequest`, split into the header, the time and the echo:

```
33000000 02000003 C083695E 0100 3100 0C00 0100
D665E37BC8B5BD41
3B219442
```

The time is 498,452,603.888 as a `double`, and 4,737,142,255,740,216,790 as a `ulong`.

| Source | Says | Link |
|---|---|---|
| Retail captures | The time keeps pace with the clock in all 9 servers' captures | Script below |
| Retail client | Makes the header from a `double`, its current time, and has a function that sets it to the current time again | [making it](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L374825), [with the current time](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L375445-L375446), [setting it again](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L374586-L374589) |
| ACE | Reads a `double` | [`PacketHeaderOptional.cs` L103-L108](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderOptional.cs#L103-L108) |
| GDLE | Skips the 8 bytes. A check that is commented out reads them as a `double` | [`PacketController.cpp` L626-L643](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L626-643) |
| Chorizite | Has the same bug: a `ulong`, also in the reader it uses, which is written by hand | [`protocol.xml` L8512-L8514](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8512-L8514), [`TimeSyncHeader.cs` L5-L12](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Packets/TimeSyncHeader.cs#L5-L12) |

## What I'm not sure about

Nothing.

## Effect

The same 8 bytes are read, but as a `double`. In code generated from `C2SPacket`, `Time` changes type. Chorizite doesn't generate its packet headers, so its code doesn't change.

<details>
<summary>How to check this yourself</summary>

Run this Python script on `AC1 Pcaps.7z` from [ACCPP](https://www.accpp.net). It takes a few minutes, as it reads every packet:

```python
# Usage: c2s_time.py */*.pcap, from the folder that holds the server folders
import collections, struct, subprocess, sys

# Optional headers of C2SPacket that can come before the time, with their sizes. Those of
# -1 are a count and that many u32s.
SIZES = [(0x100, 8), (0x1000, -1), (0x2000, -1), (0x4000, 4), (0x20000, 8), (0x80000, 8),
         (0x400000, 8)]

def client_packets(path):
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
        if 9000 <= target <= 9020 and not 9000 <= source <= 9020 and len(packet) >= 20:
            if struct.unpack_from('<H', packet, 16)[0] == len(packet) - 20:
                yield seconds + part / unit, (frame[26:34], source, target), packet

count, low, high = collections.Counter(), float('inf'), 0
for path in sys.argv[1:]:
    last = {}
    for when, connection, packet in client_packets(path):
        flags, body = struct.unpack_from('<I', packet, 4)[0], packet[20:]
        if not flags & 0x1000000:
            continue
        count['packets'] += 1
        if flags & 0x10000:  # LoginRequest, which has no fixed size
            count['skipped'] += 1
            continue
        at = 0
        for flag, size in SIZES:
            if flags & flag:
                at += size if size >= 0 else 4 + 4 * struct.unpack_from('<I', body, at)[0]
        time = struct.unpack_from('<d', body, at)[0]
        count['0 to 1e9'] += 0 < time < 1e9
        low, high = min(low, time), max(high, time)
        # How much it went up since the connection's last one, compared to the capture's clock
        if connection in last:
            before, time_before = last[connection]
            off = abs((time - time_before) - (when - before))
            count['pairs'] += 1
            for limit in (0.1, 1, 10):
                count[f'within {limit} s'] += off <= limit
        last[connection] = when, time
    count['captures'] += bool(last)
print(dict(count), low, high)
```

This is the result over 4,257 captures, of which 3,901 have such packets:

| | Count |
|---|---|
| Packets from clients with a time | 10,199,336 |
| Between 0 and 1,000,000,000 as a `double` | 10,199,336 |
| Pairs of one time and the next on the same connection | 10,187,412 |
| Agree with the capture's clock within 0.1 seconds | 10,187,074 |
| Within 1 second | 10,187,388 |
| Within 10 seconds | 10,187,412 |

The times go from 393,033,351 to 671,950,525, which is 12.5 to 21.3 years.

</details>
