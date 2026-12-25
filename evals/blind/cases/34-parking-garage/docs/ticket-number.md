# Number of a ticket

Eleven digits: ten for the hidden serial number and one check digit. Tickets of the old version stay valid.

The serial number, a number of 32 bits, is combined with `5A17C3E9` (hexadecimal) by exclusive or, and then its bits
turn to the left `3 + garage mod 19` places. The result is written in decimal with ten digits.

For the check digit the digits are added; the first, third, fifth, seventh and ninth count three times. The check
digit completes the sum to a multiple of ten.
