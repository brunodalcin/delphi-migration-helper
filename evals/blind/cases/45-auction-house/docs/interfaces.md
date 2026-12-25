# Machines and programs around the sale

Numbers have the low byte first.

## Written bids

The machine that reads the forms makes one block for each form: number of the sale (2 bytes), paddle (2), number of lines (1), and 1 when the form was cancelled or 0 (1). Then for each line the lot (2) and the highest amount (4).

## Screen of the room

The screen is another program, which was not changed. It reads a shared memory of Windows of 72 bytes:

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | `AUBO` |
| 4 | 4 | Number of changes, which tells the screen to draw again |
| 8 | 4 | Lot |
| 12 | 4 | Amount of the bid |
| 16 | 4 | Amount that is asked |
| 20 | 4 | Paddle that has the bid |
| 24 | 48 | Title in Windows-1252, one byte for each character, up to 47, then a zero |

## Slips

The matrix printer gets one byte for each character, in the code page 850: `é` is 82 (hexadecimal), `ç` is 87, `Ç` is 80, and the frames are made with C4, B3, DA, BF, C0 and D9. A letter that the program does not know for the printer becomes a question mark.

## Results

A text in Windows-1252, lines ended by CR LF.
