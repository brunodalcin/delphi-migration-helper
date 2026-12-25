# Files of the weighbridge

## Tickets of the day

One record of 59 bytes per ticket, without a header. The accounting program, which stays as it is, reads the same file.

| Offset | Size | Content |
|---|---|---|
| 0 | 4 | ticket number, integer |
| 4 | 8 | plate, one length byte and 7 characters |
| 12 | 16 | product, one length byte and 15 characters, Windows-1252 |
| 28 | 10 | gross weight in kilograms, 80-bit floating point |
| 38 | 10 | tare in kilograms, 80-bit floating point, zero while the truck is loading |
| 48 | 10 | price per ton, 80-bit floating point |
| 58 | 1 | 1 when the truck was weighed twice |

Unused characters are zero. The scale weighs in steps of half a kilogram and prices per ton go in steps of 0.25.

## Known tares

One record of 12 bytes per truck: the plate as above and the tare in whole kilograms, integer.
The file is on the server of the weighbridge. When it cannot be opened, the tares loaded before are used.

## Values

The value of a load is tons times price per ton, and freight is tons times kilometers times 0.21, at least 80.
Fractions of a cent are dropped, never rounded up.
