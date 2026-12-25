# What other programs read

Texts are in Windows-1252, one byte for each character. Numbers have the low byte first.

## Map of the seats, 612 bytes

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | Show |
| 4 | 4 | Day, counted from 30.12.1899 |
| 8 | 2 | Rows of the room |
| 10 | 2 | 30 |
| 12 | 600 | 20 rows of 30 characters: space no seat, `-` free, `X` sold, `#` blocked |

A seat that is only held is written as free.

## Journal

One line for each sale and refund, ended by CR LF: `sale|7|C4 C5|2400|Title`, with the kind, the show, the seats, the amount in cents and the title.

## Code of a ticket

Show (5 digits), row (2), seat (2), kind (0 full, 1 half, 2 member, 3 invited) and a sum of 8 hexadecimal digits over the bytes of the text `first ten digits/title/day with six digits`. The sum starts with A = 1 and B = 0; each byte is added to A, and then A is added to B. The result is the low 16 bits of B followed by the low 16 bits of A. The gates calculate the same sum.
