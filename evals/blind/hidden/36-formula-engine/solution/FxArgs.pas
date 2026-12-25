unit FxArgs;

interface

uses FxVars;

{ Takes pairs of a name and a value: ['PRICE', 12.5, 'QTY', 3, 'NAME', 'Bolt'] }
procedure AssignArguments(Variables: TVariables; const Args: array of const);

implementation

uses SysUtils, FxTypes;

function TextOfArg(const Arg: TVarRec; var Text: string): Boolean;
begin
  Result := True;
  case Arg.VType of
    vtChar:
      Text := string(AnsiString(Arg.VChar));
    vtString:
      Text := string(Arg.VString^);
    vtAnsiString:
      Text := string(AnsiString(Arg.VAnsiString));
    vtPChar:
      Text := string(Arg.VPChar);
    vtWideChar:
      Text := Arg.VWideChar;
    vtPWideChar:
      Text := Arg.VPWideChar;
    vtWideString:
      Text := WideString(Arg.VWideString);
    vtUnicodeString:
      Text := UnicodeString(Arg.VUnicodeString);
  else
    Result := False;
  end;
end;

function ValueOfArg(const Arg: TVarRec): TValue;
var
  Text: string;
begin
  if TextOfArg(Arg, Text) then
    Result := TextValue(Text)
  else
    case Arg.VType of
      vtInteger:
        Result := NumberValue(Arg.VInteger);
      vtInt64:
        Result := NumberValue(Arg.VInt64^);
      vtBoolean:
        Result := BooleanValue(Arg.VBoolean);
      vtExtended:
        Result := NumberValue(Arg.VExtended^);
      vtCurrency:
        Result := NumberValue(Arg.VCurrency^);
    else
      raise EFormulaError.Create('A formula cannot use a value of this type');
    end;
end;

procedure AssignArguments(Variables: TVariables; const Args: array of const);
var
  I: Integer;
  Name: string;
begin
  if Odd(Length(Args)) then
    raise EFormulaError.Create('Every name needs a value');
  for I := 0 to Length(Args) div 2 - 1 do
  begin
    if not TextOfArg(Args[I * 2], Name) or (Trim(Name) = '') then
      raise EFormulaError.CreateFmt('Argument %d is not a name', [I * 2 + 1]);
    Variables.Need(Name).Value := ValueOfArg(Args[I * 2 + 1]);
  end;
end;

end.
