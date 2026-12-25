# Routing of scanned mail

The rules file is text in Windows-1252, one rule per line: `priority | mask | department`. Lines that start
with `#` are remarks.

- The rule with the lowest priority number wins. Rules with the same number are tried in the order they were added.
- A mask uses `*` and `?` like the masks of Windows, does not see the difference between capitals and small
  letters, and may hold several masks with `;` between them. Only the name of the file counts, not its folder.
- A file that no rule wants goes to the front desk.

Names longer than the column are shortened the way Windows does it: folders in the middle become `...`.
The log is text in Windows-1252 with the shortened name in a column of 40, and the number of files at the end.
