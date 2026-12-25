# History file

One record of 69 bytes for each payslip, with no header and no separator. New records go to the end.
The accounting program reads the same file.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | Employee code |
| 4 | 4 | Period, year * 100 + month |
| 8 | 31 | Name: one byte with the length and up to 30 characters, filled up with zeros |
| 39 | 8 | Gross pay, in ten thousandths |
| 47 | 8 | Net pay, in ten thousandths |
| 55 | 10 | Average value of the hour, floating point of 80 bits |
| 65 | 4 | Minutes in the month |

The average is the only field with a fraction that is not exact, and readers compare it with a tolerance.
