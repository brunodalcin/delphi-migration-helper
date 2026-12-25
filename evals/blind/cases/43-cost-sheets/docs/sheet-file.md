# File of a cost sheet

Numbers have the low byte first, texts are in Windows-1252 with one byte for each character.

| Size | Content |
|---:|---|
| 4 | `CSB1` |
| 2 | Number of cells |
| 1 | Number of columns that are described |

For each column, 18 bytes: the caption (one byte with the length and up to 15 characters, filled up with zeros), the width and the decimals.

For each cell that is not empty, row by row: column (1 byte, A is 0), row (2 bytes, the first is 0), size of the text (2 bytes) and the text as it was typed.

# Formulas

A formula starts with `=`. Numbers have a point, arguments are separated by semicolons, `A1:B3` is a range. Functions: SUM, AVG, MIN, MAX, COUNT, ABS, SQRT, ROUND, PMT and IF.

A formula that cannot be calculated shows why, and so does every formula that uses it:

| Text | Reason |
|---|---|
| `#DIV/0!` | Division by zero |
| `#NUM!` | The result is too large or does not exist, such as the root of a number below zero |
| `#NAME?` | Unknown function or name |
| `#VALUE!` | A text in the place of a number |
| `#CYCLE!` | The formula uses itself |
| `#ERROR!` | The formula is written wrong |
