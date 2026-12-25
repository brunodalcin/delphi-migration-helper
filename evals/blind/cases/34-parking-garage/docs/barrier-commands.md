# Commands for the barriers

| Bytes | Content |
|---:|---|
| 1 | 7E |
| 1 | Lane |
| 1 | Command: 1 open, 2 close, 3 message, 4 count |
| 2 | Number of the command, lowest byte first |
| 1 | Size of the data in bytes |
| 0 to 40 | Data: a text in Windows-1252, or the count of free places in 4 bytes, lowest byte first |
| 1 | Exclusive or of all bytes after 7E |

New commands go to the end of the file.
