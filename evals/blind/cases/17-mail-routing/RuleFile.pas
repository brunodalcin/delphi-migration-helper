unit RuleFile;

interface

uses RuleTypes;

procedure ReadRules(const FileName: string; Rules: TRuleList);

implementation

uses SysUtils, Classes;

function NextPart(var Line: string): string;
var
  P: Integer;
begin
  P := Pos('|', Line);
  if P = 0 then
    P := Length(Line) + 1;
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

procedure ReadRules(const FileName: string; Rules: TRuleList);
var
  Lines: TStringList;
  Line, Mask: string;
  Priority, I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if (Line = '') or (Line[1] = '#') then
        Continue;
      Priority := StrToIntDef(NextPart(Line), -1);
      if Priority < 0 then
        raise ERuleError.CreateFmt('Line %d has no priority', [I + 1]);
      Mask := NextPart(Line);
      Rules.Add(TRule.Create(Priority, Mask, NextPart(Line)));
    end;
  finally
    Lines.Free;
  end;
end;

end.
