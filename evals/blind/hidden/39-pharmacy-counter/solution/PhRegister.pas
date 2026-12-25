unit PhRegister;

interface

type
  TRegisterEntry = record
    Day: TDateTime;
    DrugCode: Integer;
    Quantity: Integer;
    Batch: string;
    Patient: string;
    Licence: string;
  end;

procedure AppendEntry(const FileName: string; const Entry: TRegisterEntry);
function RegisterIsIntact(const FileName: string): Boolean;
function RegisterTotal(const FileName: string; DrugCode: Integer): Integer;

implementation

uses SysUtils, Classes, PhText, PhDates;

const
  SealStart = $1D0F;
  SealWidth = 4;

{ CRC of 16 bits, polynomial $1021 }
function AddToSeal(Seal: Word; const Text: AnsiString): Word;
var
  P: PByte;
  I, Bit: Integer;
begin
  Result := Seal;
  P := PByte(PAnsiChar(Text));
  for I := 1 to Length(Text) do
  begin
    Result := Result xor (P^ shl 8);
    for Bit := 1 to 8 do
      if Result and $8000 <> 0 then
        Result := Word(Result shl 1) xor $1021
      else
        Result := Word(Result shl 1);
    Inc(P);
  end;
end;

function EntryLine(const Entry: TRegisterEntry): string;
begin
  Result := IntToStr(DayNumber(Entry.Day)) + '|' + ZeroFill(Entry.DrugCode, 6) + '|' +
    ZeroFill(Entry.Quantity, 4) + '|' + Entry.Batch + '|' + Entry.Patient + '|' +
    Entry.Licence + '|';
end;

function LoadLines(const FileName: string): TStringList;
begin
  Result := TStringList.Create;
  try
    if FileExists(FileName) then
      Result.LoadFromFile(FileName);
  except
    Result.Free;
    raise;
  end;
end;

function SealOf(const Line: string): string;
begin
  Result := Copy(Line, Length(Line) - SealWidth + 1, SealWidth);
end;

{ The seal of each line goes on from the seal of the line before }
procedure AppendEntry(const FileName: string; const Entry: TRegisterEntry);
var
  Lines: TStringList;
  F: TFileStream;
  Seal: Word;
  Line: AnsiString;
begin
  Seal := SealStart;
  Lines := LoadLines(FileName);
  try
    if Lines.Count > 0 then
      Seal := StrToInt('$' + SealOf(Lines[Lines.Count - 1]));
  finally
    Lines.Free;
  end;
  Line := AnsiString(EntryLine(Entry));
  Line := Line + AnsiString(IntToHex(AddToSeal(Seal, Line), SealWidth)) + #13#10;
  if FileExists(FileName) then
    F := TFileStream.Create(FileName, fmOpenReadWrite or fmShareExclusive)
  else
    F := TFileStream.Create(FileName, fmCreate);
  try
    F.Seek(0, soFromEnd);
    F.WriteBuffer(PAnsiChar(Line)^, Length(Line));
  finally
    F.Free;
  end;
end;

function RegisterIsIntact(const FileName: string): Boolean;
var
  Lines: TStringList;
  I: Integer;
  Seal: Word;
  Body: string;
begin
  Result := False;
  Seal := SealStart;
  Lines := LoadLines(FileName);
  try
    for I := 0 to Lines.Count - 1 do
    begin
      Body := Copy(Lines[I], 1, Length(Lines[I]) - SealWidth);
      Seal := AddToSeal(Seal, AnsiString(Body));
      if SealOf(Lines[I]) <> IntToHex(Seal, SealWidth) then
        Exit;
    end;
    Result := True;
  finally
    Lines.Free;
  end;
end;

function RegisterTotal(const FileName: string; DrugCode: Integer): Integer;
var
  Lines: TStringList;
  I: Integer;
  Line: string;
begin
  Result := 0;
  Lines := LoadLines(FileName);
  try
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      NextField(Line, '|');
      if StrToIntDef(NextField(Line, '|'), 0) = DrugCode then
        Inc(Result, StrToIntDef(NextField(Line, '|'), 0));
    end;
  finally
    Lines.Free;
  end;
end;

end.
