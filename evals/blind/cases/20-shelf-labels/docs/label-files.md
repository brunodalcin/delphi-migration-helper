# Files of the label printer

Numbers are little-endian. Sizes and positions are in dots.

## Font file

257 bytes: the height of the letters, then the width of each of the 256 characters of Windows-1252, one byte each.
Large text is twice as wide and twice as high.

## Label file

For each label: the byte `L` and the number of copies (1 byte), then its four texts. Each text is the byte `T`,
the position X and Y (2 bytes each), the font (1 small, 2 large) and the text itself, one byte with the size
and then its bytes in Windows-1252.

At the end: the byte `E`, the number of texts (4 bytes) and the check value (2 bytes). The check value starts at
zero and, for each byte, becomes `(check * 3 + byte) and $FFFF`. It covers the bytes `L`, the numbers of copies,
the positions, the fonts and the texts with their sizes, not the bytes `T` and `E`. The printer refuses a file
with another check value.

## Layout

The label has three rows of the same height. First row: name of the product in the center. Second row: price in
large letters at the right. Third row: code at the left and place in the shop at the right. Texts stay 4 dots away
from the edges and in the middle of the height of their row. A text that is too wide starts at the left margin.
