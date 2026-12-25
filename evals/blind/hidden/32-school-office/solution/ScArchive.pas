unit ScArchive;

interface

uses ScTypes;

type
  TYearResult = record
    SchoolYear: Integer;
    Number: Integer;
    Name: string;
    Klass: string;
    Outcome: TOutcome;
    Average: Integer;
    Place: Integer;
  end;

  TYearResults = array of TYearResult;

{ The archive of the results of all years. The layout is in docs/archive-file.md }
procedure AppendResults(const FileName: string; const Results: TYearResults);
function ReadResults(const FileName: string; Number: Integer): TYearResults;

implementation

uses SysUtils;

type
  TArchiveRec = packed record
    SchoolYear: Word;
    Number: Integer;
    Name: array[0..35] of AnsiChar;
    Klass: array[0..3] of AnsiChar;
    Outcome: AnsiChar;
    Average: SmallInt;
    Place: Byte;
  end;

  TArchiveFile = file of TArchiveRec;

{ The field was cleared before and keeps a zero at the end. }
procedure PutText(var Field: array of AnsiChar; const Text: string);
var
  Bytes: AnsiString;
begin
  Bytes := Copy(AnsiString(Text), 1, High(Field));
  if Bytes <> '' then
    Move(Bytes[1], Field[0], Length(Bytes));
end;

procedure AppendResults(const FileName: string; const Results: TYearResults);
var
  F: TArchiveFile;
  Rec: TArchiveRec;
  I: Integer;
begin
  AssignFile(F, FileName);
  if FileExists(FileName) then
    Reset(F)
  else
    Rewrite(F);
  try
    Seek(F, FileSize(F));
    for I := 0 to High(Results) do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.SchoolYear := Results[I].SchoolYear;
      Rec.Number := Results[I].Number;
      PutText(Rec.Name, Results[I].Name);
      PutText(Rec.Klass, Results[I].Klass);
      Rec.Outcome := AnsiChar(OutcomeLetters[Results[I].Outcome]);
      Rec.Average := Results[I].Average;
      Rec.Place := Results[I].Place;
      Write(F, Rec);
    end;
  finally
    CloseFile(F);
  end;
end;

function OutcomeOfLetter(Letter: Char): TOutcome;
begin
  for Result := Low(TOutcome) to High(TOutcome) do
    if OutcomeLetters[Result] = Letter then
      Exit;
  raise ESchoolError.Create('The archive is damaged');
end;

function ReadResults(const FileName: string; Number: Integer): TYearResults;
var
  F: TArchiveFile;
  Rec: TArchiveRec;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  FileMode := 0;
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
      Result[Count - 1].SchoolYear := Rec.SchoolYear;
      Result[Count - 1].Number := Rec.Number;
      Result[Count - 1].Name := string(PAnsiChar(@Rec.Name));
      Result[Count - 1].Klass := string(PAnsiChar(@Rec.Klass));
      Result[Count - 1].Outcome := OutcomeOfLetter(Char(Rec.Outcome));
      Result[Count - 1].Average := Rec.Average;
      Result[Count - 1].Place := Rec.Place;
    end;
  finally
    CloseFile(F);
    FileMode := 2;
  end;
end;

end.
