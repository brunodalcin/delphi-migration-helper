unit Replication;

interface

procedure ClearScript;
procedure PutCustomer(Code: Integer; const Name, City: string; Credit: Currency;
  Since: TDateTime; Blocked: Boolean);
procedure PutPhone(Customer: Integer; const Kind, Number: string; Extension: Integer);
procedure PutDiscount(const Family: string; Percent: Double; Starts: TDateTime);
procedure DropCustomer(Code: Integer);
procedure DropPhone(Customer: Integer; const Kind: string);
function ScriptCount: Integer;
function ScriptLine(Index: Integer): string;
procedure SaveScript(const FileName: string);
procedure LoadScript(const FileName: string);

implementation

uses Classes, Variants, RowTypes, SqlText, ScriptFile;

var
  Script: TStringList;

procedure ClearScript;
begin
  Script.Clear;
end;

procedure PutRow(Row: TRow);
begin
  Script.Add(UpdateCommand(Row));
  Script.Add(InsertCommand(Row));
end;

procedure PutCustomer(Code: Integer; const Name, City: string; Credit: Currency;
  Since: TDateTime; Blocked: Boolean);
var
  Row: TRow;
begin
  Row := TRow.Create('Customer');
  try
    Row.AddKey('Code', Code);
    Row.AddField('Name', Name);
    if City = '' then
      Row.AddField('City', Null)
    else
      Row.AddField('City', City);
    Row.AddField('Credit', Credit);
    Row.AddField('Since', Since);
    Row.AddField('Blocked', Blocked);
    PutRow(Row);
  finally
    Row.Free;
  end;
end;

procedure PutPhone(Customer: Integer; const Kind, Number: string; Extension: Integer);
var
  Row: TRow;
begin
  Row := TRow.Create('Phone');
  try
    Row.AddKey('Customer', Customer);
    Row.AddKey('Kind', Kind);
    Row.AddField('Number', Number);
    if Extension > 0 then
      Row.AddField('Extension', Extension);
    PutRow(Row);
  finally
    Row.Free;
  end;
end;

procedure PutDiscount(const Family: string; Percent: Double; Starts: TDateTime);
var
  Row: TRow;
begin
  Row := TRow.Create('Discount');
  try
    Row.AddKey('Family', Family);
    Row.AddField('Percentage', Percent);
    Row.AddField('Starts', Starts);
    PutRow(Row);
  finally
    Row.Free;
  end;
end;

procedure DropCustomer(Code: Integer);
var
  Row: TRow;
begin
  Row := TRow.Create('Customer');
  try
    Row.AddKey('Code', Code);
    Script.Add(DeleteCommand(Row));
  finally
    Row.Free;
  end;
end;

procedure DropPhone(Customer: Integer; const Kind: string);
var
  Row: TRow;
begin
  Row := TRow.Create('Phone');
  try
    Row.AddKey('Customer', Customer);
    Row.AddKey('Kind', Kind);
    Script.Add(DeleteCommand(Row));
  finally
    Row.Free;
  end;
end;

function ScriptCount: Integer;
begin
  Result := Script.Count;
end;

function ScriptLine(Index: Integer): string;
begin
  Result := Script[Index];
end;

procedure SaveScript(const FileName: string);
begin
  WriteScriptFile(FileName, Script);
end;

procedure LoadScript(const FileName: string);
begin
  ReadScriptFile(FileName, Script);
end;

initialization
  Script := TStringList.Create;

finalization
  Script.Free;

end.
