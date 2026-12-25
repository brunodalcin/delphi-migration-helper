# Files of the days

`<name of the place> <yyyy-mm-dd>.log`, as in `Truck 7 2004-03-15.log`. The characters that Windows does not take in a
file name become `-`. Each line is a reading: moment, tenths of a degree or `fault`, and `open` or `-` for the door,
with semicolons between them:

```
2004-03-15 08:10:00;-184;-
```

# List of places

`address;name;lowest;highest;tolerance;next reading`, the limits in tenths of a degree and the tolerance in minutes.
