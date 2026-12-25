# Member file

Text in Windows-1252, one line per member in the order of their numbers, with five fields between `;`:

1. number of the member
2. name
3. seal of the password: the MD5 of `number:password`, in 32 small hexadecimal digits. The text is taken in
   Windows-1252, as the gate reads it from the keypad
4. wrong passwords since the last good one; three of them block the member
5. note of the front desk, each byte of its Windows-1252 text mixed with `$D5` by an exclusive or

The computer at the gate reads the same file with the old program.
