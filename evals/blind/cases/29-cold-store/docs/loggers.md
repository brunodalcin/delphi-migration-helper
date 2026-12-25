# Frames

`02` address (1) command (1) length of the data (1) data, CRC (2), `03`

Numbers have the highest byte first. The CRC is CRC-16 (polynomial A001, first value FFFF) of the bytes from the address
to the end of the data. A frame can have any byte in the data, `02` and `03` too. What is between frames is noise.

| Command | Direction | Data |
|---|---|---|
| `R` | to the logger | number (4) of the first reading that is asked for |
| `T` | to the logger | clock: seconds (4) since 1/1/2000 |
| `D` | from the logger | number (4) of the first reading, then for each reading: seconds since 1/1/2000 (4), tenths of a degree with sign (2), flags (1): 1 door open, 2 fault of the probe, and a byte without use |
| `N` | from the logger | name of the place, in Windows-1252 |

A reading that was received already, by its number, is not taken again.
