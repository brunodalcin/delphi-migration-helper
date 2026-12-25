# File of the telephone exchange

What came from the serial port, byte by byte: STX (02), the line, ETX (03) and one byte with the check, which is the
XOR of all bytes of the line, with bit 5 on. Between the lines there may be other bytes, which are ignored. A line has
six values with spaces between them: extension, day (ddmmyy), hour (hhmmss), seconds, trunk and number. The exchange
sends the last lines again when the cable is connected.

# Archive

Records of 53 bytes, one for each extension in each month.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 7 | Extension: one byte with the length and up to 6 characters |
| 7 | 26 | Owner: one byte with the length and up to 25 characters, Windows-1252 |
| 33 | 4 | Month, year * 100 + month |
| 37 | 4 | Number of calls |
| 41 | 4 | Seconds |
| 45 | 8 | Cost, in ten thousandths |

Bytes that are not used in the texts are zero.
