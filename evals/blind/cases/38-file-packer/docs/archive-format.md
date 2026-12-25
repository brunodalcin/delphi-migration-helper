# Format of an archive

Numbers have the lowest byte first. The old program and the new one exchange archives in both directions.

`PAK1`, then the packed data of all entries, then the directory, then 12 bytes: place of the directory (4), number
of entries (4) and `PEND`.

## Directory

74 bytes for each entry.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 52 | Name in Windows-1252, up to 51 characters, filled up with zeros |
| 52 | 1 | Method: 0 store, 1 pairs, 2 tree |
| 53 | 1 | 1 when there is a password |
| 54 | 4 | Size |
| 58 | 4 | Packed size |
| 62 | 4 | CRC-32 of the data before packing |
| 66 | 4 | Place of the packed data in the file |
| 70 | 4 | Date and time as in MS-DOS |

Of the three methods the one with the shortest result is taken, and in a draw the one with the lowest number.

## Pairs

Groups of up to eight items. A group begins with one byte of flags, the lowest bit for the first item. An item with
flag 0 is one byte of the data. With flag 1 it has two bytes and stands for 3 to 18 bytes that came before: the
distance minus 1 has 12 bits, the lowest 8 in the first byte and the others in the high half of the second; the low
half of the second is the length minus 3. The longest match is taken, and the nearest one of the same length.

## Tree

One byte with the number of different bytes minus 1, then each of them with its number of times (4), from the lowest
byte to the highest. Then the codes, with the highest bit first, filled up with zeros.

The tree starts with one leaf for each byte, in that order. The two lightest nodes, the older one first when the
weight is the same, become the left (0) and the right (1) child of a new node, until one is left. When there is only
one leaf its code is 0.

## Password

RC4 over the packed data. The key has 20 bytes: the first 16 bytes of the password in Windows-1252, filled up with
zeros, and the CRC-32 of the entry.
