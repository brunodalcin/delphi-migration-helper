# Files of the stock

All numbers are little endian. All text is Windows-1252, one byte for each character.

## Stock file

| Content | Size |
|---|---:|
| Signature `STK1` | 4 |
| Number of items | 4 |

For each item, in the order of the code:

| Content | Size |
|---|---:|
| Code, then description: length in 2 bytes, then the text | variable |
| Code of the unit of measure | 4 |
| Minimum, in ten thousandths | 8 |
| Number of moves | 4 |

For each move: kind (1 byte), day (4), quantity (8), cost (8), and the document as length and text.

## Portable collector

Records of 21 bytes with no separator.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 13 | Item code, filled up with spaces |
| 13 | 4 | Quantity in thousandths |
| 17 | 3 | Initials of who counted |
| 20 | 1 | Space, `P` when the shelf was not finished, `*` when the line was deleted |
