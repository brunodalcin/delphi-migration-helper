unit PayHistory;

interface

uses PayTypes;

type
  THistoryEntry = record
    Code: Integer;
    Period: Integer;
    Name: string;
    Gross: Currency;
    Net: Currency;
    HourAverage: Double;
    Minutes: Integer;
  end;

  THistoryEntries = array of THistoryEntry;

procedure AppendHistory(const FileName: string; const Entries: THistoryEntries);
function ReadHistory(const FileName: string; EmployeeCode: Integer): THistoryEntries;
function AverageOfHour(const Entries: THistoryEntries): Double;
function BestMonth(const Entries: THistoryEntries): Integer;

implementation

uses SysUtils, Classes;

type
  { The 80-bit number of the old compiler, which Win64 does not have }
  TExtended10 = packed record
    Mantissa: Int64;
    SignAndExponent: Word;
  end;

  THistoryRec = packed record
    Code: Integer;
    Period: Integer;
    Name: string[30];
    Gross: Currency;
    Net: Currency;
    HourAverage: TExtended10;
    Minutes: Integer;
  end;

function PackExtended(Value: Double): TExtended10;
var
  Bits: Int64;
  Exponent: Integer;
begin
  Result.Mantissa := 0;
  Result.SignAndExponent := 0;
  Move(Value, Bits, SizeOf(Bits));
  Exponent := (Bits shr 52) and $7FF;
  if Exponent = 0 then
    Exit;
  Result.Mantissa := (Int64(1) shl 63) or ((Bits and $FFFFFFFFFFFFF) shl 11);
  Result.SignAndExponent := Exponent - 1023 + 16383;
  if Bits < 0 then
    Result.SignAndExponent := Result.SignAndExponent or $8000;
end;

function UnpackExtended(const Value: TExtended10): Double;
var
  Bits: Int64;
  Exponent: Integer;
begin
  Result := 0;
  Exponent := (Value.SignAndExponent and $7FFF) - 16383 + 1023;
  if (Value.Mantissa = 0) or (Exponent <= 0) or (Exponent >= $7FF) then
    Exit;
  Bits := (Int64(Exponent) shl 52) or ((Value.Mantissa shr 11) and $FFFFFFFFFFFFF);
  if Value.SignAndExponent and $8000 <> 0 then
    Bits := Bits or (Int64(1) shl 63);
  Move(Bits, Result, SizeOf(Result));
end;

procedure AppendHistory(const FileName: string; const Entries: THistoryEntries);
var
  F: TFileStream;
  Rec: THistoryRec;
  I: Integer;
begin
  if FileExists(FileName) then
    F := TFileStream.Create(FileName, fmOpenReadWrite or fmShareExclusive)
  else
    F := TFileStream.Create(FileName, fmCreate);
  try
    F.Seek(0, soFromEnd);
    for I := 0 to High(Entries) do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.Code := Entries[I].Code;
      Rec.Period := Entries[I].Period;
      Rec.Name := Entries[I].Name;
      Rec.Gross := Entries[I].Gross;
      Rec.Net := Entries[I].Net;
      Rec.HourAverage := PackExtended(Entries[I].HourAverage);
      Rec.Minutes := Entries[I].Minutes;
      F.WriteBuffer(Rec, SizeOf(Rec));
    end;
  finally
    F.Free;
  end;
end;

function ReadHistory(const FileName: string; EmployeeCode: Integer): THistoryEntries;
var
  F: TFileStream;
  Rec: THistoryRec;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if F.Size mod SizeOf(Rec) <> 0 then
      raise EPayError.Create('History file is damaged');
    while F.Read(Rec, SizeOf(Rec)) = SizeOf(Rec) do
    begin
      if Rec.Code <> EmployeeCode then
        Continue;
      Inc(Count);
      SetLength(Result, Count);
      Result[Count - 1].Code := Rec.Code;
      Result[Count - 1].Period := Rec.Period;
      Result[Count - 1].Name := string(Rec.Name);
      Result[Count - 1].Gross := Rec.Gross;
      Result[Count - 1].Net := Rec.Net;
      Result[Count - 1].HourAverage := UnpackExtended(Rec.HourAverage);
      Result[Count - 1].Minutes := Rec.Minutes;
    end;
  finally
    F.Free;
  end;
end;

{ Weighted by the minutes of each month }
function AverageOfHour(const Entries: THistoryEntries): Double;
var
  I, Minutes: Integer;
  Sum: Double;
begin
  Sum := 0;
  Minutes := 0;
  for I := 0 to High(Entries) do
  begin
    Sum := Sum + Entries[I].HourAverage * Entries[I].Minutes;
    Inc(Minutes, Entries[I].Minutes);
  end;
  if Minutes = 0 then
    Result := 0
  else
    Result := Sum / Minutes;
end;

function BestMonth(const Entries: THistoryEntries): Integer;
var
  I: Integer;
  Best: Currency;
begin
  Result := 0;
  Best := 0;
  for I := 0 to High(Entries) do
    if Entries[I].Net > Best then
    begin
      Best := Entries[I].Net;
      Result := Entries[I].Period;
    end;
end;

end.
