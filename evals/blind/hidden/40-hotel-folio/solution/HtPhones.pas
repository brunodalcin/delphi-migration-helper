unit HtPhones;

interface

type
  TPhoneCall = record
    Extension: Integer;
    Day: Integer;
    Minute: Integer;
    Seconds: Integer;
    Number: string;
  end;

  TPhoneCalls = array of TPhoneCall;

function ReadCalls(const FileName: string): TPhoneCalls;
function CallPrice(const Call: TPhoneCall): Currency;

implementation

uses SysUtils, HtTypes;

const
  { The exchange writes 40 characters for each call and nothing between them }
  CallSize = 40;
  LocalCents = 12;
  LongCents = 85;
  ForeignCents = 390;

function Part(const Buffer: array of AnsiChar; Start, Count: Integer): string;
var
  Text: AnsiString;
begin
  SetString(Text, PAnsiChar(@Buffer[Start]), Count);
  Result := Trim(string(Text));
end;

function DecodeCall(const Buffer: array of AnsiChar): TPhoneCall;
begin
  Result.Extension := StrToIntDef(Part(Buffer, 0, 4), 0);
  Result.Day := DayOf(StrToInt(Part(Buffer, 4, 4)), StrToInt(Part(Buffer, 8, 2)),
    StrToInt(Part(Buffer, 10, 2)));
  Result.Minute := StrToInt(Part(Buffer, 12, 2)) * 60 + StrToInt(Part(Buffer, 14, 2));
  Result.Seconds := StrToInt(Part(Buffer, 16, 5));
  Result.Number := Part(Buffer, 21, 18);
end;

function ReadCalls(const FileName: string): TPhoneCalls;
var
  F: file;
  Buffer: array[0..CallSize - 1] of AnsiChar;
  Got, Count: Integer;
begin
  Result := nil;
  Count := 0;
  AssignFile(F, FileName);
  FileMode := 0;
  Reset(F, 1);
  try
    repeat
      BlockRead(F, Buffer, SizeOf(Buffer), Got);
      if Got < SizeOf(Buffer) then
        Break;
      { Calls that nobody answered have an X at the end }
      if Buffer[CallSize - 1] = 'X' then
        Continue;
      Inc(Count);
      SetLength(Result, Count);
      Result[Count - 1] := DecodeCall(Buffer);
    until False;
  finally
    CloseFile(F);
  end;
end;

{ Every minute that starts is paid; from 20:00 to 7:59 long distance costs half }
function CallPrice(const Call: TPhoneCall): Currency;
var
  Minutes, Cents: Integer;
begin
  Minutes := (Call.Seconds + 59) div 60;
  if Copy(Call.Number, 1, 2) = '00' then
    Cents := ForeignCents
  else if Copy(Call.Number, 1, 1) = '0' then
  begin
    Cents := LongCents;
    if (Call.Minute >= 20 * 60) or (Call.Minute < 8 * 60) then
      Cents := (Cents + 1) div 2;
  end
  else
    Cents := LocalCents;
  Result := CentsToMoney(Minutes * Cents);
end;

end.
