# Files of the front desk

## Telephone exchange

40 bytes of plain ASCII for each call, with nothing between the calls. A piece at the end that is shorter than 40 bytes is still being written and is left alone.

| Position | Size | Content |
|---:|---:|---|
| 1 | 4 | Extension |
| 5 | 8 | Day, YYYYMMDD |
| 13 | 4 | Time, HHMM |
| 17 | 5 | Seconds |
| 22 | 18 | Number that was called |
| 40 | 1 | `X` when nobody answered |

## Journal

64 bytes for each charge or payment, with the low byte of the numbers first. The accounting program reads it too.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | Day, counted from 30.12.1899 |
| 4 | 2 | Room |
| 6 | 1 | Kind: 0 room, 1 telephone, 2 bar, 3 laundry, 4 city tax, 5 payment |
| 7 | 1 | 1 after the export |
| 8 | 8 | Amount in cents, below zero for payments |
| 16 | 48 | Text: one byte with the length and up to 47 characters in Windows-1252, filled up with zeros |

## Bill and list of the house

Text in Windows-1252, lines ended by CR LF.
