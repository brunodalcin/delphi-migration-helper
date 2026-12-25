# Library of formulas

Numbers have the lowest byte first.

| Size | Content |
|---:|---|
| 4 | `FXL1` |
| 4 | Number of formulas |

Then for each formula:

| Size | Content |
|---:|---|
| 32 | Name: one byte with the length and up to 31 characters, filled up with zeros |
| 2 | Size of the text in bytes |
| size | Text in Windows-1252 |
