# Changelog

Changes to `protocol.xml` in this fork, compared to [ACClientLib/ACProtocol](https://github.com/ACClientLib/ACProtocol). Each entry has the evidence needed to propose the change upstream.

- Newest first, one change per entry, dated by when the change was made.
- **Before** links to the lines the change replaces.
- **Upstream** says where the change stands: `Not submitted`, `Submitted`, `Merged`, `Replaced` by a later entry, or `Not ready` and why.
- To add or update an entry, follow [the `acprotocol-changelog` skill](.agents/skills/acprotocol-changelog/SKILL.md).

## Sources

| Source | Version cited |
|---|---|
| ACE | [`5929bee`](https://github.com/ACEmulator/ACE/tree/5929bee46fad7d310e0a323603e96c2915d7aa61) |
| GDLE | [`353cbab`](https://gitlab.com/Scribble/gdlenhanced/-/tree/353cbab52ef7da2b7063bc3e3f008461d8531693) |
| Chorizite | [`ff7dffd`](https://github.com/Chorizite/Chorizite.ACProtocol/tree/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371). Its code is generated from its own copy of `protocol.xml`, so it can share a mistake with this one |
| Upstream | [`3b3b70e`](https://github.com/ACClientLib/ACProtocol/tree/3b3b70eec42fe30dfe87628670287f790acdc921), for the schema before each change |
| Retail client | The build of September 2013 (11.4186), unless an entry says that it's the 2015 one (11.6096). 2015 is the last build, and the one that players had when the captures were made. On 2026-12-26, all claims about the client were checked against the 2015 build too. Two were wrong, and are corrected in their entries. Decompiled code of both builds is in [acclient-AI-RE](https://github.com/Mag-nus/acclient-AI-RE/tree/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4) |
| Pcaps | 4,257 captures from retail servers in January 2017: Darktide, Frostfell, Harvestgain, Leafcull, Morningthaw, Solclaim, Thistledown, Verdantine and WintersEbb |

The queries need DuckDB with [duckdb-ac-pcap](https://github.com/amoeba/duckdb-ac-pcap). Run them from the folder that holds the server folders.

---

## 2026-12-28: Read the time in `C2SPacket` as a `double`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#52](https://github.com/ACClientLib/ACProtocol/pull/52).
- **Change:** [`93028b2`](https://github.com/ACClientLib/ACProtocol/commit/93028b235eeebab8ec3697509a9d2d0f4de78089), made upstream first
- **Before:** [`protocol.xml` L8485-L8487](https://github.com/ACClientLib/ACProtocol/blob/ed41c7cd2f1d1de94c7b4cbfd11ed52dfeba3e3e/protocol.xml#L8485-L8487)

`Time` in `C2SPacket` was a `ulong`, but it's a `double`, in seconds, as in `S2CPacket`. Both are 8 bytes, so nothing else moves, but every time was read as a huge number.

**Breaking for generated code:** the field changes from `ulong` to `double`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads a `double` | [`PacketHeaderOptional.cs` L103-L108](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderOptional.cs#L103-L108) |
| GDLE | Skips the 8 bytes. A check that is commented out reads them as a `double` | [`PacketController.cpp` L626-L643](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L626-643) |
| Chorizite | Has the same bug: a `ulong`, also in the reader it uses, which is written by hand | [`protocol.xml` L8512-L8514](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8512-L8514), [`TimeSyncHeader.cs` L5-L12](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Packets/TimeSyncHeader.cs#L5-L12) |
| Pcaps | Read as a `double`, the time goes up by one second per second, on all 9 servers | Below |

This compares each time with the one before it on the same connection, and with how much later it was captured. 3,901 of the captures have packets from a client with a time:

| | Count |
|---|---|
| Packets from clients with a time | 10,199,336 |
| Between 0 and 1,000,000,000 as a `double` | 10,199,336 |
| Pairs of one time and the next on the same connection | 10,187,412 |
| Agree with the capture's clock within 0.1 seconds | 10,187,074 |
| Within 1 second | 10,187,388 |
| Within 10 seconds | 10,187,412 |

The times go from 393,033,351 to 671,950,525, which is 12.5 to 21.3 years.

For example, this packet has the flags `TimeSync` and `EchoRequest`. It's split into the header, the time and the echo. The time is 498,452,603.888 as a `double`, and 4,737,142,255,740,216,790 as a `ulong`:

```
33000000 02000003 C083695E 0100 3100 0C00 0100
D665E37BC8B5BD41
3B219442
```

The retail client of 2015 agrees. It makes the header from a double, in `CTimeSyncHeader::CreateFromData` ([L374825](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L374825)), and passes it its current time ([L375445-L375446](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L375445-L375446)). `CTimeSyncHeader::UpdateTimeSensitivePayload` sets it to the current time again ([L374586-L374589](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L374586-L374589)).

This was reported in [amoeba/asheron-rs#88](https://github.com/amoeba/asheron-rs/issues/88).

<details>
<summary>Script</summary>

```python
# Usage: c2s_time.py */*.pcap.zst, from the folder that holds the server folders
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

</details>

---

## 2026-12-28: Read `LogonServerAddr` and `Referral` in the order of their flags

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#49](https://github.com/ACClientLib/ACProtocol/pull/49). No capture shows this order, only the client's code
- **Change:** [`3d69811`](https://github.com/amoeba/ACProtocol/commit/3d69811d5cf8b1b886e0b7153aa78d458aa12baf), [#37](https://github.com/amoeba/ACProtocol/pull/37)
- **Before:** [`protocol.xml` L8484-L8492](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8484-L8492)

`LogonServerAddr` (`0x200`) and `Referral` (`0x800`) were read after `AckSequence` (`0x4000`), and since [#36](https://github.com/amoeba/ACProtocol/pull/36) also after both lists (`0x1000` and `0x2000`). Now they come before them, so all optional headers of `S2CPacket` are in the order of their flags. This only matters for a packet that has one of the two together with one of the other three.

| Source | What it does | Citation |
|---|---|---|
| ACE | Doesn't say. It has the flags, but doesn't read either header. It has a packet with only a `Referral`, but nothing sends it. The headers that it does read are in the order of their flags | [`PacketHeaderFlags.cs` L13-L15](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderFlags.cs#L13-L15), [`PacketHeaderOptional.cs` L46-L123](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderOptional.cs#L46-L123), [`PacketOutboundReferral.cs` L5-L30](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketOutboundReferral.cs#L5-L30) |
| GDLE | Doesn't say. It doesn't have `0x200`, and `0x800` is commented out | [`NetworkDefs.h` L47-L74](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L47-L74) |
| Chorizite | **Disagrees:** has the old order, as the old schema that it's generated from | [`protocol.xml` L8534-L8546](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8534-L8546) |
| Pcaps | Don't say. No packet has one of the two together with another optional header | Below |

Chorizite's order is no evidence of its own, as it's a copy of the same schema.

What the order is based on is the retail client of 2015. `COptionalHeaderFactory::RegisterOptionalHeaderType` keeps the readers of all optional headers sorted by flag, lowest first ([L466128-L466153](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466128-L466153)). `AddOptionalHeadersToPacket` goes through them in that order, and each one reads from where the last one stopped ([L466174-L466203](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466174-L466203)). The two are registered there with their flags like all others ([L793644-L793660](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L793644-L793660)).

In the captures, 27,539 packets from servers have `Referral`. None has another optional header, and all have exactly the 32 bytes of `ReferralHeader`. So they're read as before. No packet has `LogonServerAddr`.

**Not proven:** that a retail server ever sent such a combination.

<details>
<summary>Script</summary>

```python
# python3 s2c_order.py */*.pcap.zst, from the folder that holds the server folders
import collections, struct, subprocess, sys

def server_packets(path):
    data = subprocess.run(['zstd', '-dc', path], stdout=subprocess.PIPE).stdout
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

total, exact = collections.Counter(), collections.Counter()
for path in sys.argv[1:]:
    for when, packet in server_packets(path):
        flags = struct.unpack_from('<I', packet, 4)[0] & ~3  # not sent again, encrypted
        if flags & 0xA00:  # LogonServerAddr, Referral
            total[flags] += 1
            exact[flags] += flags == 0x800 and len(packet) == 20 + 32
print({hex(flags): (n, exact[flags]) for flags, n in sorted(total.items())})
```

</details>

---

## 2026-12-28: Add five optional headers to `S2CPacket`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#49](https://github.com/ACClientLib/ACProtocol/pull/49).
- **Change:** [`22b8eed`](https://github.com/amoeba/ACProtocol/commit/22b8eedb0c2d7a97a16143d2930de355f6684f75), [#36](https://github.com/amoeba/ACProtocol/pull/36)
- **Before:** [`protocol.xml` L8483-L8508](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8483-L8508)

`S2CPacket` had no fields for five headers that retail servers sent: `ServerSwitch`, `RequestRetransmit`, `RejectRetransmit`, `TimeSync` and `Flow`. Their bytes were read as whatever came next, such as fragments. Now they're there, in the order of their flags, except that `LogonServerAddr` and `Referral` still came after the two lists. A later entry, "Read `LogonServerAddr` and `Referral` in the order of their flags", fixes that. No capture has them together. The types are the ones that `C2SPacket` has, except for the time, which is a `double` in seconds.

**Breaking for generated code:** `S2CPacket` has the new fields `ServerSwitch`, `RetransmitSequences`, `RejectSequences`, `Time` and `Flow`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Agrees. It reads all five in this order, from packets in either direction, and skips the 8 bytes of `ServerSwitch`. It writes both lists, and the time as a double between the acknowledgment and the echo. It has a packet with a `ServerSwitch` of two `uint`s, but nothing sends it, and it never writes `Flow` | [`PacketHeaderOptional.cs` L46-L123](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketHeaderOptional.cs#L46-L123), [`NetworkSession.cs` L480](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/NetworkSession.cs#L480), [L1136-L1171](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/NetworkSession.cs#L1136-L1171), [`PacketRejectRetransmit.cs` L7-L17](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketRejectRetransmit.cs#L7-L17), [`PacketOutboundServerSwitch.cs` L5-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketOutboundServerSwitch.cs#L5-L13) |
| GDLE | Agrees on four. It writes both lists as a count and that many sequences, and the time as a double after the acknowledgment. It only reads `Flow`, as 4 and 2 bytes. It doesn't have `ServerSwitch`: a comment says that it isn't sure what `0x100` is | [`PacketController.cpp` L218-L230](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L218-L230), [L341-L349](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L341-L349), [L509-L517](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L509-L517), [L700-L713](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L700-L713), [`NetworkDefs.h` L56](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L56) |
| Chorizite | Has the same gap, as the old schema that it's generated from. Its `C2SPacket` has all five, with the time as a `ulong` | [`protocol.xml` L8534-L8559](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8534-L8559), [L8487-L8524](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8487-L8524) |
| Pcaps | The new layout uses exactly all bytes of all 29,282,575 packets with one of the five. The old one does for 1,843 | Below |

4,190 of the captures have packets from a server. This counts those with at least one of the five headers. A packet with several is in several rows. Packets that more than one capture holds are counted each time. "Fit" means that the headers, and then whole fragments, use exactly all bytes:

| Header | Packets | Fit the new layout | Fit the old one |
|---|---|---|---|
| `ServerSwitch` (`0x00000100`) | 22,225 | 22,225 | 8 |
| `RequestRetransmit` (`0x00001000`) | 203,131 | 203,131 | 105 |
| `RejectRetransmit` (`0x00002000`) | 4,075 | 4,075 | 11 |
| `TimeSync` (`0x01000000`) | 1,543,645 | 1,543,645 | 1,679 |
| `Flow` (`0x08000000`) | 28,690,189 | 28,690,189 | 40 |

The headers came in 65 combinations, not counting the flags for encryption and for sending again. The new layout fits all packets of each. The old one only fits some with fragments, where the bytes of the missing header look like the start of a fragment by chance.

Read as a double, the time is between 0 and 1,000,000,000 in all 1,543,645 packets with `TimeSync`. The second value of `ServerSwitch` is always 0.

For example, this packet from Darktide has the flags `RejectRetransmit` and `Flow`. After the header come one rejected sequence (`0xB7A`), and then 598 bytes in the interval `0x363`:

```
840B0000 02200008 C6CF2E76 1100 6503 0E00 0200
01000000 7A0B0000
56020000 6303
```

The retail client of 2015 agrees. It keeps the readers of these headers sorted by flag ([L466128-L466153](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466128-L466153)), and has one for each of the five ([L793520-L793675](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L793520-L793675)). It makes the header for the time from a double (`CTimeSyncHeader::CreateFromData`, [L374825](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L374825)), and reads 4 and 2 bytes for `Flow` ([L466466](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466466)). The lists are read by `CSeqIDListHeader`, which refuses more than 114 sequences ([L466520](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466520), [L466607](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L466607)).

The time in `C2SPacket` was still a `ulong` after this. A later entry, "Read the time in `C2SPacket` as a `double`", fixes that.

<details>
<summary>Script</summary>

```python
# python3 s2c_headers.py */*.pcap.zst, from the folder that holds the server folders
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
    data = subprocess.run(['zstd', '-dc', path], stdout=subprocess.PIPE).stdout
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

total, new, old, times, switches, files = (collections.Counter() for _ in range(6))
for path in sys.argv[1:]:
    for when, packet in server_packets(path):
        flags, body = struct.unpack_from('<I', packet, 4)[0], packet[20:]
        files[path] = 1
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
print('times', dict(times), 'switches', dict(switches))
for flags, n in sorted(total.items()):
    print(f'0x{flags:08X} {n} {new[flags]} {old[flags]}')
```

</details>

---

## 2026-12-27: Read the top byte of a `PHashTable`'s size as an index, not a power of two

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#48](https://github.com/ACClientLib/ACProtocol/pull/48).
- **Change:** [`14a1712`](https://github.com/amoeba/ACProtocol/commit/14a171273be6128e60adac36dad3ce2293eceabd), [#35](https://github.com/amoeba/ACProtocol/pull/35)
- **Before:** [`protocol.xml` L5359](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5359)

The top byte of a `PHashTable`'s size was read as a power of two, so `0x03` was 8 buckets. It's an index into the client's list of bucket counts, where 3 is 89. `Buckets` becomes `BucketSizeIndex`, and its text has the list. It also says that the entries must be in the order of their buckets, because the client drops those that aren't. The bytes and `Count` stay as they were.

**Breaking for generated code:** the subfield `Buckets` is now `BucketSizeIndex`, with a different value.

| Source | What it does | Citation |
|---|---|---|
| ACE | Agrees on the result, not on the field. It writes `0x03` and `0x01` in the top byte, as 768 and 256 in a 16-bit field that its comments call unused, but sorts the entries by ID modulo 89 and 23. Those are what the list has at 3 and 1 | [`RestrictionDB.cs` L82-L98](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/RestrictionDB.cs#L82-L98), [`AllegianceHierarchy.cs` L164-L176](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/AllegianceHierarchy.cs#L164-L176) |
| GDLE | **Disagrees:** takes the top byte as the number of buckets itself, and ignores it when reading. It writes the entries in order of their keys. For houses it uses a `PackableHashTable` instead | [`Packable.h` L448](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/Packable.h#L448), [L485](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/Packable.h#L485), [`PublicWeenieDesc.h` L16](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.h#L16) |
| Chorizite | **Disagrees:** has the power of two, as the old schema that it's generated from. Its reader doesn't use it | [`protocol.xml` L5401](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5401), [`BinaryReaderExtensions.cs` L90-L104](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Extensions/BinaryReaderExtensions.cs#L90-L104) |
| Pcaps | All house tables have 3, and all are sorted by ID modulo 89 | Below |

GDLE can't be right for retail: with 3 buckets, or with the keys in order, the captured tables wouldn't be sorted by ID modulo 89. Only 4 of the 64 tables are in the order of 3 buckets.

There are 122 messages `0x0248` (`House_UpdateRestrictions`) in 55 captures, with up to 41 entries. All have 3 in the top byte, and use exactly all bytes. 64 have two or more entries. This is how many of those are sorted by ID modulo each number of buckets:

| Buckets | Sorted |
|---|---|
| 8, the old meaning of 3 | 6 of 64 |
| 11 | 6 of 64 |
| 23 | 3 of 64 |
| 47 | 3 of 64 |
| **89** | **64 of 64** |
| 191 | 3 of 64 |
| 383 | 5 of 64 |
| 761 | 5 of 64 |
| 768 | 4 of 64 |

The few that are also sorted by another number are small tables, of 2 to 9 entries.

The retail client agrees. When it reads such a table, it uses the top byte as an index into `g_bucketSizesBegin`, limited to the last one, and makes that many buckets. When it writes one, it puts the index there. Then `add_for_unpacking` takes each entry, and refuses one whose bucket is lower than that of the entry before. The caller doesn't check that, so the entry is lost. See `PHashTable<unsigned long,unsigned long>::StreamPack` in the build of 2013 ([L473362-L473465](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L473362-L473465)), and in the one of 2015 the same code for `PHashTable<unsigned long,SpellSet>` ([L447763-L447871](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L447763-L447871)) and `add_for_unpacking` ([L447906-L447934](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L447906-L447934)).

The list itself is data in the client of 2015 (`acclient.exe`, SHA-1 `afcff54edc9b0c0efdd4f761048c2ea1e4c248b8`): 23 numbers of 32 bits from address `0x795670`, followed by how many there are.

This was found with the client in Wine against gromnie-server, which wrote these tables in random order. Guests of a house were locked out of it now and then.

**Not proven:** the index for tables other than those of houses. The officers in the 140,440 messages `0x0020` (`Allegiance_AllegianceUpdate`) always have 1 in the top byte, but there's never an officer to see the order of.

<details>
<summary>Queries</summary>

```sql
LOAD ac_pcap;
SET threads = 3;
CREATE TEMP TABLE m AS
SELECT row_number() OVER () AS id, filename, size, data,
       TRY_CAST('0x' || hex(data[25:25]) AS UINTEGER) AS top,
       TRY_CAST('0x' || hex(data[24:24]) || hex(data[23:23]) || hex(data[22:22]) AS UINTEGER) AS entries
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0x0248'::UINTEGER;
SELECT top, count(*) AS messages, count(DISTINCT filename) AS captures, max(entries) AS most_entries,
       count(*) FILTER (size = 25 + 8 * entries) AS exact_size, count(*) FILTER (entries > 1) AS with_two_or_more
FROM m GROUP BY 1;
CREATE TEMP TABLE keys AS
SELECT id, i, CAST('0x' || hex(data[29+8*i:29+8*i]) || hex(data[28+8*i:28+8*i]) || hex(data[27+8*i:27+8*i]) || hex(data[26+8*i:26+8*i]) AS UINTEGER) AS key
FROM (SELECT id, data, unnest(range(entries::BIGINT)) AS i FROM m WHERE entries > 1);
SELECT buckets, count(*) AS tables, count(*) FILTER (sorted) AS sorted
FROM (SELECT buckets, id, list(key % buckets ORDER BY i) = list(key % buckets ORDER BY key % buckets) AS sorted
      FROM keys, unnest([8, 11, 23, 47, 89, 191, 383, 761, 768]) AS b(buckets) GROUP BY ALL)
GROUP BY 1 ORDER BY 1;
```

The officers:

```sql
LOAD ac_pcap;
SELECT hex(data[33:36]) AS officers, count(*) AS messages
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '20000000'
GROUP BY 1;
```

</details>

---

## 2026-12-27: Give `Character_RemovePlayerPermission` its opcode, `0x021A`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#28](https://github.com/ACClientLib/ACProtocol/pull/28).
- **Change:** [`3dae7cd`](https://github.com/amoeba/ACProtocol/commit/3dae7cd5219c2471f12453ddfef91640514731e4), [#34](https://github.com/amoeba/ACProtocol/pull/34)
- **Before:** [`protocol.xml` L375](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L375), [L7200-L7202](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7200-L7202)

The action for `/permit remove` had the opcode `0x0220`, but the retail client sends `0x021A`, right after the `0x0219` of `/permit add`. With the old opcode, a reader doesn't know what the client sent. The only field, a string, was right. Both the enum and the action change, and move to their place by number.

**Breaking for generated code:** the value of `Character_RemovePlayerPermission` in `GameAction` changes from `0x0220` to `0x021A`. Its name stays the same.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has `0x021A`, and reads one string | [`GameActionType.cs` L100](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/GameActionType.cs#L100), [`GameActionRemovePlayerPermission.cs` L7-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionRemovePlayerPermission.cs#L7-L13) |
| GDLE | Has `0x021A`, and reads one string | [`GameEnums.h` L4169](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4169), [`ClientEvents.cpp` L3378-L3380](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3378-L3380) |
| Chorizite | **Disagrees:** has `0x0220`, as the old schema that it's generated from | [`protocol.xml` L380](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L380), [L7242](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7242) |
| Pcaps | Don't have it: nobody took a permission back, so there's neither a `0x021A` nor a `0x0220` | Below |

Chorizite only repeats the old schema, so it isn't a second source for `0x0220`.

As the captures don't have it, the main evidence is what the retail client itself sends. With the client in Wine against gromnie-server on 2026-12-27, typing `/permit remove Bob` sent this action. `Bob` is a test character. After the opcode, the string uses exactly all 8 bytes:

```
1A020000 0300 426F62 000000
```

Decompiled code of the client agrees. `CM_Character::Event_RemovePlayerPermission` writes 538 (`0x021A`) and then the name, in both builds ([2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L684447-L684475), [2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L699582-L699609)).

The captures have 24,186,109 game actions, in 3,646 files:

| Opcode | Actions |
|---|---|
| `0x0219`, `/permit add` | 120, in 24 captures. All have exactly the size for one string |
| `0x021A` | 0 |
| `0x0220` | 0 |

**Not proven:** that retail servers took `0x021A`, as no capture has one.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SET threads = 2;
CREATE TEMP TABLE a AS
SELECT filename, size, hex(data[10:10]) || hex(data[9:9]) AS action,
       hex(data[11:12]) AS high,
       TRY_CAST('0x' || hex(data[14:14]) || hex(data[13:13]) AS UINTEGER) AS length
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER;
SELECT count(*) AS actions, count(DISTINCT filename) AS captures FROM a;
SELECT action, count(*) AS actions, count(DISTINCT filename) AS captures,
       count(*) FILTER (size = 12 + (2 + length + 3) // 4 * 4) AS exact_size
FROM a WHERE action IN ('0219', '021A', '0220') AND high = '0000' GROUP BY 1;
```

</details>

## 2026-12-26: Read the values of float properties in updates as `double`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#30](https://github.com/ACClientLib/ACProtocol/pull/30).
- **Change:** [`5b0c09c`](https://github.com/amoeba/ACProtocol/commit/5b0c09c5e519ff3678272bc0d4a068c417fef3c2), [#33](https://github.com/amoeba/ACProtocol/pull/33)
- **Before:** [`protocol.xml` L8036](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8036), [L8042](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8042)

`Value` in `Qualities_PrivateUpdateFloat` (`0x02D3`) and `Qualities_UpdateFloat` (`0x02D4`) was a 4-byte `float`, but it's an 8-byte `double`. With the old type, a reader got a wrong value for everything but 0, and left the last 4 bytes. `FloatProperties` in the qualities of objects already had `double`.

**Breaking for generated code:** `Value` changes from `float` to `double` in both messages.

| Source | What it does | Citation |
|---|---|---|
| ACE | Takes and writes a `double` in both | [`GameMessagePrivateUpdatePropertyFloat.cs` L8-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePrivateUpdatePropertyFloat.cs#L8-L13), [`GameMessagePublicUpdatePropertyFloat.cs` L16-L22](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePublicUpdatePropertyFloat.cs#L16-L22) |
| GDLE | Writes a `double` in both | [`WeenieObject.cpp` L1265](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1265), [L1274](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1274) |
| Chorizite | **Disagrees:** has `float`, as the old schema that it's generated from | [`protocol.xml` L8082](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8082), [L8088](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8088) |
| Pcaps | All 4,135 messages have exactly the size for a `double`, and are 4 bytes longer than with a `float` | Below |

Chorizite only repeats the old schema, so it isn't a second source for `float`.

| | `0x02D3` | `0x02D4` |
|---|---|---|
| Messages | 4,085, in 1,528 captures | 50, in 26 captures |
| Size of every message | 17 = 4 + 1 + 4 + **8** | 21 = 4 + 1 + 4 + 4 + **8** |
| Size with a `float` | 13 | 17 |
| As a `double`, 0, or from 2<sup>-20</sup> to 2<sup>32</sup> without its sign | all | all |
| Exactly 0 | 693 | 7 |

An example, with property 138 (`0x8A`, `SlayerDamageBonus`) and the value 1.7. As a `float`, its first 4 bytes would be 0.0000000417:

```
D4020000 00 7B31F89D 8A000000 333333333333FB3F
```

As extra support, the retail client reads 8 bytes as a `double` too. For the private message, that's in `CM_Qualities::DispatchUI_PrivateUpdateFloat` ([2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L696487)). For the public one, it's in `CM_Qualities::DispatchUI_UpdateFloat` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/GAME/game_cevents/CM_Qualities.c#L696)), as the 2015 code of that function didn't decompile cleanly.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SET threads = 2;
-- If it's a double, its last two bytes have the exponent. This ignores the sign.
SELECT printf('0x%04X', opcode) AS message, size, count(*) AS messages,
       count(DISTINCT filename) AS captures,
       count(*) FILTER (
         hex(data[size - 7:size]) = '0000000000000000'
         OR ('0x' || hex(data[size:size]) || hex(data[size - 1:size - 1]))::UINTEGER // 16 % 2048
            BETWEEN 1023 - 20 AND 1023 + 31
       ) AS sensible_double,
       count(*) FILTER (hex(data[size - 7:size]) = '0000000000000000') AS zero
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated
  AND opcode IN ('0x02D3'::UINTEGER, '0x02D4'::UINTEGER)
GROUP BY ALL ORDER BY 1, 2;
```

</details>

## 2026-12-26: Read the property before the object in `Qualities_UpdateString`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#27](https://github.com/ACClientLib/ACProtocol/pull/27).
- **Change:** [`83420a0`](https://github.com/amoeba/ACProtocol/commit/83420a0dcc768137c2c92de1b92f63871408bc8d), [#32](https://github.com/amoeba/ACProtocol/pull/32)
- **Before:** [`protocol.xml` L8052-L8053](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L8052-L8053)

`Qualities_UpdateString` (`0x02D6`) had `ObjectId` before `Key`, like the other updates of objects. But retail servers sent the property first here. Both are 4 bytes, so nothing else moves. With the old order, a reader takes the property for the object, and fails or gets a wrong property. The other updates of objects stay as they are.

**Breaking for generated code:** `ObjectId` and `Key` change places. Their names and types stay the same.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the sequence, the property, the object, then the aligned string | [`GameMessagePublicUpdatePropertyString.cs` L19-L23](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/Messages/GameMessagePublicUpdatePropertyString.cs#L19-L23) |
| GDLE | **Disagrees:** writes the object first | [`WeenieObject.cpp` L1319-L1323](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/WeenieObject.cpp#L1319-L1323) |
| Chorizite | **Disagrees:** has the object first, as the old schema that it's generated from | [`protocol.xml` L8098-L8099](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L8098-L8099) |
| Pcaps | The property is first in all 6,396 messages | Below |

GDLE is an emulator, so it only shows what its authors chose. The captures show what retail servers sent.

| First number | `PropertyString` | Messages | The second number is an object in the same capture |
|---|---|---|---|
| 1 | `Name` | 5,968 | 5,961 |
| 7 | `Inscription` | 1 | 1 |
| 8 | `ScribeName` | 1 | 1 |
| 14 | `Use` | 14 | 11 |
| 16 | `LongDesc` | 47 | 46 |
| 23 | `ScribeAccount` | 1 | 1 |
| 25 | `CraftsmanName` | 44 | 41 |
| 39 | `TinkerName` | 260 | 255 |
| 40 | `ImbuerName` | 46 | 44 |
| 52 | `GearPlatingName` | 14 | 11 |

- The messages are in 662 captures, from all 9 servers. An "object in the same capture" is one that an `Item_CreateObject` (`0xF745`) named. The first number never is one.
- The second number is at least `0x73B9C051` in every message, so it's never a `PropertyString`.
- Both layouts use exactly all bytes of every message, as they only differ in the order. So the size doesn't tell them apart, only the values do.

An example, with property 52 (`0x34`), object `0xD7ECCBEF` and "Core Helm Plating":

```
D6020000 00 34000000 EFCBECD7 000000 1100 436F72652048656C6D20506C6174696E67 00
```

Other updates of objects do have the object first. In the captures, the first number is at least `0x10000000` in all 620,868 `Qualities_UpdateInt`, 622,609 `Qualities_UpdateBool`, 50 `Qualities_UpdateFloat`, 20,055 `Qualities_UpdateDataId`, 875,858 `Qualities_UpdateInstanceId` and 359 `Qualities_UpdateSkillAC`. The others aren't in the captures.

**The retail client ignores this message as retail servers sent it.** It takes the first number as the object's ID, in `UIQueueManager::HandleStringUpdateEvents` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L394017-L394022), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394012-L394017)), and looks it up in `UpdateStat` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L391592-L391596), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L391547-L391551)). With the property first, that finds no object, and it does nothing. The machine code of the 2015 `acclient.exe` does the same, so it isn't a mistake of the decompiler. It's probably a bug in the retail game that nobody noticed: 5,916 of the 5,968 names in these messages are also in the `Item_CreateObject` for the same object. The query is in [the PR](https://github.com/ACClientLib/ACProtocol/pull/27).

**For servers:** the client only acts on this message with the object first, which is the other order than in the schema.

An earlier test with the real client showed no change of a `Name` with either order. The object-first result may be because `UpdateStat` for strings doesn't call `ACCWeenieObject::OnStatUpdated`, unlike the one for ints ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L391510)).

**Corrected on 2026-12-27:** this entry said that it isn't proven which number the client reads as the object.

<details>
<summary>Queries</summary>

```sql
LOAD ac_pcap;
SET threads = 2;
CREATE TEMP TABLE m AS
SELECT filename, opcode, size,
       '0x' || hex(data[9:9]) || hex(data[8:8]) || hex(data[7:7]) || hex(data[6:6]) AS a,
       '0x' || hex(data[13:13]) || hex(data[12:12]) || hex(data[11:11]) || hex(data[10:10]) AS b,
       ('0x' || hex(data[18:18]) || hex(data[17:17]))::UINTEGER AS length
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0x02D6'::UINTEGER;
-- Objects that the server had shown to the client in the same capture
CREATE TEMP TABLE objects AS
SELECT DISTINCT filename,
       '0x' || hex(data[8:8]) || hex(data[7:7]) || hex(data[6:6]) || hex(data[5:5]) AS id
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER
  AND filename IN (SELECT filename FROM m);
SELECT a::UINTEGER AS first, count(*) AS messages,
       count(*) FILTER (size = (18 + length + 3) // 4 * 4) AS exact_size,
       min(b) AS lowest_second, max(b) AS highest_second,
       count(*) FILTER (EXISTS (FROM objects o WHERE o.filename = m.filename AND o.id = m.b)) AS second_is_object,
       count(*) FILTER (EXISTS (FROM objects o WHERE o.filename = m.filename AND o.id = m.a)) AS first_is_object
FROM m GROUP BY 1 ORDER BY 1;
SELECT count(*) AS messages, count(DISTINCT filename) AS captures, count(DISTINCT split_part(filename, '/', -2)) AS servers FROM m;
```

The other updates of objects:

```sql
LOAD ac_pcap;
SET threads = 2;
SELECT printf('0x%04X', opcode) AS message, count(*) AS messages,
       count(*) FILTER (('0x' || hex(data[9:9]))::UINTEGER >= 16) AS object_first
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode % 2 = 0
  AND opcode BETWEEN '0x02CE'::UINTEGER AND '0x02EA'::UINTEGER
GROUP BY opcode ORDER BY opcode;
```

</details>

## 2026-12-26: Allow stages of contracts that count progress

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#21](https://github.com/ACClientLib/ACProtocol/pull/21).
- **Change:** [`be87730`](https://github.com/amoeba/ACProtocol/commit/be8773000e4c05eecac00c66e7525518650516c6), [#31](https://github.com/amoeba/ACProtocol/pull/31)
- **Before:** [`protocol.xml` L6882](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6882), [L2562](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2562)

`ContractStage` only has the values 1 to 3, but a stage of 4 or more is 4 + the progress, such as the number of kills. A reader that refuses unknown values couldn't read those. The field in `ContractTracker` is now a `uint`, and its text explains the values. The enum stays, for the names of 1 to 3.

**Breaking for generated code:** the type of `ContractStage` in `ContractTracker` changes from `ContractStage` to `uint`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has 1 to 3, and `ProgressCounter = 4`, to which it adds the progress. Writes a `uint` | [`ContractTracker.cs` L9-L15](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L9-L15), [L129](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L129), [L141](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L141) |
| GDLE | Doesn't send contracts. It only has the names of the action that abandons one and of some emotes | [`GameEnums.h` L4219](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4219), [`ClientEvents.cpp` L2309](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2309) |
| Chorizite | **Disagrees:** has the enum with 1 to 3, as the old schema that it's generated from | [`protocol.xml` L2608-L2612](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2608-L2612), [L6924](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6924) |
| Pcaps | 47,230 of 207,991 trackers have a stage from 4 to 54 | Below |

| Stage | Trackers in `Social_SendClientContractTracker` | In `Social_SendClientContractTrackerTable` |
|---|---|---|
| 1 | 97,348 | 15,901 |
| 2 | 30,229 | 4,087 |
| 3 | 10,922 | 2,274 |
| 4 or more | 40,280 | 6,950 |

The retail client shows the stage minus 4 in the contract's own progress text, for every stage from 4 up. That's in `gmContractsUI::FillProgressString` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/GAME/game_ui_misc/gmContractsUI.c#L1191), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L209668)).

The entry below has the query.

## 2026-12-26: Read the times of contracts as `double`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#20](https://github.com/ACClientLib/ACProtocol/pull/20).
- **Change:** [`cd9bfc2`](https://github.com/amoeba/ACProtocol/commit/cd9bfc29bbb34db4766889dbb7e4d3d3f94bffd1), [#31](https://github.com/amoeba/ACProtocol/pull/31)
- **Before:** [`protocol.xml` L6883-L6884](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6883-L6884)

`TimeWhenDone` and `TimeWhenRepeats` in `ContractTracker` were `long`, but they're `double`, in seconds. Both are 8 bytes, so nothing else moves, but every time other than 0 was read as a huge number. They're used in `Social_SendClientContractTracker` (`0x0315`) and `Social_SendClientContractTrackerTable` (`0x0314`).

**Breaking for generated code:** the two fields change from `long` to `double`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has and writes a `double` for both | [`ContractTracker.cs` L21-L22](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L21-L22), [L142-L143](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/ContractTracker.cs#L142-L143) |
| GDLE | Doesn't send contracts. It only has the names of the action that abandons one and of some emotes | [`GameEnums.h` L4219](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4219), [`ClientEvents.cpp` L2309](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2309) |
| Chorizite | **Disagrees:** has `long`, as the old schema that it's generated from | [`protocol.xml` L6925-L6926](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6925-L6926) |
| Pcaps | As a `double`, every time other than 0 is a whole number of seconds, of at most a week | Below |

Chorizite only repeats the old schema, so it isn't a second source for `long`.

| | `0x0315` | `0x0314` |
|---|---|---|
| Messages | 178,779, in 1,457 captures | 2,164, in 1,449 captures |
| Trackers | 178,779 | 29,212 |
| `TimeWhenDone` isn't 0 | 27, from 11 to 2,400 | 0 |
| `TimeWhenRepeats` isn't 0 | 4,737, from 51 to 597,600, all whole numbers | 661, from 458 to 592,232, all whole numbers |

For example, `00000000DC791941` is 417,399 seconds as a `double`, and 4,690,914,472,682,848,256 as a `long`. `TimeWhenRepeats` is only used in stage 3, when the contract is done.

**Size:** the old and new layouts have the same size, so that can't tell them apart.

- All 2,164 tables use exactly all of their bytes.
- All 178,779 single updates are 64 bytes. The header is 16 and the fields are 36, which leaves 12 bytes at the end that the schema doesn't have, before and after this change. They have 123,712 different values, partly leftover text, so they don't look like fields. ACE doesn't send them ([`GameEventSendClientContractTracker.cs` L9-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventSendClientContractTracker.cs#L9-L16)), and the retail client doesn't read them (`CM_Social.c`, [2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/GAME/game_cevents/CM_Social.c#L220-L234)).

The retail client packs both as a `double`, in `CContractTracker::Pack` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accquest/CContractTracker.c#L63-L87), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L448901-L448925)).

**Not proven:** only 27 trackers have a `TimeWhenDone`, so the captures don't show well what it means.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

-- little-endian numbers in a blob, counted from 1
CREATE MACRO u32(d, i) AS
  ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;
CREATE MACRO f64(d, i) AS unhex(
  hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) ||
  hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::BIT::DOUBLE;

CREATE TEMP TABLE messages AS
  SELECT filename, size, data, hex(data[13:14]) = '1403' AS is_table
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('14030000', '15030000');

-- a table has the number of trackers in 2 bytes, 2 bytes of buckets, and 32 bytes for each tracker with its key
SELECT is_table, count(*) AS messages, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (is_table AND size = 20 + 32 * (u32(data, 17) & 65535)) AS exact_tables,
  count(*) FILTER (NOT is_table AND u32(data, 45) <= 1 AND u32(data, 49) <= 1) AS updates_with_two_bools
FROM messages GROUP BY is_table;

-- a tracker is 28 bytes: version, contract, stage and two times
CREATE TEMP TABLE trackers AS
  SELECT is_table, u32(data, start) AS version, u32(data, start + 4) AS contract, u32(data, start + 8) AS stage,
    f64(data, start + 12) AS done, f64(data, start + 20) AS repeats
  FROM (
    SELECT is_table, data, 17 AS start FROM messages WHERE NOT is_table
    UNION ALL
    SELECT is_table, data, unnest(range(0, (u32(data, 17) & 65535)::INT)) * 32 + 25 AS start FROM messages WHERE is_table);

SELECT is_table, count(*) AS trackers, count(*) FILTER (done = 0) AS done_0, count(*) FILTER (repeats = 0) AS repeats_0,
  min(done) FILTER (done <> 0) AS done_from, max(done) AS done_to,
  min(repeats) FILTER (repeats <> 0) AS repeats_from, max(repeats) AS repeats_to,
  count(*) FILTER (repeats <> 0 AND repeats = round(repeats)) AS whole_repeats
FROM trackers GROUP BY is_table;

SELECT is_table, least(stage, 4) AS stage_up_to_4, count(*) AS trackers, max(stage) AS highest,
  count(*) FILTER (repeats <> 0) AS with_repeats, count(*) FILTER (done <> 0) AS with_done
FROM trackers GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-26: Make `House_UpdateRestrictions` a message of its own

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#26](https://github.com/ACClientLib/ACProtocol/pull/26).
- **Change:** [`9de429e`](https://github.com/amoeba/ACProtocol/commit/9de429efd44c1273d24afcf726b448fedd414759), [#30](https://github.com/amoeba/ACProtocol/pull/30)
- **Before:** [`protocol.xml` L233](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L233), [L7664-L7668](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7664-L7668). It goes between [L100 and L101](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L100-L101), and before [L7991](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7991)

Retail servers sent `0x0248`, which says who may enter a house, as a message of its own. The schema had it as an event inside `Ordered_GameEvent` (`0xF7B0`), so a reader that follows the schema didn't know the message. It's now in `S2CMessage` and the server's messages, and no longer in `GameEvent` and the game events. The fields are the same.

**Breaking for generated code:** `House_UpdateRestrictions` moves from the game events to the server's messages. Its name and fields stay the same.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** sends it as an event, with the same fields | [`GameEventType.cs` L67](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L67), [`GameEventHouseUpdateRestrictions.cs` L7-L17](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventHouseUpdateRestrictions.cs#L7-L17) |
| GDLE | Doesn't send it. `grep -rnE "0x0?248\b" Source` only finds the offset of a field | [`Transition.h` L156](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Transition.h#L156) |
| Chorizite | **Disagrees:** has it as an event, with the same fields, as the old schema that it's generated from | [`protocol.xml` L238](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L238), [L7706-L7710](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7706-L7710) |
| Pcaps | All 122 are messages of their own, in 55 captures. None is an event. Each has exactly the bytes of these fields | Below |

The maintainer of this fork decided to follow the captures, as they show what retail servers sent.

| Sent as | Messages | Captures | Exactly the bytes of the fields | Size | Players in the list |
|---|---|---|---|---|---|
| Message `0x0248` | 122 | 55 | 122 | 25 to 353 bytes | 0 to 41 |
| Event `0x0248` in `0xF7B0` | 0 | 0 | | | |

The size is 25 bytes, of which 4 are the opcode, and 8 for each player in the list.

The retail client handles it in `UIQueueManager::ProcessNetBlobData` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/UIQueueManager.c#L998-L1000), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394596-L394598)). That function handles events and messages of their own in the same way, so it doesn't show which one servers send.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

CREATE TEMP TABLE r AS
  SELECT filename, size, opcode = '0xF7B0'::UINTEGER AS event, data,
    ('0x' || hex(data[23:23]) || hex(data[22:22]))::INT AS guests
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated
    AND (opcode = '0x0248'::UINTEGER OR (opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '48020000'));

-- 25 bytes, and 8 for each player in the list
SELECT event, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 25 + 8 * guests) AS exact, min(size), max(size), min(guests), max(guests),
  count(*) FILTER (hex(data[10:13]) = '02000010') AS version
FROM r GROUP BY event;
```

</details>

## 2026-12-26: Add five categories to `SpellCategory`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#23](https://github.com/ACClientLib/ACProtocol/pull/23) and [ACClientLib/ACProtocol#22](https://github.com/ACClientLib/ACProtocol/pull/22).
- **Change:** [`ce0c3cf`](https://github.com/amoeba/ACProtocol/commit/ce0c3cf8590a96f9f1c8d333726142eb6a38f99d), [#30](https://github.com/amoeba/ACProtocol/pull/30)
- **Before:** [`protocol.xml` L5135-L5136](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5135-L5136), [L5165-L5166](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5165-L5166), which the new values go between

Retail servers sent categories that `SpellCategory` didn't have. That didn't show while the category of an `Enchantment` was read from the wrong place, as the entry below explains. With the right place, a reader that refuses unknown values couldn't read these 10,114 updates.

| Value | New name | Updates | Captures | What it is |
|---|---|---|---|---|
| 700 | `HoneyedLifeMead` | 33 | 18 | The category of spell 6170, "Honeyed Life Mead" |
| 701 | `HoneyedManaMead` | 3 | 3 | The category of spell 6171, "Honeyed Mana Mead" |
| 702 | `HoneyedVigorMead` | 3 | 3 | The category of spell 6172, "Honeyed Vigor Mead" |
| 703 | `TwistingWounds` | 0 | 0 | The category of spell 6174, "Twisting Wounds" |
| `0x8000` | `Cooldown` | 10,075 | 954 | The time before an item can be used again |

**The names of 700 to 703 are this fork's own.** No source has names for them. Each is the category of only one spell in the client's data file, so it's named after that spell, like `LifeGiverMhoire` ([L5129](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5129)). With these, `SpellCategory` has every category in that file.

| Source | What it does | Citation |
|---|---|---|
| ACE | Doesn't have 700 to 703. It sends `0x8000` for cooldowns and calls it `SpellCategory_Cooldown`, but it isn't in its enum | [`SpellCategory.cs` L703-L704](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/SpellCategory.cs#L703-L704), [L733-L735](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/SpellCategory.cs#L733-L735), [`EnchantmentManager.cs` L294](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Managers/EnchantmentManager.cs#L294), [L1181](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Managers/EnchantmentManager.cs#L1181) |
| GDLE | Sends `0x8000` for cooldowns too. No names for 700 to 703 found | [`Qualities.cpp` L6666-L6667](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L6666-6667) |
| Chorizite | Doesn't have any of the five, as the old schema that it's generated from | [`protocol.xml` L5181-L5182](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5181-L5182), [L5211-L5212](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5211-L5212) |
| Pcaps | Servers sent all but 703 | Above |

The spells are from the spell table (`0x0E00000E`) in the `client_portal.dat` with the SHA-256 `dc6e500ba22e6b186db7171e3f3345238b6444c85d798adc85e550973b8d12e4`.

**Not proven:** 703 isn't in the captures. It rests on the data file alone.

**Added on 2026-12-27:** the client confirms `Cooldown`: it looks for an enchantment with `0x8000` plus the item's cooldown ID ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L230823-L230832)). The script in [the PR](https://github.com/ACClientLib/ACProtocol/pull/23) shows that 700 to 703 are the only categories in the client's spell table that the schema lacks. GDLE does have a list of categories, which ends at 699. ACE added its list in two parts, [0 to 699](https://github.com/ACEmulator/ACE/commit/e2f21ae48f89b44807bb1e44590fb8990817623b) and [704 to 733](https://github.com/ACEmulator/ACE/commit/f46401248b11b160ba8a00a8d38504dc62a136d4), so the gap is probably an oversight. Its `SpellId` has the four spells with the names used here ([L6179-L6183](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/SpellId.cs#L6179-L6183)).

In the query's output, the bytes of each number are the other way round: `BC02` is 700, and `0080` is `0x8000`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

SELECT hex(data[21:22]) AS category, hex(data[17:18]) AS spell, count(*) AS updates, count(DISTINCT filename) AS captures
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
  AND hex(data[13:16]) = 'C2020000'
  AND hex(data[21:22]) IN ('0080', 'BC02', 'BD02', 'BE02', 'BF02')
GROUP BY ROLLUP (category, spell) ORDER BY category, spell;
```

</details>

## 2026-12-26: Read the category of an `Enchantment` before its equipment set

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#19](https://github.com/ACClientLib/ACProtocol/pull/19).
- **Change:** [`2951b83`](https://github.com/amoeba/ACProtocol/commit/2951b83dd2e8d049c53876b47b6bd551f84d8c06), [#30](https://github.com/amoeba/ACProtocol/pull/30)
- **Before:** [`protocol.xml` L5636-L5637](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5636-L5637)

`Enchantment` had `HasEquipmentSet` and `SpellCategory` the wrong way round. Both are 2 bytes, so the size was right, but the category was always read as 1, and the real category as `HasEquipmentSet`. The equipment set was still read, since retail servers always sent both. This affects `Magic_UpdateEnchantment`, `Magic_UpdateMultipleEnchantments` and the enchantments in `Login_PlayerDescription`.

**Breaking for generated code:** the two fields change places. Their names and types stay the same.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the category first, then whether there's a set | [`Enchantment.cs` L155-L156](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/Enchantment.cs#L155-L156) |
| GDLE | The same, as one number: the category is the lower half, and 1 the upper half | [Written](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L1983), [read](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L1999-2011) |
| Chorizite | **Disagrees:** has the order of the old schema that it's generated from | [`protocol.xml` L5678-L5679](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5678-L5679) |
| Pcaps | In all 273,387 updates, the second number is 1, and the first only depends on the spell, as a category does | Below |

Chorizite only repeats the old schema, so it isn't a second source for that order.

| `Magic_UpdateEnchantment` | |
|---|---|
| Updates | 273,387, in 2,036 captures |
| Second number is 1 | 273,387 |
| Different first numbers | 341 |
| Different spells | 1,749, each always with the same first number |
| With an equipment set | 11,492, from 55 sets |
| Size | 80 bytes, all of them |

The 80 bytes are 16 of header, 60 of the fields up to `StatMod`, and 4 of `EquipmentSet`. So the set is there in all of them, also when it's 0, as the second number says.

The retail client reads them in this order too. `Enchantment::UnPack` takes the category from the lower half, and reads the set if the upper half is 1 or more ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/acqualities/Enchantment.c#L294-L327), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L500226-L500260)).

**Not proven:** no update leaves out the set, so the captures don't show what that looks like. That rests on ACE, GDLE and the client.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

-- each field starts after the 16 bytes of header and the 4 of the spell and its layer
CREATE TEMP TABLE updates AS
  SELECT filename, size, hex(data[17:18]) AS spell, hex(data[21:22]) AS first, hex(data[23:24]) AS second,
    hex(data[77:80]) AS equipment_set
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) = 'C2020000';

SELECT count(*) AS updates, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (second = '0100') AS second_is_1, count(DISTINCT first) AS different_first,
  count(DISTINCT spell) AS spells, count(DISTINCT (spell, first)) AS spells_and_first,
  count(*) FILTER (equipment_set <> '00000000') AS with_set,
  count(DISTINCT equipment_set) FILTER (equipment_set <> '00000000') AS sets
FROM updates;
```

</details>

## 2026-12-26: Make `Character_ServerSaysAttemptFailed` an ordered event

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#25](https://github.com/ACClientLib/ACProtocol/pull/25).
- **Change:** [`6042899`](https://github.com/amoeba/ACProtocol/commit/6042899e09399fd8283d27ca00c659a3a83449d6), [#29](https://github.com/amoeba/ACProtocol/pull/29)
- **Before:** [`protocol.xml` L82](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L82), [L7913-L7916](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7913-L7916). It goes between [L186 and L187](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L186-L187), and before [L7442](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7442)

Servers send `0x00A0` as an event inside `Ordered_GameEvent` (`0xF7B0`), but the schema had it as a message of its own. A reader that follows the schema didn't know the event. It's now in `GameEvent` and the game events, and no longer in `S2CMessage` and the messages. The fields are the same.

Their texts said that it's about giving items. It's for other things too, such as moving, wielding or dropping them, so the texts now say that.

**Breaking for generated code:** `Character_ServerSaysAttemptFailed` moves from the server's messages to the game events. Its name and fields stay the same.

| Source | What it does | Citation |
|---|---|---|
| ACE | Sends it as an event, called `InventoryServerSaveFailed`: the item's ID and a `uint` reason | [`GameEventType.cs` L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L18), [`GameEventInventoryServerSaveFailed.cs` L7-L15](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventInventoryServerSaveFailed.cs#L7-L15) |
| GDLE | Sends it as an event too, with the item's ID and an `int` reason. `PRIVATE_MSG, TRUE` makes it one | [`Player.cpp` L1281-L1288](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1281-1288), [`PacketController.cpp` L1002-L1011](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PacketController.cpp#L1002-1011) |
| Chorizite | **Disagrees:** has it as a message of its own, with the same fields, as the old schema that it's generated from | [`protocol.xml` L87](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L87), [L7959-L7962](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7959-L7962) |
| Pcaps | All 34,422 are events, in 1,263 captures. None is a message of its own. Each has exactly the 8 bytes of these fields | Below |

Chorizite only repeats the old schema, so it isn't a second source for a separate message. The maintainer of this fork decided to follow the other three.

| Sent as | Messages | Captures | Size |
|---|---|---|---|
| Event `0x00A0` in `0xF7B0` | 34,422 | 1,263 | 24 bytes, all of them |
| Message `0x00A0` | 0 | 0 | |

The 24 bytes are 16 of header, up to and including the event's opcode, and 8 of these fields.

The retail client reads the same two fields, in `UIQueueManager::ProcessNetBlobData` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/UIQueueManager.c#L1359-L1375), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394916-L394941)). It uses the same code for events and for messages of their own, so it doesn't show which one servers send.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

SELECT opcode = '0xF7B0'::UINTEGER AS event, count(*) AS messages,
  count(DISTINCT filename) AS captures, min(size), max(size)
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated
  AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'A0000000')
    OR opcode = '0x00A0'::UINTEGER)
GROUP BY event;
```

</details>

## 2026-12-26: Add four reasons to `WeenieError` that servers send when an attempt fails

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#24](https://github.com/ACClientLib/ACProtocol/pull/24).
- **Change:** [`096a6e0`](https://github.com/amoeba/ACProtocol/commit/096a6e03d8f83b7674b3ad226183f3e4c3266582), [#29](https://github.com/amoeba/ACProtocol/pull/29)
- **Before:** [`protocol.xml` L663-L664](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L663-L664), [L675-L676](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L675-L676), [L715-L716](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L715-L716), [L895-L896](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L895-L896), which the new values go between

`Character_ServerSaysAttemptFailed` (`0x00A0`) has a `WeenieError`, but retail servers also send four reasons in it that were only in `WeenieErrorWithString`. They were in 3,718 of the 34,422 events, which a reader that refuses unknown values couldn't read. `WeenieError` now has them too, with the names from `WeenieErrorWithString`.

| Value | Name | Events | Captures | With the same reason in `Communication_WeenieErrorWithString` within a second |
|---|---|---|---|---|
| `0x001E` | `IsTooBusyToAcceptGifts` | 512 | 74 | 512 |
| `0x002B` | `CannotCarryAnymore` | 240 | 33 | 240 |
| `0x03EF` | `IsNotAcceptingGiftsRightNow` | 31 | 23 | 11 |
| `0x04CE` | `AiRefuseItemDuringEmote` | 2,935 | 23 | 2,935 |

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** doesn't have them in `WeenieError`, only in `WeenieErrorWithString`. It doesn't send them in this event | [`WeenieError.cs` L60-L62](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L60-L62), [L104-L106](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L104-L106), [L203-L205](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L203-L205), [L836-L841](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L836-L841), [`WeenieErrorWithString.cs` L19](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L19), [L24](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L24), [L64](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L64), [L134](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieErrorWithString.cs#L134) |
| GDLE | Has one list for both kinds, with all four. The values aren't written out, but follow from their place in the list. It sends `0x03EF` in this event | [`GameEnums.h` L875](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L875), [L888](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L888), [L936](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L936), [L1129](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L1129), [`Monster.cpp` L1595](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Monster.cpp#L1595) |
| Chorizite | **Disagrees:** only has them in `WeenieErrorWithString`, as the old schema that it's generated from | [`protocol.xml` L710-L711](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L710-L711), [L722-L723](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L722-L723), [L762-L763](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L762-L763), [L942-L943](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L942-L943), [`WeenieErrorWithString`](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L566-L590) |
| Pcaps | Retail servers send all four in this event | Above |

ACE and Chorizite don't say what else these values would be in this event. The captures show that servers send them in it, and mostly with the same number in the message that has the text. So the meaning is the same in both.

The other 29 reasons in the captures were already in `WeenieError`.

The retail client knows them in this event as well: it leaves out the general error text for these four, `0x043E`, `0x046A` and `0x04CF`, in `UIQueueManager::ProcessNetBlobData` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/UIQueueManager.c#L1369), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394926-L394935)).

**Not proven:** for 20 of the 31 events with `0x03EF`, no text message came within a second. Its name rests on the other 11 and on GDLE. `0x04CF`, `CannotAcceptStackedItems`, may belong here too, but no capture has it in this event, so it isn't added.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

CREATE TEMP TABLE events AS
  SELECT filename, ts, hex(data[13:16]) AS event, hex(data[17:20]) AS first, hex(data[21:24]) AS second
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('A0000000', '8B020000');

-- the reason is the second field of 0x00A0, and the first of Communication_WeenieErrorWithString
SELECT failed.second AS reason, count(*) AS events, count(DISTINCT filename) AS captures,
  count(*) FILTER (EXISTS (SELECT 1 FROM events AS text
    WHERE text.event = '8B020000' AND text.filename = failed.filename AND text.first = failed.second
      AND text.ts BETWEEN failed.ts - INTERVAL 1 SECOND AND failed.ts + INTERVAL 1 SECOND)) AS with_text
FROM events AS failed WHERE event = 'A0000000' GROUP BY reason ORDER BY reason;
```

</details>

## 2026-12-26: Read the item types of dwelling hooks as 4 bytes

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#29](https://github.com/ACClientLib/ACProtocol/pull/29).
- **Change:** [`04d0e8f`](https://github.com/amoeba/ACProtocol/commit/04d0e8f90a8a9b6b85f45af8691696ea7669f547), [#27](https://github.com/amoeba/ACProtocol/pull/27)
- **Before:** [`protocol.xml` L6193](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6193), [L6327](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6327)

`HookItemTypes` says which types of items a dwelling hook can hold. It was a `HookType` of 2 bytes, but it's an `ItemType` of 4, in both `PublicWeenieDesc` and `OldPublicWeenieDesc`. With 2 bytes, every hook in a house was misread: the field after it, `HookType`, got the other half of the number, and 4 bytes were left over at the end.

**Breaking for generated code:** the type of `HookItemTypes` changes from `HookType` to `ItemType`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes a `uint`, and names its values with `ItemType`. It has no `OldPublicWeenieDesc`: it always sends the new one | [`WorldObject_Networking.cs` L195-L196](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L195-L196), [`PropertyInt.cs` L722-L726](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/Properties/PropertyInt.cs#L722-L726), [`GameEventApproachVendor.cs` L57](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventApproachVendor.cs#L57) |
| GDLE | Reads and writes a `uint32_t` as an `ITEM_TYPE`, and reads the same in the old description | [Read](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L169-170), [written](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L314-315), [old](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/OldPublicWeenieDesc.cpp#L138-139) |
| Chorizite | **Disagrees:** has 2 bytes and `HookType` in both, as the old schema that it's generated from | [`PublicWeenieDesc` L322](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/PublicWeenieDesc.generated.cs#L322), [`OldPublicWeenieDesc` L294](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/OldPublicWeenieDesc.generated.cs#L294) |
| Pcaps | Every hook fits 4 bytes, and none fit 2 | Below |

Chorizite only repeats the old schema, so it isn't a second source for 2 bytes.

The hooks that the query covers, by message:

| Message | Hooks | Fit 4 bytes | Fit 2 bytes |
|---|---|---|---|
| `Item_CreateObject` | 775,841 | 775,841 | 0 |
| `Item_UpdateObject` | 802 | 802 | 0 |

`HookType`, the next field, only makes sense after 4 bytes:

| `HookItemTypes` | `HookType` after 4 bytes | After 2 bytes | Hooks |
|---|---|---|---|
| `0xFFFFFFFF` | `0x1`, floor | `0xFFFF` | 227,680 |
| `0xFFFFFFFF` | `0x2`, wall | `0xFFFF` | 446,286 |
| `0xFFFFFFFF` | `0x4`, ceiling | `0xFFFF` | 68,880 |
| `0xFFFFFFFF` | `0x8`, yard | `0xFFFF` | 28,940 |
| `0xFFFFFFFF` | `0x10`, roof | `0xFFFF` | 4,857 |

Reading every object with asheron-rs gives the same for all 825,347 hooks in `Item_CreateObject` and 849 in `Item_UpdateObject`. With 4 bytes, each is read to the last byte, and written back exactly as it was. No hook has a field after `HookType`, such as `IconOverlay`.

The client's own code agrees. It isn't public. `PublicWeenieDesc::UnPack` has the first of these, and `OldPublicWeenieDesc::UnPack` the second:

```c
if ( v7 & 0x20000000 )
{
  v4->_hook_item_types = *(_DWORD *)*v3;
  *v3 = (char *)*v3 + 4;
}
```

```c
if ( v6 & 0x20000000 )
{
  v4[35].m_buffer = *(AC1Legacy::PSRefBuffer<char> **)*v3;
  *v3 = (char *)*v3 + 4;
}
```

Both classes declare it as `ITEM_TYPE _hook_item_types`. `ItemHolder::CheckHookStatus` compares it to the type of the item that goes on the hook:

```c
v4 = container->pwd._hook_item_types;
// ...
return (v4 & ween_obj->InqType(ween_obj)) != 0;
```

**Not proven:** the captures have no `OldPublicWeenieDesc`, so its size comes from the client and GDLE. They also don't show what the values mean, since all hooks have `0xFFFFFFFF` (everything). That comes from ACE, GDLE and the client.

<details>
<summary>Query</summary>

It covers objects whose `ObjDesc` has no palettes, textures or models: 776,643 of the 826,196 hooks. The others show an item that has some.

```sql
LOAD ac_pcap;
CREATE MACRO u8(h, o) AS ('0x' || substr(h, 2*o+1, 2))::UINTEGER;
CREATE MACRO u16(h, o) AS u8(h, o) + 256 * u8(h, o+1);
CREATE MACRO u32(h, o) AS (u16(h, o) + 65536::UBIGINT * u16(h, o+2))::BIGINT;
CREATE MACRO text_size(h, o) AS 4 * ((2 + u16(h, o) + 3) // 4);
CREATE MACRO packed_size(h, o) AS CASE WHEN u16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE MACRO has(flags, mask) AS (flags & mask::BIGINT) <> 0;
CREATE MACRO how_many(flags, masks) AS len(list_filter(masks, lambda m: has(flags, m)));
-- Objects that look like their model (an ObjDesc without changes) and hold nothing in their hands
CREATE TEMP TABLE object AS
  SELECT h, size, opcode, u32(h, 12) AS physics, 20 AS o
  FROM (SELECT hex(data) AS h, octet_length(data) AS size, opcode
        FROM read_ac_messages('*/*.pcap.zst')
        WHERE problem IS NULL AND NOT repeated AND opcode IN ('0xF745'::UINTEGER, '0xF7DB'::UINTEGER)
          AND hex(data[9:12]) = '11000000')
  WHERE NOT has(u32(h, 12), '0x40');
-- Skip the PhysicsDesc: movement, then fields of a fixed size, then 9 sequences with padding
CREATE TEMP TABLE description AS
  SELECT h, size, opcode, u32(h, d) AS flags, d + 4 + text_size(h, d + 4) AS class
  FROM (SELECT *, o + CASE WHEN has(physics, '0x10000')
            THEN 4 + u32(h, o) + CASE WHEN u32(h, o) > 0 THEN 4 ELSE 0 END ELSE 0 END
          + 32 * how_many(physics, ['0x8000']) + 12 * how_many(physics, ['0x4','0x8','0x10'])
          + 8 * how_many(physics, ['0x20'])
          + 4 * how_many(physics, ['0x20000','0x2','0x800','0x1000','0x1','0x80','0x100','0x200',
              '0x40000','0x2000','0x4000']) + 20 AS d
        FROM object)
  WHERE has(u32(h, d), '0x20000000');
-- Skip the class, icon, type, behavior and padding, and the fields before HookItemTypes
CREATE TEMP TABLE hook AS
  SELECT *, rest + 4 * how_many(flags, ['0x8','0x10','0x20','0x80000','0x80','0x4000','0x8000',
        '0x10000','0x20000','0x40000','0x1000000','0x2000000'])
      + 2 * how_many(flags, ['0x100','0x400','0x800','0x1000','0x2000','0x8000000','0x200000','0x400000'])
      + how_many(flags, ['0x2','0x4','0x200','0x100000','0x800000']) AS o
  FROM (SELECT *, 4 * ((icon + packed_size(h, icon) + 8 + 3) // 4) AS rest
        FROM (SELECT *, class + packed_size(h, class) AS icon FROM description));
-- With these flags, only HookType and padding follow
SELECT opcode = '0xF7DB'::UINTEGER AS update, count(*) AS messages,
  count(*) FILTER (flags IN ('0x3020003A'::BIGINT, '0x3220003A'::BIGINT)) AS known_flags,
  count(*) FILTER (4 * ((o + 4 + 2 + 3) // 4) = size) AS fits_4_bytes,
  count(*) FILTER (4 * ((o + 2 + 2 + 3) // 4) = size) AS fits_2_bytes
FROM hook GROUP BY ALL ORDER BY ALL;
SELECT format('0x{:X}', u32(h, o)) AS hook_item_types, format('0x{:X}', u16(h, o + 4)) AS hook_type,
  format('0x{:X}', u16(h, o + 2)) AS old_hook_type, count(*) AS messages
FROM hook GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-26: Add `AI_TelegraphCast` to `Command`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#39](https://github.com/ACClientLib/ACProtocol/pull/39).
- **Change:** [`3bb0a03`](https://github.com/amoeba/ACProtocol/commit/3bb0a0308f9a01c76887f1e15557cf58d5637ddf), [#26](https://github.com/amoeba/ACProtocol/pull/26)
- **Before:** [`protocol.xml` L2313-L2314](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2313-L2314), where the list ends

Servers send command `0x19B`, which wasn't in the list. It's the last command of the 2015 client, which calls it `AI_TelegraphCast`.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees on the name:** has the value as `WoahDuplicate2`, with the comment "Appears to be the same as Motion_Woah" | [`MotionCommand.cs` L419](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L419) |
| GDLE | Has the value, `0x1000019B`, in its list of command IDs, but no name for it. Its enum ends at `0x19A` | [`Movement.cpp` L690](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L690), [`GameEnums.h` L2438](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2438) |
| Chorizite | Doesn't have it: its list ends at `0x197` | [`protocol.xml` L2359-L2360](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2359-L2360) |
| Pcaps | Sent 86 times, in 82 messages from 15 captures and 6 servers. All 82 are read to their last byte | Below |

The name comes from the retail client. Its table of command names is in the program itself, and the 2015 build has 412 entries, `0` to `0x19B`. The script below prints the ones that this entry and the next two are about, and the ones beside them, with their full IDs:

```
0x49 0x80000049 Magic
0x10E 0x1000010E SkillHealSelf
0x10F 0x1000010F SkillHealOther
0x110 0x10000110 CombatEat
0x111 0x10000111 CombatDrink
0x112 0x09000112 NextMonster
0x113 0x09000113 PreviousMonster
0x114 0x09000114 ClosestMonster
0x115 0x09000115 NextPlayer
0x116 0x09000116 PreviousPlayer
0x117 0x09000117 ClosestPlayer
0x118 0x43000118 SnowAngelState
0x19A 0x1000019A OffhandPunchSlowLow
0x19B 0x1000019B AI_TelegraphCast
```

This is used instead of ACE's name because it's the game's own, and because it fits what sends the command. All 86 are in the list of commands of `Movement_SetObjectMovement`, and only monsters send them. There are 43 of them, of these kinds:

| Monster | Messages |
|---|---|
| A'nekshen Thorn Dancer | 18 |
| Ruuk Ranger | 17 |
| A'nekshen Thorn Reaver | 15 |
| A'nekshen Storm Reaver | 12 |
| A'nekshen Storm Caller | 10 |
| Poisonous Brier Wasp | 5 |
| Oaken Guardian | 3 |
| Zefir Thorn Reaver | 2 |

**Not proven:** the captures don't prove the name. The same monster cast a spell (`CastSpell`) in the 8 seconds after 42 of the 82 messages, but these monsters cast often anyway.

<details>
<summary>Queries, also used by the entry below</summary>

```sql
LOAD ac_pcap;
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
-- Movement type 0 with any field or listed command, and the size its flags call for
CREATE TEMP TABLE motions AS
  SELECT *, substr(h, 9, 8) AS object, substr(h, 15, 1) = '5' AS player,
    ((24 + 2 * bit_count(flags & 43) + 4 * bit_count(flags & 84) + 8 * ((flags >> 7) & 127) + 3) // 4) * 4
      + 4 * (le16(h, 17) & 1) AS expected
  FROM (SELECT filename, ts, size, hex(data) AS h, le32(hex(data[21:24]), 0) AS flags
        FROM read_ac_messages('*/*.pcap.zst')
        WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER AND data[17:17] = '\x00'::BLOB)
  WHERE flags & 16383 > 0;
CREATE TEMP TABLE sent AS
  SELECT 'ForwardCommand' AS field, le16(h, (24 + 2 * (flags & 1))::INT) AS command, * FROM motions WHERE flags & 2 > 0
  UNION ALL
  SELECT 'SidestepCommand', le16(h, (24 + 2 * bit_count(flags & 3))::INT), * FROM motions WHERE flags & 8 > 0
  UNION ALL
  SELECT 'TurnCommand', le16(h, (24 + 2 * bit_count(flags & 11))::INT), * FROM motions WHERE flags & 32 > 0
  UNION ALL
  SELECT 'Commands', le16(h, (24 + 2 * bit_count(flags & 43) + 4 * bit_count(flags & 84) + 8 * i)::INT), * EXCLUDE (i)
  FROM (SELECT *, unnest(range((flags >> 7) & 127)) AS i FROM motions);
SELECT printf('0x%X', command) AS command, field, player, count(*) AS uses,
  count(DISTINCT (filename, ts, h)) AS messages, count(DISTINCT (filename, ts, h)) FILTER (size = expected) AS exact,
  count(DISTINCT filename) AS captures, count(DISTINCT split_part(filename, '/', -2)) AS servers
FROM sent WHERE command BETWEEN 271 AND 279 OR command > 410 GROUP BY ALL ORDER BY ALL;
-- The monsters that send 0x19B, and whether they cast a spell (0xD3) in the next 8 seconds
CREATE TEMP TABLE telegraphs AS SELECT DISTINCT filename, ts, object FROM sent WHERE command = 411;
SELECT count(*) AS messages, count(DISTINCT (split_part(filename, '/', -2), object)) AS monsters, count(*) FILTER (EXISTS (
  FROM sent c WHERE c.command = 211 AND c.field = 'ForwardCommand' AND c.filename = t.filename AND c.object = t.object
    AND c.ts > t.ts AND c.ts <= t.ts + INTERVAL 8 SECOND)) AS then_cast
FROM telegraphs t;
SELECT name, count(DISTINCT (t.filename, t.ts, t.object)) AS messages
FROM telegraphs t
JOIN (SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER
        AND hex(data[5:8]) IN (SELECT object FROM telegraphs)) c
  ON c.filename = t.filename AND substr(c.h, 9, 8) = t.object
JOIN (SELECT unnest(['A''nekshen Thorn Dancer', 'A''nekshen Thorn Reaver', 'A''nekshen Storm Caller',
  'A''nekshen Storm Reaver', 'Zefir Thorn Reaver', 'Ruuk Ranger', 'Poisonous Brier Wasp', 'Oaken Guardian']) AS name) n
  ON contains(c.h, hex(name::BLOB))
GROUP BY name ORDER BY messages DESC;
```

This reads the names from the last retail client, `acclient.exe` with the SHA-256 `bca95bbebed4b9ed1ff09d0da83144e2fc4208f63ad7ada5cb47c3ca207ccba9`. The addresses are only right for that build.

```python
# Prints the client's own name and full ID for commands. Usage: client.py acclient.exe
import struct, sys
exe = open(sys.argv[1], 'rb').read()
u32 = lambda o: struct.unpack_from('<I', exe, o)[0]
pe = u32(0x3c); base = u32(pe + 52); first = pe + 24 + (u32(pe + 20) & 0xffff)
sections = [struct.unpack_from('<4I', exe, first + 40 * i + 8) for i in range(u32(pe + 4) >> 16)]
def offset(address):
    return next(o + address - base - v for _, v, size, o in sections if v <= address - base < v + size)
def text(address):
    o = offset(address); return exe[o:exe.index(b'\0', o)].decode()
names, ids = offset(0x804F48), offset(0x8055B8)
for i in [0x49, *range(0x10E, 0x119), 0x19A, 0x19B]:
    print(f'0x{i:X} 0x{u32(ids + 4 * i):08X} {text(u32(names + 4 * i))}')
```

</details>

## 2026-12-26: Correct the names of `Command` from `0x10F` to `0x117`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#39](https://github.com/ACClientLib/ACProtocol/pull/39).
- **Change:** [`422020d`](https://github.com/amoeba/ACProtocol/commit/422020dee58e1df4c3cb083fad8ae796a24063dd), [#26](https://github.com/amoeba/ACProtocol/pull/26)
- **Before:** [`protocol.xml` L2177-L2182](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2177-L2182)

The client gained three commands at `0x10F` between 2013 and 2015: `SkillHealOther`, `CombatEat` and `CombatDrink`. Everything after them moved up by 3. [An earlier entry](#2026-12-25-correct-the-values-of-command-from-snowangelstate-on) moved the names from `SnowAngelState` on, but left the six before it, so a player who ate in combat was read as `PreviousMonster`. This adds the three commands and moves those six.

| Value | New name | Old name | Full ID in the client | Sent |
|---|---|---|---|---|
| `0x10F` | `SkillHealOther` | `NextMonster` | `0x1000010F` | 101 |
| `0x110` | `CombatEat` | `PreviousMonster` | `0x10000110` | 504 |
| `0x111` | `CombatDrink` | `ClosestMonster` | `0x10000111` | 1,394 |
| `0x112` | `NextMonster` | `NextPlayer` | `0x09000112` | 0 |
| `0x113` | `PreviousMonster` | `PreviousPlayer` | `0x09000113` | 0 |
| `0x114` | `ClosestMonster` | `ClosestPlayer` | `0x09000114` | 0 |
| `0x115` | `NextPlayer` | | `0x09000115` | 0 |
| `0x116` | `PreviousPlayer` | | `0x09000116` | 0 |
| `0x117` | `ClosestPlayer` | | `0x09000117` | 0 |

**Breaking for generated code:** `NextMonster`, `PreviousMonster`, `ClosestMonster`, `NextPlayer`, `PreviousPlayer` and `ClosestPlayer` are each 3 higher. Code that uses them still compiles, but then means another value.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees on `0x110` to `0x114`:** has the old names. It has `SkillHealOther` at `0x10F`, with `NextMonster` commented out, and nothing at `0x115` to `0x117`. Its comments also list `0x1000010f` to `0x10000111` as motions that collide with the old names | [`MotionCommand.cs` L278-L287](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L278-L287) |
| GDLE | **Disagrees on `0x10F` to `0x114`:** its enum has the old names, and `Unk115` to `Unk117`. But its list of full IDs is the same as the client's, so it has `0x10000110` where its enum has `0x9000110` | [`GameEnums.h` L2296-L2306](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2296-2306), [`Movement.cpp` L550-L558](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L550-558) |
| Chorizite | **Disagrees:** has the old names | [`protocol.xml` L2223-L2228](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2223-L2228) |
| Pcaps | Servers sent `0x10F` to `0x111` 1,999 times, only for players. All of those messages are read to their last byte | The query of the entry above |

The new names are the 2015 client's own, as listed in the entry above with their full IDs. The first two digits are the kind of command: `10` is an action that a character plays, and `09` is a command of the interface. That fits the captures, which only have the first three. The old names were commands of the interface, so a server had no reason to send them.

**Not proven:** `0x112` to `0x117` are never sent in the captures, so those names rest on the client alone. For `0x110` and `0x111`, the captures show that they're actions of players, but not which is eating and which is drinking. That also rests on the client.

## 2026-12-26: Rename `Magi` to `Magic` in `Command`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#39](https://github.com/ACClientLib/ACProtocol/pull/39).
- **Change:** [`5f6b29e`](https://github.com/amoeba/ACProtocol/commit/5f6b29ea96fb60ee94e71eb03dee7f13de6dc48c), [#26](https://github.com/amoeba/ACProtocol/pull/26)
- **Before:** [`protocol.xml` L1979](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1979)

Command `0x49` is the stance for casting spells. Its name was missing the last letter. `StanceMode` already has it as `Magic`. The value stays the same.

**Breaking for generated code:** `Command.Magi` is now `Command.Magic`.

| Source | What it does | Citation |
|---|---|---|
| ACE | `Magic` | [`MotionCommand.cs` L80](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L80) |
| GDLE | `Motion_Magic` | [`GameEnums.h` L2098](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2098) |
| Chorizite | **Disagrees:** `Magi`, from its copy of the schema | [`protocol.xml` L2025](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2025) |
| Pcaps | Doesn't apply: names aren't sent | |

The 2015 client also calls it `Magic`, as listed [two entries up](#2026-12-26-add-ai_telegraphcast-to-command).

## 2026-12-26: Add `Overpower` to `AttackConditionsMask`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#32](https://github.com/ACClientLib/ACProtocol/pull/32).
- **Change:** [`8519dcb`](https://github.com/amoeba/ACProtocol/commit/8519dcb1c063ffea968b725170cf87e3ff06d92f), [#25](https://github.com/amoeba/ACProtocol/pull/25)
- **Before:** [`protocol.xml` L2480-L2484](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2480-L2484)

`AttackConditionsMask` had no name for `0x8`, which retail servers set in some `0x01B2` messages. It's now `Overpower`. Nothing else changes.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has `Overpower = 0x8`, and sets it for an attack that overpowers the target | [`AttackConditions.cs` L6-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/AttackConditions.cs#L6-L13), [`DamageEvent.cs` L696-L697](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Entity/DamageEvent.cs#L696-L697) |
| GDLE | Never sets `0x8`, and has no names for the values. It only sets 1, 2 and 4 | [`CombatFormulas.cpp` L580](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L580), [L606](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L606), [L634](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L634), [L678](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/CombatFormulas.cpp#L678) |
| Chorizite | Doesn't have `0x8` either | [`protocol.xml` L2526-L2530](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2526-L2530) |
| Pcaps | 152 of 668,453 `0x01B2` messages have `0x8`, and none has a higher bit. No `0x01B1` message has `0x8` | Below |

| Lowest byte of the conditions in `0x01B2` | Messages | Different attackers |
|---|---|---|
| `00` | 655,866 | 1,648 |
| `01` | 11,822 | 462 |
| `02` | 42 | 13 |
| `04` | 544 | 69 |
| `05` | 13 | 10 |
| `06` | 14 | 8 |
| `08` | 127 | 25 |
| `09` | 2 | 2 |
| `0C` | 23 | 8 |

The entry below has the query that counts the bits in `0x01B1`.

The last retail client agrees with the name. The 2015 build shows "Overpower!" when `0x8` is set, both to the player who hits, in `ClientCombatSystem::HandleAttackerNotificationEvent` ([L408489](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L408489)), and to the player who is hit, in `HandleDefenderNotificationEvent` ([L409777](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L409777)). The 2013 build doesn't have this text, and ignores `0x8` ([L1178-L1182](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/CombatSystem.c#L1178-L1182), [L2446-L2459](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/CombatSystem.c#L2446-L2459)).

**Corrected on 2026-12-26:** this entry said that the client shows nothing for `0x8`. That's only true of the 2013 build, which it was based on.

**Not proven:** the captures show that `0x8` is used, but not what it means. The name rests on ACE and the client.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

SELECT hex(data[size - 7:size - 7]) AS lowest_byte, count(*) AS messages,
  count(DISTINCT hex(data[17:18 + ('0x' || hex(data[18:18]) || hex(data[17:17]))::INT])) AS attackers
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
  AND hex(data[13:16]) = 'B2010000'
GROUP BY lowest_byte ORDER BY lowest_byte;
```

</details>

## 2026-12-26: Make the damage percentage and attack conditions of combat notifications 8 bytes

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#31](https://github.com/ACClientLib/ACProtocol/pull/31).
- **Change:** [`8a4e820`](https://github.com/amoeba/ACProtocol/commit/8a4e8200b3e123f63a9dfe5d77f6d3ee7ddde177), [#25](https://github.com/amoeba/ACProtocol/pull/25)
- **Before:** [`protocol.xml` L2480](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2480), [L7571](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7571), [L7579](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7579)

`Combat_HandleAttackerNotificationEvent` (`0x01B1`) and `Combat_HandleDefenderNotificationEvent` (`0x01B2`) were 8 bytes too short. `DamagePercent` is a `double`, not a `float`, and `AttackConditionsMask` is a `ulong`, not a `uint`. With the old layout, every field after the percentage was read from the wrong place. No other message uses `AttackConditionsMask`.

**Breaking for generated code:** `DamagePercent` and the values of `AttackConditionsMask` now have 64-bit types. No names change.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes `(double)percent` and `(ulong)attackConditions` in both messages | [`GameEventAttackerNotification.cs` L11-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventAttackerNotification.cs#L11-L16), [`GameEventDefenderNotification.cs` L12-L19](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventDefenderNotification.cs#L12-L19) |
| GDLE | Writes a `double` in both messages. The conditions are a `uint64_t` in `0x01B1`. **Disagrees** about `0x01B2`, where they are a `uint32_t` followed by a `uint32_t` 0 with the comment "probably uint32_t align". The bytes are the same | [`Player.cpp` L1205-L1216](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1205-1216), [L1222-L1235](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L1222-1235) |
| Chorizite | Has `double` for the percentage. **Disagrees** about the conditions, which are still a `uint`, so its layout is 4 bytes too short | [`protocol.xml` L2526](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2526), [L7610-L7626](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7610-L7626) |
| Pcaps | The new layout uses exactly all the bytes of all 1,633,018 messages, and the old one fits none | Below |

| Message | Messages | Fit the old layout | Fit the new layout | Percentage from 0 to 1 | Damage / percentage is a whole number | No damage | Upper half of the conditions isn't 0 |
|---|---|---|---|---|---|---|---|
| `0x01B1` | 964,565 | 0 | 964,565 | 964,565 | 964,304 | 261 | 0 |
| `0x01B2` | 668,453 | 0 | 668,453 | 668,453 | 630,582 | 37,871 | 0 |

The damage divided by the percentage is the health of whoever was hit, so it should be a whole number. Read as a `double`, it is one in every message that has damage. For example, this is an `0x01B1` after the name:

```
01000000          type of damage: slashing
9DEEE0884E74A13F  percentage: 0.0340904..., which is 1786 / 52390
FA060000          damage: 1786
01000000          critical hit
0400000000000000  conditions: SneakAttack
```

Alignment doesn't explain the last 4 bytes. The text at the start is padded to 4 bytes, so every field after it already ends on a multiple of 4.

The retail client reads the percentage as 8 bytes too. For the conditions, it reads only the first 4 of the 8 bytes and ignores the rest. Both builds do this, in `UIQueueManager::ProcessNetBlobData` ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/UIQueueManager.c#L1126-L1180), [2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L394701-L394758)). The functions that it then calls do take 64 bits ([attacker](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/CombatSystem.c#L1059), [defender](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient-src/src/AC/accui_misc/CombatSystem.c#L2207), both 2013), but they get the 4 bytes, extended to 8.

**Corrected on 2026-12-26:** this entry said that the client supports 64-bit conditions. It took that from the handlers, not from the code that reads the message.

**Not proven:** the captures prove that the conditions take up 8 bytes. But the upper half is always 0, so they can't tell a `ulong` from a `uint` and 4 empty bytes, and neither can the client. That rests on ACE and GDLE's `0x01B1`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;

-- a little-endian double or uint of a blob, counted from 1
CREATE MACRO f64(d, i) AS unhex(
  hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) ||
  hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::BIT::DOUBLE;
CREATE MACRO u32(d, i) AS
  ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;

WITH events AS (
  SELECT data, size,
    hex(data[14:14]) || hex(data[13:13]) AS event,
    -- the type of damage comes after the text: its length, its bytes and the padding
    17 + (('0x' || hex(data[18:18]) || hex(data[17:17]))::INT + 2 + 3) // 4 * 4 AS start
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
    AND hex(data[13:16]) IN ('B1010000', 'B2010000')
), parts AS (
  SELECT event,
    size - start + 1 AS rest,
    CASE event WHEN '01B1' THEN 20 ELSE 24 END AS old_layout,
    CASE event WHEN '01B1' THEN 28 ELSE 32 END AS new_layout,
    f64(data, start + 4) AS percent,
    u32(data, start + 12) AS damage,
    u32(data, size - 7) AS conditions,
    u32(data, size - 3) AS upper_half
  FROM events
)
SELECT event, count(*) AS messages,
  count(*) FILTER (rest = old_layout) AS fit_old,
  count(*) FILTER (rest = new_layout) AS fit_new,
  count(*) FILTER (percent BETWEEN 0 AND 1) AS from_0_to_1,
  min(percent) AS lowest, max(percent) AS highest,
  -- the damage divided by the percentage is the target's health, a whole number
  count(*) FILTER (percent > 0 AND abs(damage / percent - round(damage / percent)) < 0.001) AS whole_health,
  count(*) FILTER (damage = 0 OR percent = 0) AS no_damage,
  count(*) FILTER (conditions & 8 = 8) AS bit_8,
  count(*) FILTER (conditions > 15) AS other_bits,
  count(*) FILTER (upper_half <> 0) AS upper_half_used
FROM parts GROUP BY event ORDER BY event;
```

</details>

## 2026-12-26: Say that the packed icon IDs of objects have a known type

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#36](https://github.com/ACClientLib/ACProtocol/pull/36).
- **Change:** [`0476eab`](https://github.com/amoeba/ACProtocol/commit/0476eab72f8ae80c810a3a089626c543abac6048), [#24](https://github.com/amoeba/ACProtocol/pull/24)
- **Before:** [`protocol.xml` L6101](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6101), [L6202](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6202), [L6207](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6207)

`Icon`, `IconOverlay` and `IconUnderlay` in `PublicWeenieDesc` now have `param="0x06000000"`, as palettes, textures and parts have theirs. Retail servers pack the ID of a known type in 2 bytes up to `0x3FFF`, but a class ID up to `0x7FFF`. Without `param`, a generator can't tell which limit to use when it writes. Reading and the values don't change: both sizes are read the same way.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees** about the limit. It takes the type off all three, but then packs them like class IDs, in 2 bytes up to `0x7FFF` | [`Icon`](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L81), [`IconOverlay`](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L205), [`IconUnderlay`](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L208), [`Extensions.cs` L23-L43](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Extensions.cs#L23-L43) |
| GDLE | Packs all three as IDs of the type `0x06000000`, in 2 bytes up to `0x3FFF`. Class IDs get 2 bytes up to `0x7FFF` | [`Icon`](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L223), [`IconOverlay`](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L324), [`IconUnderlay`](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L327), [`BinaryWriter.h` L81-L113](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Support/BinaryWriter.h#L81-113) |
| Chorizite | Has no `param`, like the old schema. It reads both sizes, but writes all three unpacked, so it has no limit | [`Icon`](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/PublicWeenieDesc.generated.cs#L230), [`IconOverlay`](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/PublicWeenieDesc.generated.cs#L331), [`IconUnderlay`](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/PublicWeenieDesc.generated.cs#L334), [written](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/PublicWeenieDesc.generated.cs#L360) |
| Pcaps | No icon above `0x3FFF` takes 2 bytes, but class IDs do up to `0x7A49` | Below |

ACE is an emulator, and retail servers don't do what it does. These are the first items of all the shops that were opened:

| Field | Bytes | Items | Lowest | Highest |
|---|---|---|---|---|
| `WeenieClassId` | 2 | 8,118 | `0x23` | `0x7A49` |
| `WeenieClassId` | 4 | 1,886 | `0x84E8` | `0xCE3C` |
| `Icon` | 2 | 7,277 | `0xFCF` | `0x32F1` |
| `Icon` | 4 | 2,727 | `0x4A61` | `0x754A` |
| `IconOverlay` | 2 | 1,626 | `0x1F64` | `0x2CB0` |
| `IconOverlay` | 4 | 151 | `0x68FB` | `0x742D` |
| `IconUnderlay` | 4 | 166 | `0x5B0C` | `0x7420` |

Reading every object description in the captures with asheron-rs gives the same rule, without exceptions. There, underlays also take 2 bytes, up to `0x335C`.

The client's own code has the exact limits. It isn't public. `PublicWeenieDesc::Pack` calls `Pack_AsDataIDOfKnownType` with `0x6000000` for all three icons, which has:

```c
v5 = v4 - i_FirstID;
if ( v5 > 0x3FFF )
```

It calls `Pack_AsWClassIDCompressed` for the class ID, which has:

```c
if ( i_toPack.id > 0x7FFF )
```

**Not changed:** the icons in `OldPublicWeenieDesc`. No capture has one, and the client doesn't unpack them: it reads 2 bytes and adds the type, as [GDLE does](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/OldPublicWeenieDesc.cpp#L73-74).

**Not proven:** the exact limit for icons from captures alone, since none has an icon from `0x3789` to `0x4A3F`. Parts, which are packed by the same function, narrow it down: `0x3FD8` takes 2 bytes, and `0x4001` takes 4.

The query counts `HookItemTypes` as 4 bytes, which is what [ACE](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L195-L196) and [GDLE](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L314-315) write. The schema's 2 bytes are a separate mistake. It doesn't affect these numbers, since none of these items have the field.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO u8(h, o) AS ('0x' || substr(h, 2*o+1, 2))::UINTEGER;
CREATE MACRO u16(h, o) AS u8(h, o) + 256 * u8(h, o+1);
CREATE MACRO u32(h, o) AS u16(h, o) + 65536::UBIGINT * u16(h, o+2);
-- The size of a string with its padding, and of a packed number, and the number's value
CREATE MACRO text_size(h, o) AS 4 * ((2 + u16(h, o) + 3) // 4);
CREATE MACRO packed_size(h, o) AS CASE WHEN u16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE MACRO packed(h, o) AS CASE WHEN u16(h, o) >= 32768
  THEN (u16(h, o) - 32768) * 65536::UBIGINT + u16(h, o+2) ELSE u16(h, o) END;
CREATE MACRO has(flags, mask) AS (flags & mask::UBIGINT) <> 0;
-- The first item of each shop, if it has a PublicWeenieDesc: amount, ID, then flags and name
CREATE TEMP TABLE item AS
  SELECT h, o + 8 AS o, u32(h, o + 8) AS flags, o + 12 + text_size(h, o + 12) AS class
  FROM (SELECT hex(data) AS h, 52 + text_size(hex(data), 52) + 4 AS o
        FROM read_ac_messages('*/*.pcap.zst')
        WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER
          AND hex(data[13:16]) = '62000000')
  WHERE u32(h, o - 4) > 0 AND u8(h, o + 3) = 255;
-- After the class and icon: type, behavior, padding, and more flags if the behavior says so
CREATE TEMP TABLE more AS
  SELECT *, 4 * ((icon + packed_size(h, icon) + 8 + 3) // 4) AS rest,
    has(u32(h, icon + packed_size(h, icon) + 4), '0x04000000') AS has_flags2
  FROM (SELECT *, class + packed_size(h, class) AS icon FROM item);
-- Then the optional fields. The overlay comes after all of these, then the underlay
-- HookItemTypes (0x20000000) counts as 4 bytes, as servers send it. The schema has 2
CREATE TEMP TABLE overlay AS
  SELECT *, CASE WHEN has_flags2 THEN u32(h, rest) ELSE 0 END AS flags2,
    p + CASE WHEN has(flags, '0x1') THEN text_size(h, p) ELSE 0 END
      + 1 * len(list_filter(['0x2','0x4','0x200','0x100000','0x800000'], lambda m: has(flags, m)))
      + 2 * len(list_filter(['0x100','0x400','0x800','0x1000','0x2000','0x8000000','0x200000',
          '0x400000','0x10000000'], lambda m: has(flags, m)))
      + 4 * len(list_filter(['0x8','0x10','0x20','0x80000','0x80','0x4000','0x8000','0x10000',
          '0x20000','0x40000','0x1000000','0x2000000','0x20000000','0x40'], lambda m: has(flags, m)))
      AS overlay
  FROM (SELECT *, rest + CASE WHEN has_flags2 THEN 4 ELSE 0 END AS p FROM more)
  WHERE NOT has(flags, '0x04000000');
CREATE TEMP TABLE number AS
  SELECT 'WeenieClassId' AS field, packed_size(h, class) AS bytes, packed(h, class) AS value FROM item
  UNION ALL SELECT 'Icon', packed_size(h, icon), packed(h, icon) FROM more
  UNION ALL SELECT 'IconOverlay', packed_size(h, overlay), packed(h, overlay)
    FROM overlay WHERE has(flags, '0x40000000')
  UNION ALL SELECT 'IconUnderlay', packed_size(h, o2), packed(h, o2)
    FROM (SELECT *, overlay + CASE WHEN has(flags, '0x40000000') THEN packed_size(h, overlay) ELSE 0 END AS o2
          FROM overlay WHERE has(flags2, '0x1'));
SELECT field, bytes, count(*) AS items, format('0x{:X}', min(value)) AS lowest,
  format('0x{:X}', max(value)) AS highest
FROM number GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-26: Swap the names of `Writing_BookAddPage` and `Writing_BookData`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#37](https://github.com/ACClientLib/ACProtocol/pull/37).
- **Change:** [`38692f5`](https://github.com/amoeba/ACProtocol/commit/38692f5edd6b10d9e15171a41d5cc2dc05cb8467), [#23](https://github.com/amoeba/ACProtocol/pull/23)
- **Before:** [`protocol.xml` L332-L334](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L332-L334), [L7072](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7072), [L7080](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7080)

The names of two actions about books were the wrong way round. `0x00AC` adds a page and `0x00AA` asks for the whole book again, which is what their descriptions already said. Only the names change: each number keeps its description and its field.

**Breaking for generated code:** `Writing_BookAddPage` is now `0x00AC` instead of `0x00AA`, and `Writing_BookData` is now `0x00AA` instead of `0x00AC`. Code that uses the old names still compiles, as both have the same field, but then means the other action.

| Source | What it does | Citation |
|---|---|---|
| ACE | `0x00AA` is `BookData`, and `0x00AC` is `BookAddPage`, which it answers with `BookAddPageResponse` | [`GameActionType.cs` L60-L62](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/GameActionType.cs#L60-L62), [`GameActionBookAddPage.cs` L7-L14](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionBookAddPage.cs#L7-L14), [`Player_Book.cs` L79-L89](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Player_Book.cs#L79-L89) |
| GDLE | **Disagrees:** has the old names. It ignores both actions, so nothing there depends on which is which. Its comment on `BOOK_DATA` (`0x00AC`), "Request update to book data", doesn't fit the captures | [`GameEnums.h` L4126-L4128](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L4126-4128), [`ClientEvents.cpp` L2962-L2976](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2962-2976) |
| Chorizite | **Disagrees:** has the old names, with the same descriptions as the old schema | [`protocol.xml` L337-L339](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L337-L339), [L7114](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7114), [L7122](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7122) |
| Pcaps | All 28 `0x00AC` actions were followed by `Writing_BookAddPageResponse` (`0x00B6`) for the same book within 5 seconds. `0x00AA` is in no capture | Below |

| Message | Messages | Captures | Size | With the other one for the same book within 5 seconds |
|---|---|---|---|---|
| `0x00AC` (action) | 28 | 20 | 16 bytes, all of them | 28 |
| `0x00B6` (event) | 28 | 20 | 28 bytes, all of them | 28 |
| `0x00AA` (action) | 0 | 0 | | |

The retail client agrees. In `CM_Writing.cpp` of its decompiled code, `Event_BookAddPage` sends 172 (`0xAC`) and `Event_BookData` sends 170 (`0xAA`):

```cpp
bool __cdecl CM_Writing::Event_BookAddPage(unsigned int i_objectID)
  *(_DWORD *)buf = 172;

bool __cdecl CM_Writing::Event_BookData(unsigned int i_objectID)
  *(_DWORD *)buf = 170;
```

**Not proven:** no capture has `0x00AA`, so its name rests on ACE and the client.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE TEMP TABLE books AS
  SELECT filename, ts, size, opcode = '0xF7B0'::UINTEGER AS answer,
    CASE WHEN answer THEN 'B6' ELSE hex(data[9:9]) END AS kind,
    CASE WHEN answer THEN hex(data[17:20]) ELSE hex(data[13:16]) END AS book
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'B6000000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) IN ('AA000000', 'AC000000')));
SELECT kind, count(*) AS messages, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (EXISTS (SELECT 1 FROM books o WHERE o.answer <> b.answer
    AND o.filename = b.filename AND o.book = b.book
    AND CASE WHEN b.answer THEN b.ts - o.ts ELSE o.ts - b.ts END
      BETWEEN INTERVAL 0 SECOND AND INTERVAL 5 SECOND)) AS paired
FROM books b GROUP BY kind ORDER BY kind;
```

</details>

## 2026-12-26: Make the stamp of a trade a `double`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#38](https://github.com/ACClientLib/ACProtocol/pull/38).
- **Change:** [`f9132d7`](https://github.com/amoeba/ACProtocol/commit/f9132d74d79d50d9fb3eda363acf2b8f66c99895), [#22](https://github.com/amoeba/ACProtocol/pull/22)
- **Before:** [`protocol.xml` L6343](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6343), [L7618](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7618)

The stamp says which trade a message is about: the server sends it in `Trade_RegisterTrade`, and the client sends it back when a player accepts. It's a time in seconds, but the schema had it as a `long` in the event and as a `ulong` called `Sequence` in `Trade`. Both are now a `double` called `Stamp`.

**Breaking for generated code:** `Trade.Sequence` is now `Trade.Stamp`, and both fields have a new type.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads a `double` called `tradeStamp`. It always sends 0, whose bytes are the same for all three types | [`GameActionAcceptTrade.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionAcceptTrade.cs#L12), [`GameEventRegisterTrade.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventRegisterTrade.cs#L12) |
| GDLE | Sends its current time as a `double` | [`TradeManager.cpp` L15-L21](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L15-21) |
| Chorizite | **Disagrees:** has the old types | [`protocol.xml` L6385](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6385), [L7660](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7660) |
| Pcaps | As a `double`, the stamp goes up by 0.999 to 1.000 for each second, on all 9 servers | Below |

In all retail captures, the 503 stamps are between 393,137,154 and 671,899,546 as a `double`, which is 12.5 to 21.3 years in seconds. As a `long`, they're all around 4,737,000,000,000,000,000. These are the five trades of one capture, with how much each value went up:

| Seconds since the last one, by the capture's clock | As a `double` | Went up by | As a `long` | Went up by |
|---|---|---|---|---|
| | 535959209.247 | | 4737771512159751696 | |
| 277.160 | 535959486.420 | 277.172 | 4737771516809933340 | 4650181644 |
| 23.922 | 535959510.342 | 23.923 | 4737771517211288236 | 401354896 |
| 8.250 | 535959518.623 | 8.281 | 4737771517350214970 | 138926734 |
| 104.534 | 535959623.108 | 104.485 | 4737771519103175221 | 1752960251 |

So only the `double` counts seconds.

On each server:

| Server | `Trade_RegisterTrade` messages | Increase per second |
|---|---|---|
| Darktide | 18 | 0.999715 |
| Frostfell | 136 | 0.999091 |
| Harvestgain | 120 | 0.999133 |
| Leafcull | 28 | 0.999557 |
| Morningthaw | 32 | 0.999456 |
| Solclaim | 40 | 0.999462 |
| Thistledown | 17 | 0.999512 |
| Verdantine | 103 | 0.999806 |
| WintersEbb | 9 | 0.999494 |

327 of the 335 `Trade_AcceptTrade` messages have the stamp of the last `Trade_RegisterTrade`. Of the other 8, 6 have -1, which the client sends when its window doesn't show the same number of items as its lists have, and 2 are from captures that started in the middle of a trade.

The client's source isn't public, so this is from a decompiled copy. It has a `long double`, which is 8 bytes there. From `CM_Trade::DispatchUI_Recv_RegisterTrade` (`CM_Trade.cpp`), and the `Trade` struct (`Trade.cpp`):

```cpp
               *(long double *)((char *)buf + 12));
```

```cpp
  long double _stamp;
```

The -1 is what the constructor `Trade::Trade` (`Trade.cpp`) sets, and it's called an invalid time (`global_vars.h`):

```cpp
  HIDWORD(this->_stamp) = HIDWORD(INVALID_TIME_108);
  LODWORD(this->_stamp) = LODWORD(INVALID_TIME_108);
```

```cpp
const long double INVALID_TIME_108 = -1.0;
```

`gmSecureTradeUI::AcceptTheTrade` (`gmSecureTradeUI.cpp`) calls `NotifyServerThatTradeIsOutOfSync` if the window doesn't have the same number of items as the lists. That sends a new `Trade` (`ClientTradeSystem.cpp`):

```cpp
  Trade::Trade(&v2);
  CM_Trade::Event_AcceptTrade(v1);
```

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO u64(d, i) AS ('0x' || hex(d[i+7:i+7]) || hex(d[i+6:i+6]) || hex(d[i+5:i+5]) || hex(d[i+4:i+4]) || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UBIGINT;
-- The value of a double from its bits.
CREATE MACRO f64(b) AS (1 + (b % 4503599627370496) / 4503599627370496.0::DOUBLE) * pow(2, (b // 4503599627370496) - 1023);
CREATE TEMP TABLE m AS
  SELECT filename, ts, opcode = '0xF7B0'::UINTEGER AS registers,
    CASE WHEN registers THEN u64(data, 25) ELSE u64(data, 17) END AS stamp
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'FD010000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'FA010000'));
SELECT min(f64(stamp)), max(f64(stamp)), count(*) FROM m WHERE registers;
-- The trades of one capture, one after another, with both types.
SELECT round(epoch(ts) - epoch(lag(ts) OVER w), 3) AS seconds,
  round(f64(stamp), 3) AS as_double, round(f64(stamp) - lag(f64(stamp)) OVER w, 3) AS double_diff,
  stamp AS as_long, stamp::HUGEINT - lag(stamp) OVER w AS long_diff
FROM m WHERE registers AND filename = (
  SELECT filename FROM m WHERE registers GROUP BY 1 HAVING count(*) BETWEEN 4 AND 6 ORDER BY 1 LIMIT 1
) WINDOW w AS (ORDER BY ts);
-- How much the stamps go up in each second, on each server.
SELECT split_part(filename, '/', -2) AS server, count(*) AS trades,
  round(regr_slope(f64(stamp), epoch(ts)), 6) AS per_second
FROM m WHERE registers GROUP BY ALL ORDER BY server;
WITH last AS (
  SELECT *, last_value(CASE WHEN registers THEN stamp END IGNORE NULLS) OVER (PARTITION BY filename ORDER BY ts) AS registered FROM m
)
SELECT count(*) AS accepts, count(registered) AS after_register, count(*) FILTER (stamp = registered) AS same_stamp,
  count(*) FILTER (stamp = 13830554455654793216) AS minus_one
FROM last WHERE NOT registers;
```

</details>

## 2026-12-26: Add the lists of items to `Trade`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#45](https://github.com/ACClientLib/ACProtocol/pull/45).
- **Change:** [`d6b2923`](https://github.com/amoeba/ACProtocol/commit/d6b292300b324bb279275d6a044165bcb144b070), [#21](https://github.com/amoeba/ACProtocol/pull/21)
- **Before:** [`protocol.xml` L6341-L6348](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6341-L6348)

`Trade`, which the client sends when a player accepts, ends with two lists: what the player offers, and what the other player offers. The schema didn't have them, so a server couldn't check that both players agree on the same items.

| Source | What it does | Citation |
|---|---|---|
| ACE | Doesn't read them. It reads the fields before them and ignores the rest | [`GameActionAcceptTrade.cs` L11-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionAcceptTrade.cs#L11-L18) |
| GDLE | Doesn't read any of `Trade` | [`ClientEvents.cpp` L3310-L3318](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3310-3318) |
| Chorizite | **Disagrees:** doesn't have them, like the old schema | [`protocol.xml` L6383-L6390](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6383-L6390) |
| Pcaps | All 335 messages fit exactly with the lists, and none without | Below |

| Messages | Captures | Fit with the lists | Fit without | Most items offered | Most items asked for |
|---|---|---|---|---|---|
| 335 | 109 | 335 | 0 | 48 | 48 |

The size is 12 bytes of header, 28 bytes of fields, and for each list 4 bytes for its length and 8 for each item.

The decompiled client writes both lists at the end. From `Trade::Pack`:

```cpp
    *v9 = v3->_p_accepted;
    *addr = (char *)*addr + 4;
    v3->_self_list.Pack((PackObj *)v3 + 1, addr, size);
    v3->_partner_list.Pack((PackObj *)v3 + 5, addr, size);
```

Both are `PackableList<ContentProfile>` in its `Trade` struct.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO u32(d, i) AS ('0x' || hex(d[i+3:i+3]) || hex(d[i+2:i+2]) || hex(d[i+1:i+1]) || hex(d[i:i]))::UINTEGER::INTEGER;
WITH accepts AS (
  SELECT filename, size, data, u32(data, 41) AS offered
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'FA010000'
), lists AS (
  SELECT *, u32(data, 45 + 8 * offered) AS asked FROM accepts
)
SELECT count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 48 + 8 * offered + 8 * asked) AS fits_with_lists,
  count(*) FILTER (size = 40) AS fits_without,
  max(offered) AS most_offered, max(asked) AS most_asked
FROM lists;
```

</details>

## 2026-12-26: Add `Slot` to the `Trade_AddToTrade` event

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#44](https://github.com/ACClientLib/ACProtocol/pull/44).
- **Change:** [`b66aea3`](https://github.com/amoeba/ACProtocol/commit/b66aea3c1ad9b51b82bbf32c3b604d148e3c3508), [#20](https://github.com/amoeba/ACProtocol/pull/20)
- **Before:** [`protocol.xml` L7626-L7629](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7626-L7629)

The event had the item and the side of the window, but not the slot that the item goes in, which is the last 4 bytes. A server that writes the old layout sends a message that's too short. Its description also said that it removes an item, and was copied from `Trade_RemoveFromTrade`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes a third `uint`, always 0, with the comment "location / slot" | [`GameEventAddToTrade.cs` L10-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventAddToTrade.cs#L10-L12) |
| GDLE | Writes a third `uint32_t`, always 0 | [`TradeManager.cpp` L95-L106](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L95-106) |
| Chorizite | **Disagrees:** doesn't have it, like the old schema | [`protocol.xml` L7668-L7671](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7668-L7671) |
| Pcaps | All 16,153 messages have the 4 bytes | Below |

| Size | Side | Slot | Messages | Captures |
|---|---|---|---|---|
| 28 | 2 | 0 | 14,163 | 101 |
| 28 | 1 | 0 | 1,990 | 135 |

The size is 16 bytes of header, then the item, the side and the slot. The old layout has 24 bytes, so no message fits it.

The decompiled client reads three values, and calls the last one `loc`. From `CM_Trade::DispatchUI_Recv_AddToTrade`:

```cpp
    result = ClientTradeSystem::Handle_Trade__Recv_AddToTrade(
               v2,
               *((_DWORD *)buf + 1),
               *((_DWORD *)buf + 2),
               *((_DWORD *)buf + 3));
```

**Not proven:** a slot other than 0. No capture has one.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SELECT size, hex(data[21:24]) AS side, hex(data[25:28]) AS slot,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '00020000'
GROUP BY ALL ORDER BY messages DESC;
```

</details>

## 2026-12-26: Add `Writing_BookModifyPageResponse`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#43](https://github.com/ACClientLib/ACProtocol/pull/43).
- **Change:** [`ff4d2b1`](https://github.com/amoeba/ACProtocol/commit/ff4d2b1bd225ba5dae5505bfcd52d9581dc5ea07), [#18](https://github.com/amoeba/ACProtocol/pull/18)
- **Before:** [`protocol.xml` L189-L190](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L189-L190) and [L7456](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7456), which it goes before

Servers answer each edited page (`Writing_BookModifyPage`, action `0x00AB`) with event `0x00B5`, which the schema didn't have. It has the book, the page and whether it worked, like the answers to adding and deleting a page (`0x00B6` and `0x00B7`).

| Source | What it does | Citation |
|---|---|---|
| ACE | Sends it after each edit, with these fields | [`GameEventType.cs` L22](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/GameEventType.cs#L22), [`GameEventBookModifyPageResponse.cs` L7-L13](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventBookModifyPageResponse.cs#L7-L13), [`Player_Book.cs` L99](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Player_Book.cs#L99) |
| GDLE | Doesn't have it: it ignores edits, so it never answers them | [`ClientEvents.cpp` L2967-L2971](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L2967-2971) |
| Chorizite | Doesn't have it, like the old schema | [`protocol.xml` L194-L195](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L194-L195) |
| Pcaps | 246 retail messages in 40 captures, one for each of the 246 edits, always with the same book and page. All are 12 bytes after the event's opcode, and all say that it worked | Below |

| Answers | Captures | Size | Success = 1 | Edits | Answers to the same book and page as an edit in the 30 seconds before |
|---|---|---|---|---|---|
| 246 | 40 | 28 bytes, all of them | 246 | 246 | 246 |

The 28 bytes are 16 of header, up to and including the event's opcode, and 12 of these fields.

**Not proven:** the name is ACE's. The captures never have a failed edit, so they don't show what servers sent for one. The retail client's `UIQueueManager.cpp` has no case for this event; it goes from `case 0xB4u:` straight to `case 0xB6u:`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE TEMP TABLE pages AS
  SELECT filename, ts, size, opcode = '0xF7B0'::UINTEGER AS answer,
    CASE WHEN answer THEN hex(data[17:24]) ELSE hex(data[13:20]) END AS book_and_page,
    hex(data[25:28]) AS success
  FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated
    AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'B5000000')
      OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = 'AB000000'));
SELECT count(*) AS answers, count(DISTINCT filename) AS captures, min(size), max(size),
  count(*) FILTER (success = '01000000') AS success,
  (SELECT count(*) FROM pages WHERE NOT answer) AS edits,
  count(*) FILTER (EXISTS (SELECT 1 FROM pages e WHERE NOT e.answer AND e.filename = p.filename
    AND e.book_and_page = p.book_and_page AND e.ts BETWEEN p.ts - INTERVAL 30 SECOND AND p.ts)) AS after_that_edit
FROM pages p WHERE answer;
```

</details>

## 2026-12-25: Use `CombatUse` for how items are used in combat

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#42](https://github.com/ACClientLib/ACProtocol/pull/42).
- **Change:** [`e3a9dcd`](https://github.com/amoeba/ACProtocol/commit/e3a9dcde0230d732817aa06606a6377e6f5c50a2), [#17](https://github.com/amoeba/ACProtocol/pull/17)
- **Before:** [`protocol.xml` L6139](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6139), [L6270](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6270)

The field `CombatUse` in `PublicWeenieDesc` and `OldPublicWeenieDesc` had the type `WieldType`, which has no 3 or 5 and calls a shield `Clothing`. Ammunition and two-handed weapons couldn't be read by strict readers. The schema already had an enum called `CombatUse` with the right values, for the object property, so the fields now use that.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes `CombatUse`: 1 is melee, 2 missile, 3 ammo, 4 shield and 5 two-handed | [`CombatUse.cs`](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/CombatUse.cs#L3-L11), [`WorldObject_Networking.cs` L116-L117](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/WorldObject_Networking.cs#L116-L117) |
| GDLE | Reads and writes `COMBAT_USE`, which has the same 5 values and `OFFHAND` as 6 | [`GameEnums.h` L1742-L1752](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L1742-1752), [`PublicWeenieDesc.cpp` L113](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L113), [L259](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/PublicWeenieDesc.cpp#L259) |
| Chorizite | **Disagrees:** reads the field as `WieldType`, from its own copy of the schema. It also has `CombatUse` with ACE's values | [`protocol.xml` L6181](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6181), [L5245-L5252](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5245-L5252) |
| Pcaps | Each value goes with exactly one kind of slot | Below |

These are the values in `Item_CreateObject`, and the slots that the same messages say the item fits in. The names of the slots are from ACE's [`EquipMask.cs`](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EquipMask.cs#L32-L37).

| Value | Name | Slot | Messages | Captures |
|---|---|---|---|---|
| 1 | `Melee` | `0x100000`, melee weapon | 157,781 | 2,725 |
| 2 | `Missile` | `0x400000`, missile weapon | 221,407 | 1,854 |
| 3 | `Ammo` | `0x800000`, ammunition | 103 | 43 |
| 4 | `Shield` | `0x200000`, shield | 19,110 | 1,215 |
| 5 | `TwoHanded` | `0x2000000`, two-handed | 1,792 | 382 |

To keep the query simple, it leaves out objects with changed palettes, textures or models, and those with a plural name, movement or children.

**Not proven:** `OldPublicWeenieDesc`. The query only covers `PublicWeenieDesc`, and ACE doesn't have the old one. GDLE reads both as [`COMBAT_USE`](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/OldPublicWeenieDesc.cpp#L98).

**Left as is:** nothing uses `WieldType` anymore. GDLE's `OFFHAND` isn't in `CombatUse`. The query didn't find it either.

**Breaking for generated code:** the type of the two fields changes.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO le16(h, o) AS ('0x' || substr(h, (o*2+3)::INT, 2) || substr(h, (o*2+1)::INT, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE MACRO align4(o) AS (o + 3) // 4 * 4;
-- The size of a packed number: 2 bytes, or 4 if the top bit is set
CREATE MACRO packed(h, o) AS CASE WHEN le16(h, o) >= 32768 THEN 4 ELSE 2 END;
CREATE TEMP TABLE objects AS
  SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF745'::UINTEGER
    AND data[9:12] = '\x11\x00\x00\x00'::BLOB  -- no palettes, textures or models
    AND le32(hex(data[13:16]), 0) & 65600 = 0; -- no movement or children
CREATE TEMP TABLE headers AS
  SELECT filename, h, align4(20 + 4 * bit_count(f & 424835) + 32 * ((f >> 15) & 1)
    + 8 * ((f >> 5) & 1) + 12 * bit_count(f & 28) + 18) AS o
  FROM (SELECT *, le32(h, 12) AS f FROM objects);
CREATE TEMP TABLE names AS
  SELECT *, le32(h, o) AS header, align4(o + 6 + le16(h, o + 4)) AS n FROM headers;
CREATE TEMP TABLE behaviors AS
  SELECT *, n + packed(h, n) + packed(h, n + packed(h, n)) + 4 AS b FROM names
  WHERE (header & 512) > 0 AND (header & 1) = 0;
CREATE TEMP TABLE uses AS
  SELECT *, align4(b + 4) + 4 * ((le32(h, b) >> 26) & 1) + bit_count(header & 6)
    + 2 * ((header >> 8) & 1) + 4 * bit_count(header & 524472) AS c FROM behaviors;
SELECT le16(h, c) & 255 AS combat_use,
  CASE WHEN (header & 65536) > 0 THEN printf('0x%x', le32(h, c + 1 + 2 * bit_count(header & 15360)
    + 4 * bit_count(header & 49152))) END AS valid_slots,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM uses GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-25: Add `Graze` and `Magic` to `StanceMode`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#40](https://github.com/ACClientLib/ACProtocol/pull/40).
- **Change:** [`4eca1bf`](https://github.com/amoeba/ACProtocol/commit/4eca1bf3b2096f5e0a6a78a79d33e1c9dcf4c28c), [#16](https://github.com/amoeba/ACProtocol/pull/16)
- **Before:** [`protocol.xml` L2327-L2328](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2327-L2328)

`StanceMode` went from `0x47` (`ThrownWeaponCombat`) to `0xE8` (`BowNoAmmo`), without `0x48` (`Graze`) and `0x49` (`Magic`). `0x49` is the stance of anything casting spells, so a reader that rejects unknown stances fails on more than a quarter of `Movement_SetObjectMovement` messages.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has both, with these names | [`MotionStance.cs` L22-L23](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L22-L23) |
| GDLE | Has both, as `Motion_Graze` and `Motion_Magic` | [`GameEnums.h` L2097-L2098](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2097-2098) |
| Chorizite | **Disagrees:** has neither, like the old schema | [`protocol.xml` L2373-L2374](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2373-L2374) |
| Pcaps | 14,002,834 of 52,704,065 retail `Movement_SetObjectMovement` messages have stance `0x49`. None have `0x48` | Below |

These are all the stances that servers sent. `Stance` is in `MovementData`, and `CurrentStyle` is in `InterpretedMotionState`, which only some messages have:

| Stance | Name | `Stance` | `CurrentStyle` |
|---|---|---|---|
| `0x0` | `Invalid` | 31 | 29 |
| `0x3C` | `HandCombat` | 13,201,004 | 8,496,441 |
| `0x3D` | `NonCombat` | 14,104,014 | 0 |
| `0x3E` | `SwordCombat` | 6,104,720 | 4,359,744 |
| `0x3F` | `BowCombat` | 1,516,610 | 1,296,260 |
| `0x40` | `SwordShieldCombat` | 1,837,786 | 1,391,682 |
| `0x41` | `CrossbowCombat` | 355,371 | 288,890 |
| `0x44` | `TwoHandedSwordCombat` | 677,941 | 542,658 |
| `0x46` | `DualWieldCombat` | 153,902 | 132,548 |
| `0x47` | `ThrownWeaponCombat` | 744,126 | 596,341 |
| `0x49` | `Magic` | 14,002,834 | 12,722,931 |
| `0x61`, `0x75`, `0x746F` | None | 121 | 115 |
| `0x13B` | `AtlatlCombat` | 4,119 | 3,641 |
| `0x13C` | `ThrownShieldCombat` | 1,486 | 1,403 |

The 121 messages without a name are all about two objects, in 5 captures. No source has those values as stances, so they aren't added.

**Not proven:** the captures never have `Graze`. It relies on ACE and GDLE.

**Added on 2026-12-27:** the last client has `Graze` as `0x80000048` and `Magic` as `0x80000049` in its table of motions. The script in [the PR](https://github.com/ACClientLib/ACProtocol/pull/40) shows it.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE TEMP TABLE stances AS
  SELECT le16(h, 18) AS stance,                            -- MovementData's Stance
    CASE WHEN substr(h, 33, 2) = '00' AND le16(h, 20) & 1 = 1
      THEN le16(h, 24) END AS current_style,               -- InterpretedMotionState's CurrentStyle
    count(*) AS n
  FROM (SELECT hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
        WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER)
  GROUP BY ALL;
SELECT 'Stance' AS field, printf('0x%X', stance) AS value, sum(n) AS messages FROM stances GROUP BY ALL
UNION ALL
SELECT 'CurrentStyle', printf('0x%X', current_style), sum(n) FROM stances WHERE current_style IS NOT NULL GROUP BY ALL
ORDER BY ALL;
```

</details>

## 2026-12-25: Correct the values of `AtlatlCombat` and `ThrownShieldCombat` in `StanceMode`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#41](https://github.com/ACClientLib/ACProtocol/pull/41).
- **Change:** [`4eca1bf`](https://github.com/amoeba/ACProtocol/commit/4eca1bf3b2096f5e0a6a78a79d33e1c9dcf4c28c), [#16](https://github.com/amoeba/ACProtocol/pull/16)
- **Before:** [`protocol.xml` L2330-L2331](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2330-L2331)

`AtlatlCombat` was `0x138` and `ThrownShieldCombat` was `0x139`, both 3 too low. They're now `0x13B` and `0x13C`. A `StanceMode` is the low 16 bits of a motion ID, and these two had the same old values as in `Command`, which [the entry below](#2026-12-25-correct-the-values-of-command-from-snowangelstate-on) corrects.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has the new values, and says the old ones are from "PY16" | [`MotionStance.cs` L26-L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L26-L27) |
| GDLE | Has the new values, and keeps the old ones in a comment | [`GameEnums.h` L2343-L2344](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2343-2344), [the comment](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2476-2477) |
| Chorizite | **Disagrees:** has the old values, from its own copy of the schema | [`protocol.xml` L2376-L2377](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2376-L2377) |
| Pcaps | Retail servers sent `0x13B` 4,119 times and `0x13C` 1,486 times. They never sent `0x138` or `0x139` | The table and query in [the entry above](#2026-12-25-add-graze-and-magic-to-stancemode) |

**Not proven:** the captures show that the new values are used and the old ones aren't, but not which weapons go with them. The names rely on ACE and GDLE.

**Added on 2026-12-27:** the names are in the last client's table of motions too, with the new values. The old values are the 2013 client's. The script in [the PR](https://github.com/ACClientLib/ACProtocol/pull/41) shows it.

**Breaking for generated code:** both names have new values.

## 2026-12-25: Correct the values of `Command` from `SnowAngelState` on

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#39](https://github.com/ACClientLib/ACProtocol/pull/39).
- **Change:** [`5bc803c`](https://github.com/amoeba/ACProtocol/commit/5bc803c57c365e6115de314873f53df8a9053010), [#15](https://github.com/amoeba/ACProtocol/pull/15)
- **Before:** [`protocol.xml` L2183-L2313](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2183-L2313)

The last 131 values of `Command`, from `SnowAngelState` to `OffhandPunchSlowLow`, were 3 too low. `SnowAngelState` was `0x115` and is now `0x118`, and so on. With the old values, a player who sits down (`0x13D`) was read as pointing left. The last 6 names before them, from `0x10F` to `0x114`, were wrong too, and [a later entry](#2026-12-26-correct-the-names-of-command-from-0x10f-to-0x117) corrects them.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has all 131 with the new values, from `0x118` to `0x19A` | [`MotionCommand.cs` L288-L418](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L288-L418) |
| GDLE | Has all 131 with the new values. 27 of them, such as `TradePanel`, start with `Command_` instead of `Motion_`. It keeps old values in a comment below | [`GameEnums.h` L2308-L2438](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2308-2438), [the comment](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2440-2571) |
| Chorizite | **Disagrees:** has the old values, from its own copy of the schema | [`protocol.xml` L2229-L2359](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2229-L2359) |
| Pcaps | Clients' emote texts match the new values, and servers sent values that the old list doesn't have | Below |

When a player uses an emote, the client sends its text (`Communication_SoulEmote`) and its pose (`ForwardCommand` in `Movement_MoveToState`). These are all the texts that were sent within 0.3 seconds of a pose of `0x115` or more in at least 2 captures. They're the game's own texts, not typed by players.

| Text | Pose sent | Messages | Captures | New name | Old name |
|---|---|---|---|---|---|
| dances, "Look at me! I'm dancin crazy!" | `0x144` | 71 | 38 | `DrudgeDanceState` | `ThinkerState` |
| decides to rest for a while. | `0x11B` | 53 | 26 | `AFKState` | `LogOut` |
| sits down. | `0x13D` | 49 | 34 | `SitState` | `PointLeftState` |
| plays dead. | `0x145` | 22 | 14 | `PossumState` | `HaveASeatState` |
| gets really comfortable. | `0x13F` | 7 | 6 | `SitBackState` | `TalktotheHandState` |
| makes a snow angel. | `0x118` | 6 | 5 | `SnowAngelState` | `AFKState` |
| ponders life for a while. | `0x11C` | 5 | 4 | `MeditateState` | `DoubleSlashLow` |

The old list ended at `0x197`. In `Movement_SetObjectMovement`, servers sent the 3 values that are new at its end 643 times: `0x198` 103 times, `0x199` 274 times and `0x19A` 266 times. All of them are in the list of commands.

**Not proven:** the texts confirm 7 values. The rest rely on ACE and GDLE.

**Added on 2026-12-27:** the last client's table of motions confirms every value. Upstream's list is the 2013 client's, with 408 motions. The last one has 412. The script in [the PR](https://github.com/ACClientLib/ACProtocol/pull/39) compares them.

**Missing until 2026-12-26:** `0x19B`, which servers sent 86 times, and `0x115` to `0x117`. They're in [this entry](#2026-12-26-add-ai_telegraphcast-to-command) and [this one](#2026-12-26-correct-the-names-of-command-from-0x10f-to-0x117).

**Breaking for generated code:** the 131 names keep their order, but each has a new value.

<details>
<summary>Queries</summary>

```sql
LOAD ac_pcap;
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE TEMP TABLE actions AS
  SELECT filename, ts, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER
    AND hex(data[9:12]) IN ('1CF60000', 'E1010000');
CREATE TEMP TABLE texts AS
  SELECT filename, ts, decode(from_hex(substr(h, 29, le16(h, 12) * 2))) AS text FROM actions
  WHERE le32(h, 8) = 481;
CREATE TEMP TABLE poses AS
  SELECT filename, ts, le32(h, (16 + 4 * bit_count(le32(h, 12) & 3))::INT) AS pose FROM actions
  WHERE le32(h, 8) = 63004 AND (le32(h, 12) & 4) > 0;
SELECT text, printf('0x%x', pose) AS pose, count(*) AS messages, count(DISTINCT t.filename) AS captures
FROM texts t JOIN poses p ON t.filename = p.filename AND abs(epoch_ms(p.ts) - epoch_ms(t.ts)) <= 300
WHERE pose >> 24 = 67 AND (pose & 65535) >= 277
GROUP BY ALL HAVING captures >= 2 ORDER BY messages DESC;
```

```sql
LOAD ac_pcap;
CREATE MACRO le16(h, o) AS ('0x' || substr(h, o*2+3, 2) || substr(h, o*2+1, 2))::UINTEGER;
CREATE MACRO le32(h, o) AS (le16(h, o+2) << 16) | le16(h, o);
CREATE TEMP TABLE motions AS
  SELECT hex(data) AS h, le32(hex(data[21:24]), 0) AS flags FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER
    AND data[17:17] = '\x00'::BLOB AND le32(hex(data[21:24]), 0) & 16383 > 0;
WITH fields AS (
  SELECT 'forward command' AS field, le16(h, (24 + 2 * (flags & 1))::INT) AS command
  FROM motions WHERE (flags & 2) > 0
  UNION ALL
  SELECT 'command in the list',
    le16(h, (24 + 2 * bit_count(flags & 43) + 4 * bit_count(flags & 84) + 8 * i)::INT)
  FROM (SELECT *, unnest(range((flags >> 7) & 127)) AS i FROM motions)
)
SELECT printf('0x%x', command) c, field, count(*) n FROM fields WHERE command >= 408 GROUP BY ALL ORDER BY 1;
```

</details>

## 2026-12-25: Use `Undef` for 0 in `PortalBitmask`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#6](https://github.com/ACClientLib/ACProtocol/pull/6). Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** [`10162cb`](https://github.com/amoeba/ACProtocol/commit/10162cb4e89a2e9db936f6624e16c8b477148469), [#14](https://github.com/amoeba/ACProtocol/pull/14). Replaces [the removal of `Undef`](#2025-12-06-remove-undef-from-portalbitmask)
- **Before:** [`protocol.xml` L2880-L2881](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2880-L2881)

Upstream has both `Undef` and `NotPassable` as 0, and languages such as Rust don't allow two enum values with the same number. This fork had kept `NotPassable`. It now keeps `Undef`, the name ACE and GDLE use.

| Source | What it does | Citation |
|---|---|---|
| ACE | Has `Undef`, and `NotPassable` is commented out | [`PortalBitmask.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/PortalBitmask.cs#L8-L9) |
| GDLE | 0 is `UNDEF`. It has no `NotPassable` | [`GameEnums.h` L5149-L5151](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L5149-5151) |
| Chorizite | Has both | [`protocol.xml` L2925-L2927](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2925-L2927) |
| Pcaps | Doesn't apply: they can't show which name is right | |

**Breaking for generated code:** upstream's `NotPassable` is gone. Use `Undef`.

## 2026-12-25: Correct the value of `Observer` in `GameMessageGroup`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#5](https://github.com/ACClientLib/ACProtocol/pull/5). Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** [`61568ac`](https://github.com/amoeba/ACProtocol/commit/61568acab3bbeb00f978593abcd035b351c4974d), [#14](https://github.com/amoeba/ACProtocol/pull/14). Replaces [the removal of `Observer`](#2025-12-06-remove-observer-from-gamemessagegroup)
- **Before:** [`protocol.xml` L61](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L61)

`Observer` was `0x0008`, the same as `SecureLogin`, though it came after `SmartBox` (`0x000A`). This fork had removed it. It's now `0x000B`, the next number and the one ACE has.

| Source | What it does | Citation |
|---|---|---|
| ACE | `ObserverQueue` is `0x0B`, and `SecureLoginQueue` is `0x08` | [`GameMessageGroup.cs` L13-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L13-L16) |
| GDLE | Doesn't have either. Only names 5, 9 and 10 | [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | **Disagrees:** has both as `0x0008`, from its own copy of the schema | [`protocol.xml` L63-L66](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L63-L66) |
| Pcaps | Neither 8 nor 11 appears in 236,558,276 fragments | The query under [the fragment header's group](#2026-12-22-use-gamemessagegroup-for-the-fragment-headers-group) |

The retail client has room for it. `Client::InitNet` creates an array of 12 queues, indexed by group, so the groups go from 0 to 11, in both builds ([2015](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2015-10%2011.6096/acclient%206.6.14.605%20Diffed.c#L77099-L77114), [2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L77843-L77858)). The schema names 1 to 10, so 11 is the only number left after `SmartBox`.

**Not proven:** that group 11 is called `Observer`. Only ACE says so. The client doesn't name its groups, and no capture uses it.

## 2026-12-25: Move `SenderName` from `Communication_ChannelBroadcast`'s action to its event

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#47](https://github.com/ACClientLib/ACProtocol/pull/47).
- **Change:** [`a98535c`](https://github.com/amoeba/ACProtocol/commit/a98535c4fe6010ab0cc8b515daf7bf79f9e35215), [#13](https://github.com/amoeba/ACProtocol/pull/13)
- **Before:** [`protocol.xml` L7120](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7120), [`protocol.xml` L7539-L7542](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7539-L7542)

The sender's name was in the C2S action, but it's in the S2C event. Neither could be read correctly. Staff, fellowship and allegiance channels use this message.

**C2S action:**

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads the channel, then one string | [`GameActionChatChannel.cs` L15-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionChatChannel.cs#L15-L16) |
| GDLE | The same | [`ClientEvents.cpp` L3055-L3058](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ClientEvents.cpp#L3055-3058) |
| Chorizite | **Disagrees:** has `SenderName` too. Its code comes from its own copy of this schema, which has the same mistake | [`protocol.xml` L7160-L7164](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7160-L7164) |
| Pcaps | Every message fits exactly with one string, and none fit with two | Below |

**S2C event:**

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the channel, the sender's name, then the message | [`GameEventChannelBroadcast.cs` L9-L11](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventChannelBroadcast.cs#L9-L11) |
| GDLE | The same | [`ChatMsgs.cpp` L127-L134](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/ChatMsgs.cpp#L127-134) |
| Chorizite | **Disagrees:** has no `SenderName`, from its own copy of this schema | [`protocol.xml` L7581-L7584](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7581-L7584) |
| Pcaps | Every message fits exactly with two strings, and none fit with one | Below |

| Kind | Messages | Captures | Exact size with one string | Exact size with two strings |
|---|---|---|---|---|
| C2S action | 6,218 | 253 | 6,218 | 0 |
| S2C event | 22,970 | 434 | 0 | 22,970 |

**Which string is the sender:** of the 21,663 events in the fellowship channel (0x800), the first string is the name of a fellow from the same capture in 9,957. The second is in 2. The first string is empty in 5,868. ACE sends an empty name to the player who sent the message, and for messages from the fellowship itself.

**Breaking for generated code:** the action loses `SenderName`, and the event gains it.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
-- 0 after the end of the message
CREATE MACRO b(h, o) AS coalesce(TRY_CAST('0x' || substr(h, 2*o+1, 2) AS BIGINT), 0);
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Size of a string at o: its length (2 bytes) and text, padded to 4 bytes
CREATE MACRO str(h, o) AS 4*((2 + b(h,o) + 256*b(h,o+1) + 3) // 4);
CREATE MACRO chars(h, o) AS substr(h, 2*o+5, 2*(b(h,o) + 256*b(h,o+1)));
CREATE TEMP TABLE m AS SELECT filename, opcode = '0xF7B1'::UINTEGER AS action, size, hex(data) AS h
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated
  AND ((opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) IN ('47010000', 'C0020000'))
    OR (opcode = '0xF7B1'::UINTEGER AND hex(data[9:12]) = '47010000'));

-- The strings start at o, after 12 (action) or 16 (event) bytes of header and the channel
CREATE TEMP TABLE c AS SELECT *, CASE WHEN action THEN 16 ELSE 20 END AS o
FROM m WHERE action OR u32(h, 12) = 327;
SELECT action, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = o + str(h, o)) AS exact_with_one_string,
  count(*) FILTER (size > o + str(h, o) AND size = o + str(h, o) + str(h, o + str(h, o))) AS exact_with_two_strings
FROM c GROUP BY action ORDER BY action DESC;

-- Fellowship channel: compare the strings with names in Fellowship_UpdateFellow (0x02C0)
CREATE TEMP TABLE names AS SELECT DISTINCT filename, chars(h, 60) AS name FROM m WHERE NOT action AND u32(h, 12) = 704;
SELECT count(*) AS messages, count(*) FILTER (chars(h, o) = '') AS first_is_empty,
  count(*) FILTER ((filename, chars(h, o)) IN (FROM names)) AS first_is_a_fellow,
  count(*) FILTER ((filename, chars(h, o + str(h, o))) IN (FROM names)) AS second_is_a_fellow
FROM c WHERE NOT action AND u32(h, 16) = 2048;
```

</details>

## 2026-12-25: Add `TradeClosed` (`0x451`) to `EndTradeReason`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#46](https://github.com/ACClientLib/ACProtocol/pull/46).
- **Change:** [`df5732a`](https://github.com/amoeba/ACProtocol/commit/df5732a52d56d98a8e7f345153381cd0ceb7ce63), and part of [`6ef6058`](https://github.com/amoeba/ACProtocol/commit/6ef6058bcbe4df9cea228b643fafd9dd6bb4be0a), [#12](https://github.com/amoeba/ACProtocol/pull/12)
- **Before:** [`protocol.xml` L2524-L2528](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2524-L2528)

Retail servers sent `0x451` for most closed trades, but the schema didn't have it, so readers that reject unknown values couldn't read those messages. The name comes from `WeenieError`, which has `TradeClosed` with the same number.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Doesn't send it.** Its close reasons are `0x1`, `0x2` and `0x51`. It does have `0x451` as `WeenieError.TradeClosed`, and sends that error separately after each close | [`EndTradeReason.cs` L3-L8](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EndTradeReason.cs#L3-L8), [`WeenieError.cs` L481](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/WeenieError.cs#L481) |
| GDLE | **Doesn't send it.** Its default is `0x51` | [`TradeManager.h` L10](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.h#L10) |
| Chorizite | **Doesn't have it.** Its code comes from its own copy of this schema | [`protocol.xml` L2570-L2574](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2570-L2574) |
| Pcaps | 348 of 496 closes have it | Below |

| Reason | Size | Messages | Captures |
|---|---|---|---|
| `0x451` | 20 | 348 | 182 |
| `0x2` | 20 | 148 | 102 |

The size is 16 bytes of header and the 4-byte reason, so only the value was missing.

**Not proven:** whether `Cancelled` (`0x51`) is this number cut short to one byte. No capture has `0x51`, but GDLE sends it, so it stays.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SELECT '0x' || hex(data[20:20]) || hex(data[19:19]) || hex(data[18:18]) || hex(data[17:17]) AS reason,
  size, count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'FF010000'
GROUP BY ALL ORDER BY messages DESC;
```

</details>

## 2026-12-25: Add `Unknown1` (`0x1`) to `EndTradeReason`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#51](https://github.com/ACClientLib/ACProtocol/pull/51). It was held back at first, as no retail capture has it. It says so in its text.
- **Change:** [`c76609e`](https://github.com/amoeba/ACProtocol/commit/c76609e0883e03cca6a399364b3b2407fe9435d4), and part of [`6ef6058`](https://github.com/amoeba/ACProtocol/commit/6ef6058bcbe4df9cea228b643fafd9dd6bb4be0a), [#12](https://github.com/amoeba/ACProtocol/pull/12)
- **Before:** [`protocol.xml` L2524-L2528](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2524-L2528)

ACE sends `0x1` for every normal close, and the schema didn't have it. It's only for emulators. `Normal` is already the name of `0x0`, and ACE and GDLE disagree on what `0x1` means, so it's `Unknown1`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Sends it for every normal close, as `Normal` | [`EndTradeReason.cs` L5](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EndTradeReason.cs#L5), [`Player_Trade.cs` L104](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/WorldObjects/Player_Trade.cs#L104) |
| GDLE | **Disagrees on the meaning:** sends it when the players are too far apart | [`TradeManager.cpp` L332](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/TradeManager.cpp#L332) |
| Chorizite | **Doesn't have it** | [`protocol.xml` L2570-L2574](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2570-L2574) |
| Pcaps | **No retail capture has it** | The table and query in [the entry above](#2026-12-25-add-tradeclosed-0x451-to-endtradereason) |

**Not proven:** that retail servers ever sent it, or what it meant there.

## 2026-12-25: Add the member's ID to `Fellowship_UpdateFellow`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#35](https://github.com/ACClientLib/ACProtocol/pull/35).
- **Change:** [`5a29ed5`](https://github.com/amoeba/ACProtocol/commit/5a29ed513c60c3ade889808fa553bdea0167feb2), [#11](https://github.com/amoeba/ACProtocol/pull/11)
- **Before:** [`protocol.xml` L7765-L7768](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7765-L7768)

The message starts with the ID of the member it's about. The schema didn't have it, so everything after it was read 4 bytes early.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the member's ID, then the fellow | [`GameEventFellowshipUpdateFellow.cs` L13-L28](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventFellowshipUpdateFellow.cs#L13-L28) |
| GDLE | The same | [`FellowshipManager.cpp` L337-L340](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/FellowshipManager.cpp#L337-340) |
| Chorizite | **Disagrees:** has no ID. Its code comes from its own copy of this schema, which has the same mistake | [`protocol.xml` L7807-L7810](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7807-L7810) |
| Pcaps | Every message fits exactly with the ID, and none fit without it | Below |

| Messages | Captures | Exact size with the ID | Exact size without it | Starts with a player's ID | Ends with an update type |
|---|---|---|---|---|---|
| 116,609 | 411 | 116,609 | 0 | 116,609 | 116,609 |

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Size of a string at o: its length (2 bytes) and text, padded to 4 bytes
CREATE MACRO str(h, o) AS 4*((2 + b(h,o) + 256*b(h,o+1) + 3) // 4);
CREATE TEMP TABLE m AS SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'C0020000';

-- Fellowship_UpdateFellow: 16 bytes of header, the ID if there is one, 10 uints, the name, then the type.
-- Player IDs are 0x50000000 to 0x5FFFFFFF
SELECT count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = 16 + 4 + 40 + str(h, 60) + 4) AS exact_with_id,
  count(*) FILTER (size = 16 + 40 + str(h, 56) + 4) AS exact_without_id,
  count(*) FILTER (b(h, 19) // 16 = 5) AS starts_with_player_id,
  count(*) FILTER (u32(h, size - 4) IN (1, 2, 3)) AS ends_with_update_type
FROM m;
```

</details>

## 2026-12-25: Make S2C `Fellowship_Quit` the ID of the member who left

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#34](https://github.com/ACClientLib/ACProtocol/pull/34).
- **Change:** [`27618d8`](https://github.com/amoeba/ACProtocol/commit/27618d8d303c6326cf2c05a95f094ea5a4de74f3), [#11](https://github.com/amoeba/ACProtocol/pull/11)
- **Before:** [`protocol.xml` L7442-L7444](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7442-L7444)

It was the boolean `Disband`, like the C2S action of the same name. The server sends the ID of the member who left. The C2S action really is a boolean, and doesn't change.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the player's ID | [`GameEventFellowshipQuit.cs` L5-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventFellowshipQuit.cs#L5-L9) |
| GDLE | Writes `quitter_id` | [`FellowshipManager.cpp` L439-L443](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/FellowshipManager.cpp#L439-443) |
| Chorizite | **Disagrees:** has the same boolean, from its own copy of this schema | [`protocol.xml` L7484-L7486](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7484-L7486) |
| Pcaps | Every message has a player's ID, and none have 0 or 1 | Below |

| Messages | Captures | Size of 20 | Player's ID | 0 or 1 |
|---|---|---|---|---|
| 1,558 | 309 | 1,558 | 1,558 | 0 |

**Breaking for generated code:** S2C `Fellowship_Quit` has `ObjectId` instead of `Disband`.

**Not proven:** that it's the ID of the member who left, and not another player's. That rests on ACE and GDLE.

**Added on 2026-12-27:** the client confirms it. It calls the value `quitter`, and removes that member ([2013](https://github.com/Mag-nus/acclient-AI-RE/blob/6d74cf58f09cffe5f62ea4c36990b93c0fdf77a4/2013-09%2011.4186/acclient.c#L406925-L406945)).

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
CREATE TEMP TABLE m AS SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = 'A3000000';

-- Fellowship_Quit: 16 bytes of header, then one value
SELECT count(*) AS messages, count(DISTINCT filename) AS captures, count(*) FILTER (size = 20) AS size_20,
  count(*) FILTER (b(h, 19) // 16 = 5) AS player_id, count(*) FILTER (u32(h, 16) IN (0, 1)) AS boolean
FROM m;
```

</details>

## 2026-12-25: Add `Shield` (`0x30`) to `SkillId`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#33](https://github.com/ACClientLib/ACProtocol/pull/33).
- **Change:** [`6fe1e00`](https://github.com/amoeba/ACProtocol/commit/6fe1e001fe926f50b53c949c45b23b4ec7d5d3ee), [#10](https://github.com/amoeba/ACProtocol/pull/10)
- **Before:** [`protocol.xml` L1122-L1123](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1122-L1123)

`SkillId` went from `MissleWeapons` (`0x2F`) to `DualWield` (`0x31`), so readers that reject unknown values couldn't read any message with Shield in it, such as `Qualities_PrivateUpdateSkill`.

| Source | What it does | Citation |
|---|---|---|
| ACE | The 48th after `None` (0) is `Shield`, between `MissileWeapons` and `DualWield` | [`Skill.cs` L11-L62](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/Skill.cs#L11-L62) |
| GDLE | The same: `SHIELD_SKILL` is the 48th after `UNDEF_SKILL` (0) | [`GameStatEnums.h` L929-L979](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameStatEnums.h#L929-979) |
| Chorizite | **Disagrees:** has the same gap, 0x2F and then 0x31. Its code comes from its own copy of this schema, so it can share the mistake | [`protocol.xml` L1169-L1170](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1169-L1170) |
| Pcaps | Retail servers sent skill 0x30 in 376 messages, the same size as those for other skills | Below |

| Opcode | Skill | Size | Messages | Captures |
|---|---|---|---|---|
| `0x02DD` `Qualities_PrivateUpdateSkill` | 0x30 | 37 | 294 | 29 |
| `0x02DD` `Qualities_PrivateUpdateSkill` | Others | 37 | 222,417 | 2,313 |
| `0x02E1` `Qualities_PrivateUpdateSkillAC` | 0x30 | 13 | 82 | 44 |
| `0x02E1` `Qualities_PrivateUpdateSkillAC` | Others | 13 | 949 | 45 |

**Not proven:** the name. The messages only have the number, so `Shield` rests on ACE and GDLE.

**Added on 2026-12-27:** the client confirms the name. Skill `0x30` is "Shield" in the skill table (`0x0E000004`) of `client_portal.dat`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
-- Opcode, sequence (1 byte), then the skill
SELECT printf('0x%04X', opcode) AS opcode, hex(data)[11:18] = '30000000' AS is_48, size,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode IN ('0x02DD'::UINTEGER, '0x02E1'::UINTEGER)
GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-24: Add a case to `ItemProfile` for items without a description

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#50](https://github.com/ACClientLib/ACProtocol/pull/50). It was held back at first, as a value without a case might just mean that nothing follows. But the readers of asheron-rs reject such values.
- **Change:** part of [`070f219`](https://github.com/amoeba/ACProtocol/commit/070f219aff84c042d0f804ca068c36e06d8ec0fc), [#7](https://github.com/amoeba/ACProtocol/pull/7)
- **Before:** [`protocol.xml` L6088-L6095](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6088-L6095)

`ItemProfile` switches on `PwdType`, but only had cases for -1 and 1. Clients send 0, with no description, for every item they buy or sell, so the schema didn't cover any C2S `Vendor_Buy` or `Vendor_Sell` message. This adds an empty case for 0.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads only an amount and an ID for each item | [`GameActionBuyItems.cs` L17-L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionBuyItems.cs#L17-L27), [`GameActionSellItems.cs` L17-L25](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameAction/Actions/GameActionSellItems.cs#L17-L25) |
| GDLE | Writes 0 when there's no description | [`VendorProfile.cpp` L17-L27](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L17-27) |
| Chorizite | Reads no description for 0, since its switch ignores values without a case | [`ItemProfile.generated.cs` L56-L65](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L56-L65) |
| Pcaps | Every item bought or sold has 0 in the high byte, and every message's size leaves no room for descriptions | Below |

| Action | Messages | Captures | Items | Exact size without descriptions | Items with a high byte of 0 |
|---|---|---|---|---|---|
| `Vendor_Buy` | 4,456 | 522 | 4,534 | 4,456 | 4,534 |
| `Vendor_Sell` | 1,474 | 320 | 4,540 | 1,474 | 4,540 |

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, sequence, action, vendor and count (20 bytes), then an amount and ID for each item. Buying
-- ends with the alternate currency
SELECT CASE u32(h,8) WHEN 95 THEN 'Vendor_Buy' ELSE 'Vendor_Sell' END AS action,
  count(*) AS messages, count(DISTINCT filename) AS captures, sum(u32(h,16)) AS items,
  count(*) FILTER (size = 20 + 8*u32(h,16) + CASE u32(h,8) WHEN 95 THEN 4 ELSE 0 END) AS exact_without_descriptions,
  sum(len(list_filter(range(0, u32(h,16)), lambda i: b(h, 23 + 8*i) = 0))) AS items_with_high_byte_0
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER
        AND hex(data[9:12]) IN ('5F000000', '60000000'))
GROUP BY ALL ORDER BY action;
```

</details>

## 2026-12-24: Keep the sign of `Amount` in `ItemProfile`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#14](https://github.com/ACClientLib/ACProtocol/pull/14).
- **Change:** part of [`070f219`](https://github.com/amoeba/ACProtocol/commit/070f219aff84c042d0f804ca068c36e06d8ec0fc), [#7](https://github.com/amoeba/ACProtocol/pull/7)
- **Before:** [`protocol.xml` L6084](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6084)

`Amount` is a signed 24-bit number, and its description says -1 means an unlimited supply. The mask `0xFFFFFF` dropped the sign, so an unlimited supply came out as 16777215. It's now `(PackedAmount << 8) >> 8`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the low 24 bits of a signed amount, where -1 is an unlimited supply | [`GameEventApproachVendor.cs` L54-L58](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventApproachVendor.cs#L54-L58) |
| GDLE | Extends the sign from bit 23 when reading | [`VendorProfile.cpp` L33-L37](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/VendorProfile.cpp#L33-37) |
| Chorizite | **Disagrees:** `(int)(PackedAmount & 0xFFFFFF)`, like the old schema, though it describes -1 as an unlimited supply | [`ItemProfile.generated.cs` L25-L28](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/ItemProfile.generated.cs#L25-L28) |
| Pcaps | All 10,004 retail vendor messages with items have `0xFFFFFF` as the first item's amount | Below |

Chorizite's code comes from its own copy of the schema, which has the same mask.

| Low 24 bits of the first item's amount | Messages | Captures | `Amount` before | `Amount` now |
|---|---|---|---|---|
| `0xFFFFFF` | 10,004 | 852 | 16777215 | -1 |

This only checks the first item in each message, because finding the others means reading every description.

**For generators:** `PackedAmount` was a `uint` here at first, so the shifts only kept the sign if the generator did them on a signed value. Upstream has it as an `int`, and since 2026-12-28 so does this fork. That also makes `PwdType` work, since its case is -1 and its value is `PackedAmount >> 24`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Opcode, target, sequence, event, then the vendor. The category string is at 52, then the number of items
SELECT CASE WHEN a = 16777215 THEN '0xFFFFFF' WHEN a >= 8388608 THEN 'other with the top bit set' WHEN a = 0 THEN '0' ELSE '1 to 0x7FFFFF' END AS amount,
  count(*) AS messages, count(DISTINCT filename) AS captures
FROM (SELECT filename, u32(h, item) & 16777215 AS a
      FROM (SELECT filename, h, 52 + 4*((2 + b(h,52) + 256*b(h,53) + 3) // 4) + 4 AS item
            FROM (SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
                  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND hex(data[13:16]) = '62000000'))
      WHERE u32(h, item - 4) > 0)
GROUP BY ALL ORDER BY messages DESC;
```

</details>

## 2026-12-24: Fix the number of commands in `RawMotionState`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#18](https://github.com/ACClientLib/ACProtocol/pull/18).
- **Change:** [`7a37db7`](https://github.com/amoeba/ACProtocol/commit/7a37db77568c6c8a65b587b6a2bc45b819aecfcb), [#6](https://github.com/amoeba/ACProtocol/pull/6)
- **Before:** [`protocol.xml` L6378](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6378)

`CommandListLength` is the 5 bits after the 11 flags, but the mask was `0xF8` instead of `0x1F`. `0xF8` drops the low 3 bits, so the count was 0 whenever there were fewer than 8 commands. The commands, such as `Laugh`, were then read as the start of the position.

| Source | What it does | Citation |
|---|---|---|
| ACE | `PackedFlags >> 11`, with no mask | [`RawMotionState.cs` L59-L60](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L59-L60) |
| GDLE | 11 one-bit flags, then `num_actions : 5` | [`Movement.h` L103-L114](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L103-114) |
| Chorizite | **Disagrees:** `(Flags >> 11) & 0xF8`, like the old schema | [`RawMotionState.generated.cs` L31](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L31) |
| Pcaps | All 3,714 retail messages with commands fit exactly with `0x1F`. None fit with `0xF8` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Commands | Messages | Captures | Count with `0xF8` | Exact with `0x1F` | Exact with `0xF8` |
|---|---|---|---|---|---|
| 0 | 8,758,532 | 3,467 | 0 | 8,758,532 | 8,758,532 |
| 1 | 2,211 | 364 | 0 | 2,211 | 0 |
| 2 | 242 | 53 | 0 | 242 | 0 |
| 3 | 146 | 26 | 0 | 146 | 0 |
| 4 | 144 | 16 | 0 | 144 | 0 |
| 5 | 157 | 13 | 0 | 157 | 0 |
| 6 | 814 | 13 | 0 | 814 | 0 |

Both columns use 4-byte fields, from the entry below.

For example, one message has flags `0x801`. That's bit 0, for `CurrentHoldkey`, and a count of 1:

```
01080000            Flags
02000000            CurrentHoldkey
8000 0180 0000803F  Command 0x80 (Laugh), sequence 1 (autonomous), speed 1.0
```

The captures never have more than 6 commands, so they don't show that the count is 5 bits wide. GDLE does, and so does the retail client. Its source isn't public, so this is from a decompiled copy, in `RawMotionState::UnPack` (`RawMotionState.cpp`), where `v4` is the flags:

```cpp
v5 = (unsigned __int16)v4 >> 11;
```

Taking the top 5 bits of a 16-bit value is the same as `(Flags >> 11) & 0x1F`.

**Both fixes together:** with code generated from this fork's old schema, asheron-rs could read 718,768 of the 8,762,246 retail `Movement_MoveToState` messages. With both fixes, it reads every one to the last byte and writes the same bytes back.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 4-byte fields, 8 bytes for each queued command, a 32-byte position, four
-- 2-byte sequences and a contact byte, padded to 4 bytes
SELECT (f >> 11) & 31 AS new_count, (f >> 11) & 248 AS old_count, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*new_count + 3) // 4)*4) AS new_exact,
  count(*) FILTER (size = ((57 + 4*bit_count(f & 2047) + 8*old_count + 3) // 4)*4) AS old_exact,
  count(*) FILTER (f >> 16 > 0) AS flags_above_16_bits
FROM (SELECT filename, size, u32(h, 12) AS f
      FROM (SELECT filename, size, hex(data[1:16]) AS h FROM read_ac_messages('*/*.pcap.zst')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
      WHERE u32(h, 8) = '0xF61C'::UINTEGER)
GROUP BY ALL ORDER BY ALL;
```

</details>

## 2026-12-24: Make the stance and commands in `RawMotionState` 4 bytes

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#17](https://github.com/ACClientLib/ACProtocol/pull/17).
- **Change:** [`cb76555`](https://github.com/amoeba/ACProtocol/commit/cb7655529e9157080946528c47a0ff809f4a92c3), [#6](https://github.com/amoeba/ACProtocol/pull/6). Replaces [the change to `Command`](#2025-12-14-use-command-for-the-commands-in-rawmotionstate)
- **Before:** [`protocol.xml` L6385-L6406](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6385-L6406)

`CurrentStyle`, `ForwardCommand`, `SidestepCommand` and `TurnCommand` were 2 bytes, so every field after the first of them was misread. They're 4-byte motion IDs, so they're now a `uint`, like `Motion` in `Movement_DoMovementCommand`. This affects C2S `Movement_MoveToState`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads all four as a `uint` | [`RawMotionState.cs` L64-L79](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/RawMotionState.cs#L64-L79) |
| GDLE | Reads all four as a `uint32_t` | [`Movement.cpp` L840-L878](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L840-878) |
| Chorizite | **Disagrees:** reads them as a `ushort`, like the old schema | [`RawMotionState.generated.cs` L95-L118](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/RawMotionState.generated.cs#L95-L118) |
| Pcaps | All 8,040,561 retail messages with any of these fields fit exactly as a `uint`. None fit as a `ushort` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Messages | Count | Exact as `uint` | Exact as `ushort` |
|---|---|---|---|
| With any of the four fields | 8,040,561 | 8,040,561 | 0 |
| With none of them | 721,685 | 721,685 | 721,685 |

The values are full motion IDs. The most common `ForwardCommand` is `0x45000005` (4,381,059 messages), which ACE has as `WalkForward`: [`MotionCommand.cs` L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionCommand.cs#L12). The low 16 bits are the matching `Command` or `StanceMode`.

**Breaking for generated code:** the four fields change from `StanceMode` and `MovementCommand` to `uint`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- The flags are at 12, then up to 11 fields, 8 bytes for each queued command, a 32-byte position, four 2-byte
-- sequences and a contact byte, padded to 4 bytes. 294 (0x126) is the stance and three commands
CREATE TEMP TABLE r AS SELECT size, f,
    ((16 + 4*bit_count(f & 2047) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_uint,
    ((16 + 4*bit_count(f & 2047) - 2*bit_count(f & 294) + 8*(f >> 11) + 41 + 3) // 4)*4 AS as_ushort,
    CASE WHEN f & 4 > 0 THEN u32(h, 16 + 4*bit_count(f & 3)) END AS forward
  FROM (SELECT size, h, u32(h, 12) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B1'::UINTEGER AND size >= 57)
        WHERE u32(h, 8) = '0xF61C'::UINTEGER);
SELECT f & 294 > 0 AS has_these_fields, count(*) AS messages, count(*) FILTER (size = as_uint) AS exact_as_uint,
  count(*) FILTER (size = as_ushort) AS exact_as_ushort FROM r GROUP BY ALL ORDER BY ALL;
SELECT printf('0x%08X', forward) AS forward, count(*) AS n FROM r WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 4;
```

</details>

## 2026-12-24: Add the version to `Social_CharacterTitleTable`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#16](https://github.com/ACClientLib/ACProtocol/pull/16).
- **Change:** [`a729da9`](https://github.com/amoeba/ACProtocol/commit/a729da9981b8443bf046b2c1625ca43dc2c78951), [#4](https://github.com/amoeba/ACProtocol/pull/4)
- **Before:** [`protocol.xml` L7408-L7411](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L7408-L7411)

The message starts with a version, which the schema didn't have, so every field was misread. The version was read as `DisplayTitle`, and the display title as the number of titles. This adds `Version`, a `uint`, as the first field.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes `1`, the display title, the number of titles, then the titles | [`GameEventCharacterTitle.cs` L10-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventCharacterTitle.cs#L10-L18) |
| GDLE | Writes `1`, the display title, the number of titles, then the titles | [`Player.cpp` L3490-L3498](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Player.cpp#L3490-3498) |
| Chorizite | **Disagrees:** starts with the display title, like the old schema | [`protocol.xml` L7450-L7453](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L7450-L7453), [`Social_CharacterTitleTable.generated.cs` L30-L31](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Messages/S2C/Events/Social_CharacterTitleTable.generated.cs#L30-L31) |
| Pcaps | All 4,412 retail messages start with 1 and fit exactly with a version | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Messages | Captures | Version is 1 | Exact with a version | Exact without |
|---|---|---|---|---|
| 4,412 | 2,106 | 4,412 | 4,412 | 3 |

The 3 that also fit without a version are coincidences. That happens when the display title's ID is one more than the number of titles: title 2 with 1 title, or title 11 with 10 titles.

For example, `Thistledown/pkt_2017-1-31_1485881573_log.pcap.zst` has these 16 bytes after the event opcode:

```
01000000  Version 1
89000000  DisplayTitle 137
01000000  1 title
89000000  Title 137
```

Without a version, that's display title 1 and then 137 titles, with only 8 bytes left to hold them.

**Not proven:** that the field is a version. ACE and GDLE don't name it, and it's always 1.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE OR REPLACE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE OR REPLACE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);

SELECT count(*) AS messages,
  count(DISTINCT filename) AS captures,
  count(*) FILTER (u32(h,16) = 1) AS version_is_1,
  count(*) FILTER (28 + 4*u32(h,24) = size) AS with_version_exact,
  count(*) FILTER (24 + 4*u32(h,20) = size) AS without_version_exact
FROM (SELECT filename, size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND size >= 28)
WHERE u32(h,12) = 41;
```

</details>

## 2026-12-24: Use `String32L` for the login ticket

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#11](https://github.com/ACClientLib/ACProtocol/pull/11).
- **Change:** [`7cf214c`](https://github.com/amoeba/ACProtocol/commit/7cf214c62395037cf0ff5f7c74eafb0dae8eb7c7), [#3](https://github.com/amoeba/ACProtocol/pull/3)
- **Before:** [`protocol.xml` L5417-L5419](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5417-L5419)

`GlsTicket` in `LoginRequestHeader` was a `string`, which has a 16-bit length. It has a 32-bit length and then a packed length, the same as the password, so it's now a `String32L`.

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads it with `ReadString32L()` | [`PacketInboundLoginRequest.cs` L33-L34](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketInboundLoginRequest.cs#L33-L34), [`BinaryReaderExtensions.cs` L12-L39](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Common/Extensions/BinaryReaderExtensions.cs#L12-L39) |
| GDLE | Doesn't support ticket logins, only auth types 1 and 2 | [`Network.cpp` L811-L857](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Network.cpp#L811-857) |
| Chorizite | **Disagrees:** reads it with `ReadString16L()`, like the old schema | [`LoginRequestHeader.generated.cs` L68-L70](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/LoginRequestHeader.generated.cs#L68-L70) |
| Pcaps | All 3,028 retail ticket logins fit exactly as a `String32L`. None fit as a `string` | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

| Auth type | Logins | Exact as `String32L` | Exact as `string` |
|---|---|---|---|
| `GlsTicket` (`0x40000002`) | 3,028 | 3,028 | 0 |

"Exact" means that the ticket ends where the login's `Length` field says the data ends. For `String32L`, its two lengths also have to agree with each other.

The captures have two other logins, with auth type `Account` (1). Those have no ticket or password, so this change doesn't affect them.

<details>
<summary>Script (prints counts only)</summary>

```python
# Checks the layout of ticket logins. Prints counts only, never account data.
# Run from the folder that holds the server folders. Needs zstd.
import collections, concurrent.futures, glob, struct, subprocess

def scan(path):
    c = collections.Counter()
    d = subprocess.run(['zstd', '-dcq', path], capture_output=True, check=True).stdout
    i = -1
    while (i := d.find(b'\x04\x001802\0\0', i + 1)) >= 0:  # the protocol version, "1802"
        # The packet header before it must have only the LoginRequest flag
        if i < 20 or i + 32 > len(d) or struct.unpack_from('<I', d, i - 16)[0] != 0x10000:
            continue
        size, auth = struct.unpack_from('<II', d, i + 8)
        end, o = i + 12 + size, i + 24
        for _ in range(2):  # Account and AccountToLoginAs, both `string`
            n = struct.unpack_from('<H', d, o)[0]
            o += (2 + n + 3) // 4 * 4
        # String32L: 32-bit length, packed length, then 1-byte characters
        data_len = struct.unpack_from('<I', d, o)[0]
        b = d[o + 4]
        n, prefix = ((b & 0x7F) << 8 | d[o + 5], 2) if b & 0x80 else (b, 1)
        c[hex(auth), 'logins'] += 1
        c[hex(auth), 'String32L exact'] += o + 4 + data_len == end and data_len == prefix + n
        # string: 16-bit length, 1-byte characters, padded to 4 bytes
        n = struct.unpack_from('<H', d, o)[0]
        c[hex(auth), 'string exact'] += o + (2 + n + 3) // 4 * 4 == end
    return c

files = glob.glob('*/*.pcap.zst')
total = collections.Counter()
with concurrent.futures.ThreadPoolExecutor(8) as pool:
    for c in pool.map(scan, files):
        total.update(c)
print(len(files), 'captures', dict(total))
```

</details>

## 2026-12-24: Use `String32L` for the login password

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#11](https://github.com/ACClientLib/ACProtocol/pull/11).
- **Change:** [`9cca1ee`](https://github.com/amoeba/ACProtocol/commit/9cca1ee2d8d19b233db35b314d104fed9355c153), [#3](https://github.com/amoeba/ACProtocol/pull/3)
- **Before:** [`protocol.xml` L5335](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5335), [`protocol.xml` L5414-L5416](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5414-L5416)

`WString` was used for two different formats. This adds a `String32L` type for the password, so `WString` only means the UTF-16 one:

| Type | Format | Used for |
|---|---|---|
| `String32L` (new) | 32-bit length of the rest, packed length, 1-byte characters | `Password` in `LoginRequestHeader` |
| `WString` | Packed length, UTF-16 characters | Turbine chat names and text, and window titles (`Value_a` in `WindowProperty`) |

| Source | What it does | Citation |
|---|---|---|
| ACE | Reads the password with `ReadString32L()` | [`PacketInboundLoginRequest.cs` L31-L32](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Packets/PacketInboundLoginRequest.cs#L31-L32), [`BinaryReaderExtensions.cs` L12-L39](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Common/Extensions/BinaryReaderExtensions.cs#L12-L39) |
| GDLE | Reads a 32-bit length, a packed length, then that many bytes | [`Network.cpp` L844-L850](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/Network.cpp#L844-850) |
| Chorizite | **Disagrees:** reads it with `ReadWString()`, which is UTF-16 | [`LoginRequestHeader.generated.cs` L65-L67](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Types/LoginRequestHeader.generated.cs#L65-L67), [`BinaryReaderExtensions.cs` L217-L227](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Extensions/BinaryReaderExtensions.cs#L217-L227) |
| Pcaps | All 6 password logins fit exactly as a `String32L`, and none as a `WString`. **They aren't from retail servers** | Below |

Chorizite's code comes from its own copy of the schema, which has the same mistake. The captures contradict it.

**Password logins:** none of the retail captures have one. These 6 are [test logins in amoeba/gromnie](https://github.com/amoeba/gromnie/tree/24cbdab3ced812258d81937379bc52a6dedaf1f0/etc/data/packets). For example, the test account in `login_testing_testing.pcap` has the password `testing`:

```
08000000        8 bytes follow
07              7 characters
74657374696e67  "testing"
```

**Turbine chat is still a `WString`:** this shows that the two formats really are different. Every retail chat message fits exactly as a `WString`, and none fit as a `String32L`.

| Blob type | Messages | Captures | Exact as `WString` | Fit `String32L` |
|---|---|---|---|---|
| 1 | 669,899 | 2,414 | 669,899 | 0 |
| 3 | 6,969 | 737 | 6,969 | 0 |

**Not proven:** the password's format in a retail capture. The closest evidence is [the ticket](#2026-12-24-use-string32l-for-the-login-ticket), which is in the same place in the login and is a `String32L` in all 3,028 retail ticket logins.

<details>
<summary>Password script (prints no account data)</summary>

```python
# Checks the layout of password logins. Prints no account data.
# Run from etc/data/packets in amoeba/gromnie.
import glob, struct

for path in sorted(glob.glob('login_*.pcap')):
    d = open(path, 'rb').read()
    i = d.find(b'\x04\x001802\0\0')  # the protocol version, "1802"
    size, auth = struct.unpack_from('<II', d, i + 8)
    end, o = i + 12 + size, i + 24
    for _ in range(2):  # Account and AccountToLoginAs, both `string`
        n = struct.unpack_from('<H', d, o)[0]
        o += (2 + n + 3) // 4 * 4
    data_len, n = struct.unpack_from('<IB', d, o)  # String32L, under 128 characters
    string32l = o + 4 + data_len == end and data_len == 1 + n
    wstring = o + 1 + 2 * d[o] == end  # WString, under 128 characters
    print(hex(auth), 'String32L exact:', string32l, 'WString exact:', wstring)
```

</details>

<details>
<summary>Turbine chat query</summary>

```sql
LOAD ac_pcap;
CREATE OR REPLACE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE OR REPLACE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
-- Offset of the end of a WString: packed length, then UTF-16
CREATE OR REPLACE MACRO wstring_end(h, o) AS
  CASE WHEN b(h,o) < 128 THEN o + 1 + 2*b(h,o) ELSE o + 2 + 2*(256*(b(h,o)-128) + b(h,o+1)) END;

SELECT type, count(*) AS messages, count(DISTINCT filename) AS captures,
  count(*) FILTER (wstring_end(h, text) + 16 = size) AS wstring_exact,
  count(*) FILTER (u32(h, first) + first + 4 <= size) AS string32l_fits
FROM (SELECT filename, size, h, u32(h,8) AS type,
        CASE u32(h,8) WHEN 1 THEN 44 ELSE 56 END AS first,
        CASE u32(h,8) WHEN 1 THEN wstring_end(h,44) ELSE 56 END AS text
      FROM (SELECT *, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
            WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7DE'::UINTEGER))
WHERE type IN (1, 3) GROUP BY type ORDER BY type;
```

</details>

## 2026-12-22: Add S2C message `0xF7C2`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#15](https://github.com/ACClientLib/ACProtocol/pull/15).
- **Change:** [`20a26f3`](https://github.com/amoeba/ACProtocol/commit/20a26f34fb8d2a7973a8de212aac07eee15ad4b6), [#2](https://github.com/amoeba/ACProtocol/pull/2)
- **Before:** Nothing between `0xF7C1` and `0xF7CA`: [`protocol.xml` L158-L159](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L158-L159)

Retail servers sent a message that the schema didn't have: `0xF7C2`, with a single `uint`. Its purpose is unknown, so `Admin_UnknownF7C2` is a placeholder name. The server sends it in the `Control` group, so that group's description changes from C2S to bidirectional.

| Source | What it does | Citation |
|---|---|---|
| ACE | Doesn't have it | Its opcodes go from `0xF7C1` to `0xF7C8`: [`GameMessageOpcode.cs` L67-L68](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessages/GameMessageOpcode.cs#L67-L68) |
| GDLE | Doesn't have it | No list of opcodes to link to. `grep -rniE 'F7C2\|63426' Source` finds nothing |
| Chorizite | Doesn't have it | Its opcodes go from `0xF7C1` to `0xF7CA`: [`protocol.xml` L163-L164](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L163-L164) |
| Pcaps | 46 messages in 46 captures, all with the same 8 bytes | Below |

```
C2F70000 01000000
```

All 46 are in group 2 (`Control`), from server port 8001. In every one of those captures, it's the first message from that port. They were all sent on Tuesdays between 13:01 and 13:04 UTC, on four different days.

**Not proven:** the field's meaning. It's always 1.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE TEMP TABLE hit AS SELECT * FROM read_ac_messages('*/*.pcap.zst')
WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7C2'::UINTEGER;
SELECT fragment_group, src_port, hex(data) AS data, dayname(ts) AS day, min(ts::TIME) AS earliest, max(ts::TIME) AS latest,
  count(*) AS messages, count(DISTINCT filename) AS captures, count(DISTINCT ts::DATE) AS days
FROM hit GROUP BY ALL;
-- Whether it's the first message from port 8001 in each of those captures
SELECT count(*) AS captures, count(*) FILTER (first_opcode = '0xF7C2'::UINTEGER) AS f7c2_is_first
FROM (SELECT arg_min(opcode, ts) AS first_opcode FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND src_port = 8001 AND filename IN (SELECT filename FROM hit) GROUP BY filename);
```

</details>

## 2026-12-22: Use `GameMessageGroup` for the fragment header's group

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#10](https://github.com/ACClientLib/ACProtocol/pull/10).
- **Change:** [`948ea62`](https://github.com/amoeba/ACProtocol/commit/948ea6228475b52f1cf9e659ab23f7bf5e619afc), [#2](https://github.com/amoeba/ACProtocol/pull/2). Replaces [#1](https://github.com/amoeba/ACProtocol/pull/1), which added groups 3 and 4 to `FragmentGroup`
- **Before:** [`protocol.xml` L29-L33](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L29-L33), [`protocol.xml` L50-L62](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L50-L62), [`protocol.xml` L5843](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5843)

`FragmentGroup` and `GameMessageGroup` described the same field, and `FragmentGroup` only had groups 5, 9 and 10. Most client messages are in group 3, so their fragments had a group the schema didn't list. This removes `FragmentGroup`, uses `GameMessageGroup` in the fragment header, and changes its parent from `uint` to `ushort` to match the field's size.

| Source | What it does | Citation |
|---|---|---|
| ACE | One enum for all groups, with 2, 3 and 4 as `ControlQueue`, `WeenieQueue` and `LoginQueue`. Reads the field as a `ushort` | [`GameMessageGroup.cs` L3-L18](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L3-L18), [`PacketFragmentHeader.cs` L27](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/PacketFragmentHeader.cs#L27) |
| GDLE | The field is a `WORD`. Only names the groups it sends: 5, 9 and 10 | [`NetworkDefs.h` L38](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L38), [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | **Disagrees:** has both enums, and uses `FragmentGroup` with only 5, 9 and 10 | [`protocol.xml` L29-L33](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L29-L33), [`protocol.xml` L55-L67](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L55-L67), [`protocol.xml` L5885](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5885) |
| Pcaps | Groups 2, 3 and 4 make up 26,106,773 of 236,558,276 fragments. `FragmentGroup` had none of them | Below |

| Group | Name | Fragments | Captures | In `FragmentGroup` |
|---|---|---|---|---|
| 2 | `Control` | 1,003,182 | 2,981 | No |
| 3 | `Weenie` | 24,373,527 | 3,646 | No |
| 4 | `Logon` | 730,064 | 3,233 | No |
| 5 | `Database` | 250,714 | 2,506 | As `Event` |
| 9 | `UIQueue` | 40,427,542 | 4,098 | As `Private` |
| 10 | `SmartBox` | 169,773,247 | 3,666 | As `Object` |

**Breaking for generated code:** `FragmentGroup` is gone, and its `Event`, `Private` and `Object` are now `Database`, `UIQueue` and `SmartBox`.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
SELECT fragment_group, count(*) AS fragments, count(DISTINCT filename) AS captures
FROM read_ac_fragments('*/*.pcap.zst') WHERE problem IS NULL GROUP BY ALL ORDER BY ALL;
```

</details>

## 2025-12-31: Add `Invalid` (0) to `StanceMode`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#13](https://github.com/ACClientLib/ACProtocol/pull/13).
- **Change:** [`e8a7d4a`](https://github.com/amoeba/ACProtocol/commit/e8a7d4aa8496b8d090946546f00832ca73ffede5)
- **Before:** [`protocol.xml` L2315-L2316](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2315-L2316)

`StanceMode` started at `0x3C`, but servers can send 0. It's the low 16 bits of the invalid stance, `0x80000000`.

| Source | What it does | Citation |
|---|---|---|
| ACE | `MotionStance.Invalid = 0x80000000`, written as a `ushort`, which is 0. Its own `StanceMode` has `Invalid = 0x0` | [`MotionStance.cs` L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/MotionStance.cs#L9), [`MovementData.cs` L208](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/MovementData.cs#L208), [`StanceMode.cs` L8](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/StanceMode.cs#L8) |
| GDLE | Looks up the 16-bit stance in `command_ids`, where entry 0 is `0x80000000` | [`MovementManager.cpp` L214](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/MovementManager.cpp#L214), [`Movement.cpp` L277-L279](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L277-279) |
| Chorizite | **Disagrees:** starts at `0x3C`, like the old schema | [`protocol.xml` L2361-L2362](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2361-L2362) |
| Pcaps | 31 retail `Movement_SetObjectMovement` messages have stance 0 | Below |

It's rare: 31 of 52,704,065 messages, in two captures. In one of them, the client sent the stance `0x80000000` 20 times. The server's first stance 0 came 0.12 seconds after the first of those:

| Capture | Message | Stance | Messages | First |
|---|---|---|---|---|
| `pkt_2017-1-30_1485772621_log` | C2S `Movement_MoveToState` | `0x80000000` | 20 | 10:38:34.737 |
| `pkt_2017-1-30_1485772621_log` | S2C `Movement_SetObjectMovement` | 0 | 30 | 10:38:34.852 |
| `pkt_2017-1-21_1485041652_log` | S2C `Movement_SetObjectMovement` | 0 | 1 | 00:09:36.529 |

**Not proven:** the comment in `protocol.xml` says emote packets send 0. These captures only show it in movement messages.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u32(h, o) AS b(h,o) + 256*b(h,o+1) + 65536*b(h,o+2) + 16777216*b(h,o+3);
SELECT parse_filename(filename) AS capture, printf('0x%X', opcode) AS opcode, min(ts) AS earliest, max(ts) AS latest, count(*) AS messages
FROM (SELECT filename, ts, opcode, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
      WHERE problem IS NULL AND NOT repeated AND opcode IN ('0xF7B1'::UINTEGER, '0xF74C'::UINTEGER) AND size >= 24)
WHERE CASE WHEN opcode = '0xF74C'::UINTEGER THEN b(h, 18) + b(h, 19) = 0      -- MovementData's stance
  ELSE u32(h, 8) = '0xF61C'::UINTEGER AND u32(h, 12) & 2 > 0                  -- MoveToState with a stance
    AND u32(h, 16 + 4*(u32(h, 12) & 1)) = '0x80000000'::UINTEGER END
GROUP BY ALL ORDER BY ALL;
```

</details>

## 2025-12-14: Use `Command` for the commands in `InterpretedMotionState`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#12](https://github.com/ACClientLib/ACProtocol/pull/12).
- **Change:** part of [`f890264`](https://github.com/amoeba/ACProtocol/commit/f89026477917aef4b8d011ba4c6e170dfe2f81bc)
- **Before:** [`protocol.xml` L6502-L6508](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6502-L6508). The enums are `MovementCommand`, [`protocol.xml` L2333-L2343](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2333-L2343), and `Command`, [`protocol.xml` L1905-L2314](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1905-L2314)

`ForwardCommand`, `SidestepCommand` and `TurnCommand` used `MovementCommand`, which only has 9 values for walking, running and turning. `ForwardCommand` can be any motion, such as `Dead` or `Reload`. `Command` has all of them, and both enums are a `ushort`, so the layout doesn't change.

| Source | What it does | Citation |
|---|---|---|
| ACE | All three are a `MotionCommand`, its full list of motions, written as a `ushort` | [`InterpretedMotionState.cs` L19-L21](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L19-L21), [`InterpretedMotionState.cs` L137-L144](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L137-L144) |
| GDLE | Reads each as a `WORD` and looks it up in its full list of motions | [`Movement.cpp` L1233-L1246](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.cpp#L1233-1246) |
| Chorizite | **Disagrees:** uses `MovementCommand`, like the old schema | [`protocol.xml` L6544-L6550](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6544-L6550) |
| Pcaps | 4,639,654 of 15,953,195 forward commands aren't in `MovementCommand`. Every one is in `Command` | Below |

| Field | Messages with it | Not in `MovementCommand` | Not in `Command` |
|---|---|---|---|
| `ForwardCommand` | 15,953,195 | 4,639,654 | 0 |
| `SidestepCommand` | 4,905,296 | 0 | 0 |
| `TurnCommand` | 6,251,381 | 0 | 0 |

The most common ones missing from `MovementCommand` are `0xD3` `CastSpell` (1,216,460), `0x11` `Dead` (777,640), `0x33` `MagicRecoilMissile` (751,220) and `0x16` `Reload` (509,657). The layout used to read them accounts for exactly all the bytes of all 42,571,551 messages.

The captures don't need `Command` for sidestepping or turning. Those change because ACE and GDLE use one type for all three.

<details>
<summary>Query</summary>

```sql
LOAD ac_pcap;
CREATE MACRO b(h, o) AS ('0x' || substr(h, 2*o+1, 2))::BIGINT;
CREATE MACRO u16(h, o) AS b(h,o) + 256*b(h,o+1);
CREATE MACRO u32(h, o) AS u16(h,o) + 65536*u16(h,o+2);
-- Movement type 0. The flags are at 20, then the 2-byte stance and commands
CREATE TEMP TABLE m AS SELECT size,
    CASE WHEN f & 2 > 0 THEN u16(h, 24 + 2*(f & 1)) END AS forward,
    CASE WHEN f & 8 > 0 THEN u16(h, 24 + 2*bit_count(f & 3)) END AS sidestep,
    CASE WHEN f & 32 > 0 THEN u16(h, 24 + 2*bit_count(f & 11)) END AS turn,
    -- Three speeds, 8 bytes for each queued command, padding, then the object to stick to
    ((24 + 2*bit_count(f & 43) + 4*bit_count(f & 84) + 8*((f >> 7) & 127) + 3) // 4)*4 + 4*(b(h, 17) & 1) AS expected
  FROM (SELECT size, h, u32(h, 20) AS f
        FROM (SELECT size, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
              WHERE problem IS NULL AND NOT repeated AND opcode = '0xF74C'::UINTEGER AND size >= 24)
        WHERE b(h, 16) = 0);
SELECT count(*) AS messages, count(*) FILTER (size = expected) AS exact FROM m;
-- MovementCommand has 9 values. Command has every value from 0 to 0x197 (407)
SELECT field, count(*) AS n, count(*) FILTER (v NOT IN (1, 2, 5, 6, 7, 13, 14, 15, 16)) AS not_in_movement_command,
  count(*) FILTER (v > 407) AS not_in_command
FROM (SELECT unnest(['forward', 'sidestep', 'turn']) AS field, unnest([forward, sidestep, turn]) AS v FROM m)
WHERE v IS NOT NULL GROUP BY field ORDER BY field;
SELECT printf('0x%02X', forward) AS forward, count(*) AS n FROM m WHERE forward IS NOT NULL GROUP BY ALL ORDER BY n DESC LIMIT 6;
```

</details>

## 2025-12-14: Use `Command` for the commands in `RawMotionState`

- **Upstream:** Replaced by [4-byte fields](#2026-12-24-make-the-stance-and-commands-in-rawmotionstate-4-bytes)
- **Change:** part of [`f890264`](https://github.com/amoeba/ACProtocol/commit/f89026477917aef4b8d011ba4c6e170dfe2f81bc)
- **Before:** [`protocol.xml` L6385-L6406](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6385-L6406)

This made the same change as the entry above to the motion state that clients send. The type was still wrong: `Command` is 2 bytes, but these fields are 4. The entry that replaces this one has the evidence.

## 2025-12-10: Rename `InterpertedMotionState` to `InterpretedMotionState`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#9](https://github.com/ACClientLib/ACProtocol/pull/9).
- **Change:** [`e5b0cef`](https://github.com/amoeba/ACProtocol/commit/e5b0cefe03dc201ee51c20b94a1bb0e107f07271)
- **Before:** [`protocol.xml` L1894](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1894), [`protocol.xml` L6465](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6465), [`protocol.xml` L6493](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L6493)

Fixes a misspelling in the type and in the `MovementType` value. Nothing changes on the wire.

| Source | What it does | Citation |
|---|---|---|
| ACE | `InterpretedMotionState` | [`InterpretedMotionState.cs` L30](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Motion/InterpretedMotionState.cs#L30) |
| GDLE | `InterpretedMotionState` | [`Movement.h` L139](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Movement.h#L139) |
| Chorizite | **Disagrees:** `InterpertedMotionState`, from its copy of the schema | [`protocol.xml` L1940](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1940), [`protocol.xml` L6535](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L6535) |
| Pcaps | Doesn't apply: names aren't sent | |

**Breaking for generated code:** the type and enum value have new names.

## 2025-12-06: Use `SkillId` as the key of `ACQualities.Skills`

- **Upstream:** Merged on 2026-02-13 in [ACClientLib/ACProtocol#3](https://github.com/ACClientLib/ACProtocol/pull/3)
- **Change:** [`bd31c2d`](https://github.com/amoeba/ACProtocol/commit/bd31c2d6b6b24d1f73a996ade8280805841f1ace)
- **Before:** [`protocol.xml` L5487](https://github.com/amoeba/ACProtocol/blob/f02f873b01d14b73679647cabb250d765357c99e/protocol.xml#L5487)

The table's key was `Skill`, the 28-byte structure that's also its value. The key is a 4-byte skill ID.

| Source | What it does | Citation |
|---|---|---|
| ACE | Writes the skill's ID as a `uint`, then its data | [`GameEventPlayerDescription.cs` L304-L320](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameEvent/Events/GameEventPlayerDescription.cs#L304-L320) |
| GDLE | A hash table of `STypeSkill`, the skill ID enum, to `Skill` | [`Qualities.cpp` L4838-L4843](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L4838-4843), [`GameStatEnums.h` L929](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameStatEnums.h#L929) |
| Chorizite | `SkillId` | [`protocol.xml` L5525](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L5525) |
| Pcaps | All 4,366 retail `Login_PlayerDescription` messages have distinct, valid skill IDs when read with a 4-byte key. None can be read with a 28-byte key | Below |

| Skill tables | Skills | Valid with a 4-byte key | Too short for a 28-byte key | Invalid training levels with a 28-byte key |
|---|---|---|---|---|
| 4,366 | 196,024 | 4,366 | 477 | 3,889 |

<details>
<summary>Query and script (prints counts only)</summary>

```sql
LOAD ac_pcap;
COPY (SELECT filename, hex(data) AS h FROM read_ac_messages('*/*.pcap.zst')
  WHERE problem IS NULL AND NOT repeated AND opcode = '0xF7B0'::UINTEGER AND size > 60
    AND hex(data[13:16]) = '13000000') TO '/tmp/player_descriptions.csv';
```

The file has character data in it, so delete it afterwards.

```python
# Checks the skill table in Login_PlayerDescription. Prints counts only, never character data.
import csv, struct, sys, collections
csv.field_size_limit(10**9); c = collections.Counter(); files = set()
def u16(d, o): return struct.unpack_from('<H', d, o)[0]
def u32(d, o): return struct.unpack_from('<I', d, o)[0]
for r in csv.DictReader(open(sys.argv[1])):
    d = bytes.fromhex(r['h']); o = 24; f = u32(d, 16)
    for bit, size in ((1, 8), (0x80, 12), (2, 8), (4, 12), (0x10, None), (8, 8), (0x40, 8), (0x20, 36)):
        if not f & bit: continue
        n = u16(d, o); o += 4
        for _ in range(n):
            if size: o += size
            else: l = 2 + u16(d, o + 4); o += 4 + l + -l % 4
    q = u32(d, o); has_health = u32(d, o + 4); o += 8
    c['messages'] += 1; files.add(r['filename'])
    if not q & 2: c['no skills'] += 1; continue
    if q & 1:
        c['attribute flags 0x1FF'] += u32(d, o) == 0x1FF; o += 4 + 6*12 + 3*16
    n = u16(d, o); o += 4; c['skills'] += n
    # 4-byte key, then PointsRaised, AdjustPP, TrainingLevel (0-3), ...: 32 bytes for each skill
    ok = all(1 <= u32(d, o + 32*i) <= 54 and u32(d, o + 32*i + 8) <= 3 for i in range(n))
    keys = {u32(d, o + 32*i) for i in range(n)}
    c['every key is a distinct skill ID'] += ok and len(keys) == n
    c['a 28-byte key would fit in the message'] += o + 56*n <= len(d)
    if o + 56*n <= len(d): c['28-byte key also gives valid training levels'] += all(u32(d, o + 56*i + 32) <= 3 for i in range(n))
print(len(files), dict(c))
```

</details>

## 2025-12-06: Remove `EnchantmentMask`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#8](https://github.com/ACClientLib/ACProtocol/pull/8). Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L5241-L5246](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5241-L5246)

All four values were `0x03912021`, which can't be right for a mask, and nothing in the schema used it. `EnchantmentRegistryFlags` already has the correct values ([`protocol.xml` L4430-L4435](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L4430-L4435)), and `EnchantmentRegistry` uses it ([`protocol.xml` L5618](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L5618)).

| Source | What it does | Citation |
|---|---|---|
| ACE | `EnchantmentMask` is 1, 2, 4 and 8, the same as `EnchantmentRegistryFlags` | [`EnchantmentCategory.cs` L6-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EnchantmentCategory.cs#L6-L12), [`EnchantmentRegistry.cs` L86-L94](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/Structure/EnchantmentRegistry.cs#L86-L94) |
| GDLE | No such enum. Tests the bits directly, with 1 for multiplicative and 2 for additive | [`Qualities.cpp` L2125-L2145](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/Qualities.cpp#L2125-2145) |
| Chorizite | **Disagrees:** has the enum with the same four `0x03912021` values. Its `EnchantmentRegistryFlags` is 1, 2, 4 and 8 | [`EnchantmentMask.generated.cs` L14-L23](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Enums/EnchantmentMask.generated.cs#L14-L23), [`EnchantmentRegistryFlags.generated.cs` L18-L27](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/Enums/EnchantmentRegistryFlags.generated.cs#L18-L27) |
| Pcaps | Not checked: no message used the enum | `grep EnchantmentMask protocol.xml` in the upstream version only finds the enum itself |

## 2025-12-06: Remove `Undef` from `PortalBitmask`

- **Upstream:** Replaced by [keeping `Undef`](#2026-12-25-use-undef-for-0-in-portalbitmask)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L2879-L2881](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L2879-L2881)

`Undef` and `NotPassable` were both 0. Languages such as Rust don't allow two enum values with the same number, so this kept only `NotPassable`.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** keeps `Undef` and comments out `NotPassable` | [`PortalBitmask.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/PortalBitmask.cs#L8-L9) |
| GDLE | **Disagrees:** 0 is `UNDEF`. It has no `NotPassable` | [`GameEnums.h` L5149-L5151](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L5149-5151) |
| Chorizite | Has both | [`protocol.xml` L2925-L2927](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L2925-L2927) |
| Pcaps | Doesn't apply: they can't show which name is right | |

## 2025-12-06: Remove `Invalid_VendorEmoteType` from `EmoteType`

- **Upstream:** Merged on 2026-12-28 in [ACClientLib/ACProtocol#7](https://github.com/ACClientLib/ACProtocol/pull/7). Reported in [ACClientLib/ACProtocol#4](https://github.com/ACClientLib/ACProtocol/issues/4)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L1144-L1146](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L1144-L1146)

It had the same value as `Invalid_EmoteType`, 0. Languages such as Rust don't allow that. Its name is also for a different enum: vendor emotes have their own types.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** has both `Invalid` and `InvalidVendor` as 0. Vendor emote types are a separate enum, `VendorType` | [`EmoteType.cs` L8-L9](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/EmoteType.cs#L8-L9), [`VendorType.cs` L4-L12](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Entity/Enum/VendorType.cs#L4-L12) |
| GDLE | Only has `Invalid_EmoteType`. Vendor emote types are a separate enum | [`GameEnums.h` L2575-L2578](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2575-2578), [`GameEnums.h` L2012-L2020](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/PhatSDK/GameEnums.h#L2012-2020) |
| Chorizite | Only has `Invalid` | [`protocol.xml` L1191-L1193](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L1191-L1193) |
| Pcaps | Doesn't apply: they can't show which name is right | |

## 2025-12-06: Remove `Observer` from `GameMessageGroup`

- **Upstream:** Replaced by [the corrected value](#2026-12-25-correct-the-value-of-observer-in-gamemessagegroup)
- **Change:** part of [`f02f873`](https://github.com/amoeba/ACProtocol/commit/f02f873b01d14b73679647cabb250d765357c99e)
- **Before:** [`protocol.xml` L58-L61](https://github.com/ACClientLib/ACProtocol/blob/3b3b70eec42fe30dfe87628670287f790acdc921/protocol.xml#L58-L61)

`Observer` was `0x0008`, the same as `SecureLogin`. It came after `SmartBox` (`0x000A`), so `0x0008` was probably a typo for `0x000B`.

| Source | What it does | Citation |
|---|---|---|
| ACE | **Disagrees:** `SecureLoginQueue` is `0x08` and `ObserverQueue` is `0x0B` | [`GameMessageGroup.cs` L13-L16](https://github.com/ACEmulator/ACE/blob/5929bee46fad7d310e0a323603e96c2915d7aa61/Source/ACE.Server/Network/GameMessageGroup.cs#L13-L16) |
| GDLE | Doesn't have either. Only names 5, 9 and 10 | [`NetworkDefs.h` L76-L78](https://gitlab.com/Scribble/gdlenhanced/-/blob/353cbab52ef7da2b7063bc3e3f008461d8531693/Source/NetworkDefs.h#L76-78) |
| Chorizite | Has both as `0x0008`, like the old schema | [`protocol.xml` L63-L66](https://github.com/Chorizite/Chorizite.ACProtocol/blob/ff7dffd6afa53c4e2b2ba14bd89962258ebd4371/Chorizite.ACProtocol/protocol.xml#L63-L66) |
| Pcaps | Neither 8 nor 11 appears in 236,558,276 fragments, so they don't settle it | The query under [the fragment header's group](#2026-12-22-use-gamemessagegroup-for-the-fragment-headers-group) |
