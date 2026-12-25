# File of the telephone exchange

Records of 48 bytes, plain ASCII, with no separator between them.

| Offset | Size | Content |
|---:|---:|---|
| 0 | 4 | Extension |
| 4 | 6 | Day, DDMMYY |
| 10 | 4 | Start, HHMM |
| 14 | 6 | Duration, HHMMSS |
| 20 | 20 | Number, filled up with spaces |
| 40 | 5 | Pulses |
| 45 | 2 | Line |
| 47 | 1 | O for a call that goes out, I for one that comes in |
