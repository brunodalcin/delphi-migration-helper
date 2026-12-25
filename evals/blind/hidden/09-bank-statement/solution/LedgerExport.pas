unit LedgerExport;

interface

uses StatementTypes;

procedure WriteLedger(const FileName: string; Statement: TStatement);

implementation

uses SysUtils;

const
  DescriptionSize = 37;

procedure WriteLedger(const FileName: string; Statement: TStatement);
var
  F: file;
  I: Integer;
  Line: AnsiString;
  Movement: TMovement;
begin
  AssignFile(F, FileName);
  Rewrite(F, 1);
  try
    for I := 0 to Statement.Count - 1 do
    begin
      Movement := Statement[I];
      Line := AnsiString(Format('%-12s%s%-*s%14d', [Statement.Account,
        FormatDateTime('yyyymmdd', Movement.Date), DescriptionSize, Movement.Description,
        Movement.Cents])) + #13#10;
      BlockWrite(F, Line[1], Length(Line));
    end;
  finally
    CloseFile(F);
  end;
end;

end.
