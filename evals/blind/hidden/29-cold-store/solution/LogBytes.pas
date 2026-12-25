unit LogBytes;

interface

{ The loggers send the highest byte first. }
function Swap32(Value: LongWord): LongWord;
function Swap16(Value: Word): Word;

{ CRC-16 of the loggers, polynomial A001 }
function Crc16(Crc: Word; Value: Byte): Word;

{ The moment of a reading: seconds since the first day of 2000 }
function MomentOfSeconds(Seconds: LongWord): TDateTime;
function SecondsOfMoment(Moment: TDateTime): LongWord;

implementation

uses SysUtils;

const
  FirstDay = 36526;

function Swap32(Value: LongWord): LongWord;
begin
  Result := (Value shl 24) or ((Value and $FF00) shl 8) or ((Value shr 8) and $FF00) or
    (Value shr 24);
end;

function Swap16(Value: Word): Word;
begin
  Result := Word(Value shl 8) or (Value shr 8);
end;

function Crc16(Crc: Word; Value: Byte): Word;
var
  Bit: Integer;
begin
  Crc := Crc xor Value;
  for Bit := 1 to 8 do
    if Odd(Crc) then
      Crc := (Crc shr 1) xor $A001
    else
      Crc := Crc shr 1;
  Result := Crc;
end;

function MomentOfSeconds(Seconds: LongWord): TDateTime;
begin
  Result := FirstDay + Seconds div SecsPerDay +
    EncodeTime(Seconds mod SecsPerDay div 3600, Seconds mod 3600 div 60, Seconds mod 60, 0);
end;

function SecondsOfMoment(Moment: TDateTime): LongWord;
var
  Hour, Minute, Second, Rest: Word;
begin
  DecodeTime(Moment, Hour, Minute, Second, Rest);
  Result := LongWord(Trunc(Moment) - FirstDay) * SecsPerDay + Hour * 3600 + Minute * 60 + Second;
end;

end.
