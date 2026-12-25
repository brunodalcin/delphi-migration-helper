# Orders for the analyzer

Bytes for the serial port, text in Windows-1252. For each sample: ENQ (05), four frames, EOT (04).

A frame is STX (02), its number (1, 2, 3...), a record with CR (0D) at the end, ETX (03), two check digits, CR LF.
The check digits are the sum of all bytes after STX up to and with ETX, modulo 256, in hexadecimal capitals. Frames
that come from the analyzer have the same form; ETB (17) takes the place of ETX when the record goes on in the next
frame.

Records: `H|\^&|||HOST`, `P|1|sample||name`, `O|1|sample||^^^test\^^^test|R` and `L|1|N`. In names, `&` is written
as `&E&`, `|` as `&F&` and `^` as `&S&`.
