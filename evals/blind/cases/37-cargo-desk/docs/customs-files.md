# Files for the customs office

Cards of 80 bytes in EBCDIC, filled up with spaces, one after the other with no separator. Letters are capitals
without accents. Amounts are in cents, weights in kilograms, numbers have zeros in front.

Codes: `A` to `I` C1 to C9, `J` to `R` D1 to D9, `S` to `Z` E2 to E9, digits F0 to F9, space 40, `.` 4B, `&` 50,
`-` 60, `/` 61, `,` 6B, `?` 6F. Characters that the office does not know become `?`.

## Declaration

| Card | Content |
|---|---|
| H | ship (30), voyage (10) |
| C | container (11), consignee (28), origin (2), weight (6), packages (5), value (11), duty (8), tax (8) |
| G | number (3), code of the goods (8), text (40), packages (5), weight (6), value (11) |
| T | containers (5), cards in the file with this one (6) |

## Answer

| Card | Content |
|---|---|
| R | container (11), status (2: `RL` released, `HD` held, `RF` refused), reference (18), note (48) |

Other cards of the answer are for people and are skipped.
