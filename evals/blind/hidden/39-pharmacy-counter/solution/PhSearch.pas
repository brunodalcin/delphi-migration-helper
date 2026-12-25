unit PhSearch;

interface

uses PhTypes, PhDrugs;

function SearchByName(Table: TDrugTable; const Typed: string): TIntegerArray;
function EquivalentsOf(Table: TDrugTable; Code: Integer): TIntegerArray;

implementation

uses SysUtils, Classes, PhText, StrUtils;

procedure AddCode(var Codes: TIntegerArray; Code: Integer);
begin
  SetLength(Codes, Length(Codes) + 1);
  Codes[High(Codes)] := Code;
end;

function MatchesAll(Words: TStrings; const Name: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Words.Count - 1 do
    if not PhText.ContainsText(Words[I], Name) then
      Exit;
  Result := Words.Count > 0;
end;

{ Names that start with the first word come before the others }
function SearchByName(Table: TDrugTable; const Typed: string): TIntegerArray;
var
  Words: TStringList;
  Pass, I: Integer;
  Name, Rest: string;
begin
  Result := nil;
  Words := TStringList.Create;
  try
    Rest := Trim(Typed);
    while Rest <> '' do
    begin
      Words.Add(NextField(Rest, ' '));
      Rest := TrimLeft(Rest);
    end;
    for Pass := 1 to 2 do
      for I := 0 to Table.Count - 1 do
      begin
        Name := Table[I].Name + ' ' + Table[I].Form;
        if MatchesAll(Words, Name) and (AnsiStartsText(Words[0], Name) = (Pass = 1)) then
          AddCode(Result, Table[I].Code);
      end;
  finally
    Words.Free;
  end;
end;

{ Same substance and same form, the cheapest first }
function EquivalentsOf(Table: TDrugTable; Code: Integer): TIntegerArray;
var
  Drug: TDrug;
  I, J, Swap: Integer;
begin
  Result := nil;
  Drug := Table.Get(Code);
  if Drug.Substance = '' then
    Exit;
  for I := 0 to Table.Count - 1 do
    if (Table[I].Code <> Code) and (Table[I].Substance = Drug.Substance) and
      AnsiSameText(Table[I].Form, Drug.Form) then
      AddCode(Result, Table[I].Code);
  for I := 0 to High(Result) - 1 do
    for J := High(Result) downto I + 1 do
      if Table.Get(Result[J]).Price < Table.Get(Result[J - 1]).Price then
      begin
        Swap := Result[J];
        Result[J] := Result[J - 1];
        Result[J - 1] := Swap;
      end;
end;

end.
