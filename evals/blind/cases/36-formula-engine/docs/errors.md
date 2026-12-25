# What a cell shows when a formula has no result

| Text | Reason |
|---|---|
| `#DIV/0!` | a number that is not zero is divided by zero, also with DIV and MOD |
| `#NUM!` | the result is not a number (0/0, the root of a negative number) |
| `#VALUE!` | a text where a number is needed |
| `#NAME?` | a name that is neither a variable nor a formula |
| `#REF!` | formulas that call each other in a circle, or a table without a step for the number |

A part of IF that is not used does not count: `IF(QTY=0, 0, TOTAL/QTY)` is 0 when QTY is 0.
