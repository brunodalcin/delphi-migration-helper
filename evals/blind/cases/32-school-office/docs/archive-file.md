# Archive of the results

One record of 50 bytes for each pupil and year, with no header. New years go to the end. The program of the ministry
reads the same file. Numbers have the lowest byte first; texts are in Windows-1252, one byte for each character, and
filled up with zeros.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 2 | School year |
| 2 | 4 | Number of the pupil |
| 6 | 36 | Name, up to 35 characters |
| 42 | 4 | Class, up to 3 characters |
| 46 | 1 | P passed, C council, R repeats, I incomplete |
| 47 | 2 | Average, in hundredths |
| 49 | 1 | Place in the class |
