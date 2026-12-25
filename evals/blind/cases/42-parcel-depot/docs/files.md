# Files of the depot

Numbers have the low byte first. Text is in Windows-1252 unless something else is said.

## Table of zones

`ZN02`, the number of ranges (4 bytes) and 16 bytes for each range: first post code (4), last post code (4), and the zone, one byte with the length and up to 7 characters, filled up with zeros. The head office also makes these tables.

## Route for the terminal

`RT`, one byte with the version (3), the day as year * 10000 + month * 100 + day (4 bytes), the greeting, the driver, the number of parcels (4 bytes), and for each parcel: code, receiver, street, grams (4 bytes) and cash in cents (4 bytes).

A text is its number of characters in 2 bytes, then one byte for each character. Only the greeting is different: its number of characters has the bit $8000 added and each character has two bytes, in UTF-16, so that the terminal can greet in any script.

## Back from the terminal

For each parcel: the code (14 bytes, the first is the length), 1 when it was delivered or 0, the name of who signed (21 bytes, the first is the length), the size of the signature (2 bytes) and the signature. A signature is a list of bytes, and 255 ends each stroke of the pen.

## Archive

One line for each delivered parcel, fields separated by semicolons: code, receiver, who signed, cash, the bytes of the signature with two hexadecimal digits each, a number made from them, and the key of the line. The key is the ELF hash of the bytes of the line up to the last semicolon.
