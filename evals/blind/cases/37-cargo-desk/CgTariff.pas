unit CgTariff;

interface

uses Classes;

type
  { Duty rates in tenths of a percent, by the first digits of the code of the goods }
  TTariff = class
  private
    FRules: TList;
    procedure Clear;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function RateOf(const Code: string; Area: Char): Integer;
  end;

implementation

uses SysUtils, CgTypes;

type
  TRule = class
    Prefix: string;
    Rate: Integer;
    Preference: Integer;
  end;

constructor TTariff.Create;
begin
  inherited Create;
  FRules := TList.Create;
end;

destructor TTariff.Destroy;
begin
  Clear;
  FRules.Free;
  inherited Destroy;
end;

procedure TTariff.Clear;
var
  I: Integer;
begin
  for I := 0 to FRules.Count - 1 do
    TRule(FRules[I]).Free;
  FRules.Clear;
end;

{ first digits;rate;rate with preference }
procedure TTariff.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Rule: TRule;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Rule := TRule.Create;
      FRules.Add(Rule);
      Rule.Prefix := NextField(Line);
      Rule.Rate := StrToInt(NextField(Line));
      Rule.Preference := StrToIntDef(NextField(Line), Rule.Rate);
    end;
  finally
    Lines.Free;
  end;
end;

{ The rule with the most digits wins. }
function TTariff.RateOf(const Code: string; Area: Char): Integer;
var
  I: Integer;
  Rule, Best: TRule;
begin
  Result := 0;
  if Area = 'U' then
    Exit;
  Best := nil;
  for I := 0 to FRules.Count - 1 do
  begin
    Rule := TRule(FRules[I]);
    if (Copy(Code, 1, Length(Rule.Prefix)) = Rule.Prefix) and
      ((Best = nil) or (Length(Rule.Prefix) > Length(Best.Prefix))) then
      Best := Rule;
  end;
  if Best = nil then
    raise ECargoError.CreateFmt('There is no duty rate for %s', [Code]);
  if Area = 'P' then
    Result := Best.Preference
  else
    Result := Best.Rate;
end;

end.
