# File of orders

`BOX1`, then the orders without a separator. Numbers have the lowest byte first. A text is its size in 2 bytes and
then its bytes in Windows-1252.

Each order: number (4), show (4), buyer (text), mail address (text), state (1: 0 paid, 1 cancelled), number of
seats (2), and for each seat row (1), number (1), kind (1: 0 normal, 1 student, 2 child, 3 free) and cents (4).
