# Fleet file (.flt)

Text with one property in each line; the properties of an object are in alphabetical order, and all of them are there.

```
FLEET 2
object TVehicle 1
  Bought = 38061
  Fuel = fuFlex
  Model = 'Caf'#233' Van'
  ...
end
seal 0A1B2C3D
```

- Dates are days since 30/12/1899. Numbers have a point and four decimals at most.
- Texts are between single quotes. A character that is not in space..~ is outside of them, as `#` and its code in
  Windows-1252, from 0 to 255: the euro sign is `#128`.
- The seal is the CRC-32 of the bytes of all lines before it.

# Index (.idx)

Beside the file, with the same name. For each object, in the order of the numbers, 12 bytes: number (4), position in
bytes of its first line after the line `FLEET 2` (4) and 4 zeros. Numbers have the lowest byte first.

# Price list

Text in Windows-1252, `code;description;price` in each line. The price has a point or a comma.
