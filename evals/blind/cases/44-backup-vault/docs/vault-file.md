# Vault file

Numbers have the low byte first. The program for Linux reads and writes the same files.

## Head, 24 bytes

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | `BVLT` |
| 4 | 2 | Version, 2 |
| 6 | 2 | 1 when the data is hidden with a password, or 0 |
| 8 | 4 | Salt |
| 12 | 4 | Check of the password |
| 16 | 4 | Number of files in the catalog |
| 20 | 4 | Place of the catalog |

## Data

The data of the files, one after the other, packed (LZSS: window of 4096 bytes, pieces of 3 to 18 bytes) or stored when packing does not help. With a password, the data is then hidden with a stream of bytes. The key has 16 bytes and is made from the bytes of the password in Windows-1252.

## Catalog

For each file: the byte EE, the path (size in 4 bytes and one byte for each character, in Windows-1252), the day as year * 10000 + month * 100 + day, the size, the size in the vault, the CRC-32 of the file, one byte with the method (0 stored, 1 packed), the place of the data, and one byte that is 1 when the file was deleted. At the end, 4 bytes with the size of the catalog before them.
