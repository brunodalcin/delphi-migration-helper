# Settings file

Text file in Windows-1252, lines end in CR LF.

- First line: `[sealed settings]`
- One line per setting: `name=value`. A secret has `*` before its name, and its value is in hexadecimal: two digits for each byte of the Windows-1252 text, after the xor with the terminal key.
- Last line: `seal=` and 8 hexadecimal digits. The seal is calculated from the bytes of the setting lines, without the line ends.

The terminals in the shops run the old version. They refuse a file whose first line or seal is wrong.
