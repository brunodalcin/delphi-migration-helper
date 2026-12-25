# Room file

Text in Windows-1252. Each room starts with its number between brackets, then one line per setting,
in alphabetical order, with the name of the setting, `=` and its value:

```
[101]
Extras=[exBalcony,exSafe]
Floor=1
Kind=rkDouble
Rate=189.90
Remark=near the lift
Smoking=smForbidden
Title=Garden
Wing=B
```

`Rate` has two decimals and a point. `Extras` is always written, `[]` when there are none. A text that is empty
has no line. The same names and values are used by `SetRoomText` and `RoomText`.
