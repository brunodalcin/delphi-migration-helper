# File for the shelf readers

The readers on the shelves show the price of a drug. They load this file every morning. It has no separators.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | `SHF1` |
| 4 | 4 | Day, year * 10000 + month * 100 + day |
| 8 | 2 | Number of records |

Then one record of 33 bytes for each drug, in the order of the codes:

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | Code of the drug |
| 4 | 4 | Price in cents |
| 8 | 1 | Class: F, P, A or C |
| 9 | 24 | Name in Windows-1252, filled up with spaces |

Numbers have the low byte first.
