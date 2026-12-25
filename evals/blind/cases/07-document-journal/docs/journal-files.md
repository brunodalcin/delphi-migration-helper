# Journal files

## Journal (.jrn)

A sequence of values. Each value starts with one byte that tells its type:

| Type | Meaning |
|---|---|
| 1 | start of the list of documents |
| 0 | end of the list |
| 2, 3, 4 | integer in 1, 2 or 4 bytes, the smallest that holds it |
| 6 | text: size in 1 byte, then the text in Windows-1252 |
| 12 | text with more than 255 characters: size in 4 bytes, then the text in Windows-1252 |
| 8, 9 | false, true |

The file starts with the version, integer 3. Each document is number, author, subject, cents, closed.

The archive program of the accountant reads this file. It knows only the types in this table.

## Author index (.idx)

One record of 8 bytes per document, in the order of the key: key of the author (4 bytes), number of the document (4 bytes). The key is calculated from the bytes of the name in Windows-1252.
