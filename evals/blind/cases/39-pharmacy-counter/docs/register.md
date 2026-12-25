# Register of controlled drugs

A text file in Windows-1252 that the inspectors also read. One line for each batch that left the pharmacy, ended by CR LF:

    20040318|000310|0002|L88|José Gonçalves|45210|1A2B

Day, drug, quantity, batch, patient, licence of the doctor and the seal. The seal is a CRC of 16 bits (polynomial 1021, most significant bit first) of the bytes of the line up to the last bar. The first line starts from 1D0F and each other line starts from the seal of the line before.
