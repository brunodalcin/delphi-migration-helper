# Records of books

ISO 2709: leader of 24 characters, directory, fields. Sizes and positions are counted in bytes. Between two records there
may be ends of line.

| Field | Content |
|---|---|
| `001` | number in the library that sends it |
| `020` | `a` ISBN |
| `100` | `a` author |
| `245` | `a` title, `b` subtitle |
| `260` | `b` publisher, `c` year |
| `650` | `a` subject, one field for each |
| `852` | `t` number of copies |

# List of readers

`number|name|T or S|debt in cents|remarks`, T for teachers. The remarks have two hexadecimal digits for each character:
its code in Windows-1252, xor the lowest byte of `number of the reader * 7 + position * 13`, with positions from 1 on.

# Slips

Library (5 digits), reader (6), cents (6) and two check digits: the whole number divided by 97 leaves 1.
