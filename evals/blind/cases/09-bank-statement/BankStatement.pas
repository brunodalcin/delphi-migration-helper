unit BankStatement;

interface

procedure ImportStatement(const FileName: string);
function StatementAccount: string;
function MovementCount: Integer;
function MovementText(Index: Integer): string;
function IsBalanced: Boolean;
function FindMovement(const Text: string): Integer;
procedure ExportLedger(const FileName: string);

implementation

uses SysUtils, StatementTypes, StatementParser, LedgerExport;

var
  Statement: TStatement;

function CentsToText(Cents: Int64): string;
var
  Digits: string;
begin
  Digits := Format('%.3d', [Abs(Cents)]);
  Result := Copy(Digits, 1, Length(Digits) - 2) + '.' + Copy(Digits, Length(Digits) - 1, 2);
  if Cents < 0 then
    Result := '-' + Result;
end;

procedure ImportStatement(const FileName: string);
begin
  ParseStatement(FileName, Statement);
end;

function StatementAccount: string;
begin
  Result := Statement.Account;
end;

function MovementCount: Integer;
begin
  Result := Statement.Count;
end;

function MovementText(Index: Integer): string;
var
  Movement: TMovement;
begin
  if (Index < 0) or (Index >= Statement.Count) then
    raise EStatementError.CreateFmt('There is no movement %d', [Index]);
  Movement := Statement[Index];
  Result := FormatDateTime('yyyy-mm-dd', Movement.Date) + ' ' + Movement.Description + ' ' +
    CentsToText(Movement.Cents);
end;

function IsBalanced: Boolean;
begin
  Result := Statement.CalculatedCents = Statement.ClosingCents;
end;

function FindMovement(const Text: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Statement.Count - 1 do
    if Pos(AnsiUpperCase(Text), AnsiUpperCase(Statement[I].Description)) > 0 then
    begin
      Result := I;
      Exit;
    end;
end;

procedure ExportLedger(const FileName: string);
begin
  WriteLedger(FileName, Statement);
end;

initialization
  Statement := TStatement.Create;

finalization
  Statement.Free;

end.
