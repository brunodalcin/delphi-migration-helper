unit SmBookFile;

interface

uses SmTypes, SmResult;

type
  TBookEntry = record
    Year: Integer;
    Number: Integer;
    Name: string;
    General: Currency;
    Outcome: TOutcome;
  end;

  TBookEntries = array of TBookEntry;

procedure SaveToBook(const FileName: string; Year: Integer; Results: array of TYearResult);
function ReadBook(const FileName: string; Number: Integer): TBookEntries;

implementation

uses SysUtils, SmText;

type
  TBookRec = packed record
    Year: SmallInt;
    Number: Integer;
    Name: array[1..40] of Char;
    ClassName: array[1..4] of Char;
    General: SmallInt;
    Outcome: Char;
    Absences: Byte;
  end;

  TBookFile = file of TBookRec;

procedure Put(var Place: array of Char; const S: string);
var
  I: Integer;
begin
  for I := 0 to High(Place) do
    if I < Length(S) then
      Place[I] := S[I + 1]
    else
      Place[I] := ' ';
end;

procedure SaveToBook(const FileName: string; Year: Integer; Results: array of TYearResult);
var
  F: TBookFile;
  Rec: TBookRec;
  I: Integer;
begin
  AssignFile(F, FileName);
  if FileExists(FileName) then
  begin
    Reset(F);
    Seek(F, FileSize(F));
  end
  else
    Rewrite(F);
  try
    for I := 0 to High(Results) do
    begin
      Rec.Year := Year;
      Rec.Number := Results[I].Student.Number;
      Put(Rec.Name, Results[I].Student.Name);
      Put(Rec.ClassName, Results[I].Student.Group);
      Rec.General := Round(Results[I].General * 100);
      Rec.Outcome := OutcomeLetters[Results[I].Outcome];
      Rec.Absences := Results[I].Absences;
      Write(F, Rec);
    end;
  finally
    CloseFile(F);
  end;
end;

function ReadBook(const FileName: string; Number: Integer): TBookEntries;
var
  F: TBookFile;
  Rec: TBookRec;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Read(F, Rec);
      if Rec.Number <> Number then
        Continue;
      Inc(Count);
      SetLength(Result, Count);
      Result[Count - 1].Year := Rec.Year;
      Result[Count - 1].Number := Rec.Number;
      Result[Count - 1].Name := TrimRight(Rec.Name);
      Result[Count - 1].General := Rec.General;
      Result[Count - 1].General := Result[Count - 1].General / 100;
      Result[Count - 1].Outcome := OutcomeOf(Rec.Outcome);
    end;
  finally
    CloseFile(F);
  end;
end;

end.
