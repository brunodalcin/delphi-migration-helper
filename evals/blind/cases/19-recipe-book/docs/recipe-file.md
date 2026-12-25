# Recipe file

The kitchens of all restaurants exchange this file. Numbers are little-endian; a text is one byte with its size
and then its bytes in Windows-1252.

- the bytes `REC1`
- number of recipes, 4 bytes
- for each recipe: code (4 bytes), title (text), portions (4 bytes), number of ingredients (4 bytes)
- for each ingredient: name (text), measure (4 bytes), amount in thousandths (8 bytes)

Measures: 1 kg, 2 g, 3 l, 4 ml, 5 un.

# Shopping lines

The amount for the portions asked, rounded to the thousandth, then the measure and the name. Less than one
kilogram or liter goes in grams or milliliters.
