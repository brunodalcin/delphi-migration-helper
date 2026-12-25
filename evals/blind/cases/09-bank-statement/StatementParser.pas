unit StatementParser;

interface

uses StatementTypes;

procedure ParseStatement(const FileName: string; Statement: TStatement);

implementation

uses LineReader, SysUtils, Classes;

const
  LineSize = 60;

function ParseCents(const Text: string): Int64;
begin
  Result := StrToInt64(Trim(Copy(Text, 2, MaxInt)));
  if Text[1] = 'D' then
    Result := -Result
  else if Text[1] <> 'C' then
    raise EStatementError.CreateFmt('Invalid sign %s', [Text[1]]);
end;

function ParseDate(const Text: string): TDateTime;
begin
  Result := EncodeDate(StrToInt(Copy(Text, 1, 4)), StrToInt(Copy(Text, 5, 2)),
    StrToInt(Copy(Text, 7, 2)));
end;

procedure ParseLine(const Line: string; Statement: TStatement);
var
  Movement: TMovement;
begin
  case Line[1] of
    '0':
      begin
        Statement.Account := Trim(Copy(Line, 2, 12));
        Statement.OpeningCents := ParseCents(Copy(Line, 14, 14));
      end;
    '1':
      begin
        Movement := Statement.Add;
        Movement.Date := ParseDate(Copy(Line, 2, 8));
        Movement.Description := TrimRight(Copy(Line, 10, 37));
        Movement.Cents := ParseCents(Copy(Line, 47, 14));
      end;
    '9': Statement.ClosingCents := ParseCents(Copy(Line, 14, 14));
  end;
end;

procedure ParseStatement(const FileName: string; Statement: TStatement);
var
  F: TFileStream;
  Reader: TStreamReader;
  Line: string;
begin
  Statement.Clear;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Reader := TStreamReader.Create(F);
    try
      while Reader.NextLine(Line) do
      begin
        if Length(Line) <> LineSize then
          raise EStatementError.CreateFmt('Line %d has %d characters',
            [Reader.LineNumber, Length(Line)]);
        ParseLine(Line, Statement);
      end;
    finally
      Reader.Free;
    end;
  finally
    F.Free;
  end;
end;

end.
