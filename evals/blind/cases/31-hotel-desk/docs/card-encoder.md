# Command for the card encoder

One frame of bytes: STX (02), the body, one check byte, ETX (03). The program hands it over as hexadecimal text, two
capital digits for each byte.

The body is ASCII: `K`, the room with 4 digits, start and end as YYMMDDHH, and the number of cards with one digit.
The check byte is the sum of the bytes of the body, modulo 256.
