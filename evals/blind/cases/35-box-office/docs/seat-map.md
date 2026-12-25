# Map of the seats

The ticket windows exchange this file, and not all of them get the new version at the same time.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | `SMAP` |
| 4 | 2 | Number of rows, lowest byte first |
| 6 | 2 | Seats in a row, lowest byte first |
| 8 | seats / 8, rounded up | One bit for each seat, 1 when it is taken |

Seats count from row 1, seat 1 on, row after row. The first seat is the lowest bit of the first byte.
