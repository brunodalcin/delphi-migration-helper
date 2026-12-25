# Collector file

The hand-held collectors send plain ASCII text. Each reading has 25 characters:

| Column | Size | Content |
|---|---|---|
| 1 | 13 | product code, filled with spaces on the right |
| 14 | 6 | place on the shelves, filled with spaces on the right |
| 20 | 6 | quantity, may be negative to correct an earlier reading |

Readings end with CR LF. The older collectors send `|` between readings instead.

The product list (`code=name` per line) and the summary are text in Windows-1252.
