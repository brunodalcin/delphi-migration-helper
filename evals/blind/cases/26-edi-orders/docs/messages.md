# Segments in use

| Segment | Use |
|---|---|
| `UNA` | optional, gives the service characters of the sender |
| `UNB`, `UNZ` | interchange: sender, receiver, reference and number of messages |
| `UNH`, `UNT` | message: type, number of segments with both, reference |
| `BGM` | number of the order |
| `DTM` | 137 is the day of the order and 2 the delivery; formats 102, 203 and 616 (week, taken as its Monday) |
| `NAD` | parties: BY buyer, SU supplier, DP place of delivery |
| `FTX` | notes, one line each |
| `EFI` | agreed with the partners: name of a document and up to 45 bytes of it in Base64 |
| `CUX` | currency |
| `LIN`, `IMD`, `QTY`, `PRI` | lines: product, description, quantity (21) or free goods (192), price (AAA) |

Other segments are read and ignored. The service characters inside a text have the release character before them.

# Control number of a document

For the bytes of each segment, from 0: number * 3 + byte, keeping 24 bits. The numbers of the segments are added,
keeping 24 bits.
