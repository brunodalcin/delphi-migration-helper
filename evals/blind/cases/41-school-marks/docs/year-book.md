# Year book

One record of 54 bytes for each student and year, with no header. New records go to the end. The office of education reads the same file.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 2 | Year |
| 2 | 4 | Number of the student |
| 6 | 40 | Name in Windows-1252, filled up with spaces |
| 46 | 4 | Class, filled up with spaces |
| 50 | 2 | General average, in hundredths |
| 52 | 1 | S studying, P passed, R recovery exam, M failed by marks, A failed by absences |
| 53 | 1 | Absences |

Numbers have the low byte first.
