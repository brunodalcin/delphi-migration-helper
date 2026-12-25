# Message for the hospital

HL7 version 2.4 in UTF-8, without a byte order mark. Every segment ends with one CR (0D), with no LF.

`MSH`, `PID` (id and name), `OBR` (sample) and one `OBX` for each result: number, `NM`, test and title, value, units,
range, flag (`L`, `H`, `LL`, `HH` or nothing).
