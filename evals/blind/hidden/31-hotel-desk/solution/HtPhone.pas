unit HtPhone;

interface

uses HtTypes;

{ Reads the file of the telephone exchange. The layout is in docs/exchange-file.md }
function ReadCalls(const FileName: string): TPhoneCalls;
function CallPrice(const Call: TPhoneCall): Currency;

implementation

uses SysUtils, Classes, HtText;

const
  CallSize = 48;
  PulsePrice = 0.1175;
  Surcharge = 25;

function DigitsAt(const Text: string; Start, Count: Integer): Integer;
var
  Part: string;
begin
  Part := Copy(Text, Start, Count);
  if not OnlyDigits(Part) then
    raise EHotelError.CreateFmt('Exchange file: digits expected, not "%s"', [Part]);
  Result := StrToInt(Part);
end;

function ParseCall(const Text: string): TPhoneCall;
begin
  Result.Extension := DigitsAt(Text, 1, 4);
  Result.Start := EncodeDate(2000 + DigitsAt(Text, 9, 2), DigitsAt(Text, 7, 2),
    DigitsAt(Text, 5, 2)) + EncodeTime(DigitsAt(Text, 11, 2), DigitsAt(Text, 13, 2), 0, 0);
  Result.Seconds := DigitsAt(Text, 15, 2) * 3600 + DigitsAt(Text, 17, 2) * 60 +
    DigitsAt(Text, 19, 2);
  Result.Number := Trim(Copy(Text, 21, 20));
  Result.Pulses := DigitsAt(Text, 41, 5);
  Result.Outgoing := Text[48] = 'O';
end;

function ReadCalls(const FileName: string): TPhoneCalls;
var
  F: TFileStream;
  Buffer: array[0..CallSize - 1] of AnsiChar;
  Text: string;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if F.Size mod CallSize <> 0 then
      raise EHotelError.Create('Exchange file is incomplete');
    while F.Read(Buffer, SizeOf(Buffer)) = SizeOf(Buffer) do
    begin
      SetString(Text, Buffer, CallSize);
      Inc(Count);
      SetLength(Result, Count);
      Result[Count - 1] := ParseCall(Text);
    end;
  finally
    F.Free;
  end;
end;

{ Calls that come in, and calls inside the house, cost nothing. }
function CallPrice(const Call: TPhoneCall): Currency;
begin
  Result := 0;
  if not Call.Outgoing or (Length(Call.Number) <= 4) then
    Exit;
  Result := Call.Pulses * PulsePrice;
  Result := RoundCents(Result + Result * Surcharge / 100);
end;

end.
