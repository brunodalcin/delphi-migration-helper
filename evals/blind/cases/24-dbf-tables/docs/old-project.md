# The old project

Compiled with Delphi 7 from a project that started in Delphi 3. Options in `dbftables.cfg`:

```
-$A8 -$B- -$C+ -$D+ -$E- -$F- -$G+ -$H+ -$I+ -$J+ -$K- -$L+ -$M- -$N+ -$O+ -$P+ -$Q- -$R- -$S- -$T- -$U- -$V+
-$W- -$X+ -$YD -$Z1
```

# Index file

| Content | Size |
|---|---:|
| Signature `NDX1` | 4 |
| Size of the key | 2 |
| Number of keys | 4 |
| Name of the field: one byte with the length and ten characters | 11 |

Then, in the order of the keys: number of the record (4 bytes) and key, filled up with spaces.
