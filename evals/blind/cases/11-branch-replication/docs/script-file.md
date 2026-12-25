# Script file

The head office writes one script file per night. Each branch loads it and runs the lines.

| Offset | Size | Content |
|---|---|---|
| 0 | 4 | sign, the bytes `RPL1` |
| 4 | 4 | number of lines |
| 8 | 4 | size of the text in bytes |
| 12 | 4 | CRC-32 of the text |
| 16 | - | the text: one command per line, each line ended by CR LF, in Windows-1252 |

Integers are little-endian. The program at the branches is the old one and will not change.

Texts and dates go between quotes, a quote inside a text is doubled, and an empty city goes as `NULL`.
Money has two decimals and percentages have four, always with a point.
