unit SqlText;

interface

uses RowTypes;

function SqlValue(const Value: Variant): string;
function UpdateCommand(Row: TRow): string;
function InsertCommand(Row: TRow): string;
function DeleteCommand(Row: TRow): string;

implementation

uses SysUtils, Variants;

function NumberText(Value: Double; Decimals: Integer): string;
begin
  Str(Value:0:Decimals, Result);
end;

function SqlValue(const Value: Variant): string;
begin
  case VarType(Value) of
    varEmpty, varNull:
      Result := 'NULL';
    varString, varUString, varOleStr:
      Result := QuotedStr(TrimRight(Value));
    varDate:
      Result := QuotedStr(FormatDateTime('yyyymmdd hh":"nn":"ss', VarToDateTime(Value)));
    varBoolean:
      if Value then
        Result := '1'
      else
        Result := '0';
    varCurrency:
      Result := NumberText(Value, 2);
    varSingle, varDouble:
      Result := NumberText(Value, 4);
  else
    Result := VarToStr(Value);
  end;
end;

function KeyCondition(Row: TRow): string;
var
  I: Integer;
begin
  if not Row.HasKey then
    raise ERowError.CreateFmt('Table %s has no key', [Row.Table]);
  Result := '';
  for I := 0 to Row.Count - 1 do
    if Row[I].IsKey then
    begin
      if Result <> '' then
        Result := Result + ' AND ';
      Result := Result + Row[I].Name + ' = ' + SqlValue(Row[I].Value);
    end;
  Result := ' WHERE ' + Result;
end;

function UpdateCommand(Row: TRow): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Row.Count - 1 do
    if not Row[I].IsKey then
    begin
      if Result <> '' then
        Result := Result + ', ';
      Result := Result + Row[I].Name + ' = ' + SqlValue(Row[I].Value);
    end;
  Result := 'UPDATE ' + Row.Table + ' SET ' + Result + KeyCondition(Row);
end;

function InsertCommand(Row: TRow): string;
var
  Names, Values: string;
  I: Integer;
begin
  Names := '';
  Values := '';
  for I := 0 to Row.Count - 1 do
  begin
    if I > 0 then
    begin
      Names := Names + ', ';
      Values := Values + ', ';
    end;
    Names := Names + Row[I].Name;
    Values := Values + SqlValue(Row[I].Value);
  end;
  Result := 'IF @@ROWCOUNT = 0 INSERT INTO ' + Row.Table + ' (' + Names + ') VALUES (' +
    Values + ')';
end;

function DeleteCommand(Row: TRow): string;
begin
  Result := 'DELETE FROM ' + Row.Table + KeyCondition(Row);
end;

end.
