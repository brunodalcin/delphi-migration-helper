# Template language

The first line may be `PAGE rows columns` (without it, 66 rows and 80 columns). Then come the bands, each one
opened by its name in brackets:

| Band | When it is printed |
|---|---|
| `[TITLE]` | once, at the top of the first page |
| `[HEADER]` | at the top of each page |
| `[DETAIL]` | for each row of the data file |
| `[GROUP field]` | after the last row with the same value in the field |
| `[TOTAL]` | once, after the last row |
| `[FOOTER]` | in the last rows of each page |

A line of a band is literal text with fields between braces: `{expression|width.decimals}`. A positive width aligns to
the right and a negative one to the left; without a mask the text has no fixed width. A number too large for its field
prints as asterisks. A line that begins with `!` is bold, and one that begins with `~` is condensed.

An expression has names, numbers, texts between single quotes, `+ - * /`, comparisons, parentheses and the functions
`SUM(field)`, `UPPER(text)`, `LEFT(text, count)` and `IF(condition, value, value)`.

Names are the fields of the row, `PAGE`, `ROWS` (rows of the group in the group band, all rows elsewhere) and what the
program defines before printing. Dates print as dd/mm/yyyy.

# Data file

First line: fields as `NAME:kind`, separated by semicolons. Kinds: `S` text, `I` integer, `N` number with a decimal
point, `D` date as yyyymmdd. Then one line for each row, with the values separated by semicolons.
