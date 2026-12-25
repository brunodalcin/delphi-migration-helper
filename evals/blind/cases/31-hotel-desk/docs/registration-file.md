# List of foreign guests for the police

Windows-1252, one byte for each character. Every line has 96 bytes, filled up with spaces, and ends with CR LF.

| Line | Content |
|---|---|
| H | code of the hotel (10), day YYYYMMDD |
| G | number (5), name (40), country (3), passport (15), birth, arrival and departure (YYYYMMDD each), room (4), adults (2) |
| T | number of guests (5) |
