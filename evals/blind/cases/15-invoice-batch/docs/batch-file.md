# Batch file for the tax office

All numbers are little-endian. A text is its size in bytes as a 4-byte integer and then its bytes.

| Content | Type |
|---|---|
| sign, the bytes `NFB1` | 4 bytes |
| number of invoices | integer, 4 bytes |
| for each invoice: | |
| - number | integer, 4 bytes |
| - date of issue | Delphi date, 8 bytes |
| - total in cents | integer, 8 bytes |
| - tax number of the customer, 14 digits | text |
| - name of the customer, in Windows-1252 | text |
| - the invoice as XML, in UTF-8 as its header says | text |
| Adler-32 of everything before it | 4 bytes |

The tax office answers with a receipt that repeats the Adler-32 in hexadecimal. `SaveBatch` returns it, so the
user can compare both. Batches with a wrong value are refused there.
