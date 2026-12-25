# Spool file

The spool file goes unchanged to a 9-pin matrix printer (Epson ESC/P). The printer uses the DOS code page of
the computer, the one that Windows calls OEM, so the text of the slips is written in that code page.

Commands used: `ESC @` reset, once at the start; `ESC E` and `ESC F` bold on and off; `SI` (15) and `DC2` (18)
condensed on and off; `FF` (12) after each slip. Lines end with CR LF, without spaces at the end.

Money is written the Brazilian way, `1.234,56`, dates as `dd/mm/yyyy`, and the month by its Portuguese name in
capitals, whatever the settings of the computer are.
