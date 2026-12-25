unit ArgText;

interface

function ArgToText(const Arg: TVarRec): string;
function JoinArgs(const Args: array of const): string;

implementation

uses SysUtils;

function QuoteText(const Text: string): string;
var
  I: Integer;
begin
  Result := '"';
  for I := 1 to Length(Text) do
    case Text[I] of
      '"': Result := Result + '""';
      #0..#31: Result := Result + ' ';
    else
      Result := Result + Text[I];
    end;
  Result := Result + '"';
end;

function ArgToText(const Arg: TVarRec): string;
begin
  case Arg.VType of
    vtInteger: Result := IntToStr(Arg.VInteger);
    vtInt64: Result := IntToStr(Arg.VInt64^);
    vtBoolean:
      if Arg.VBoolean then
        Result := 'yes'
      else
        Result := 'no';
    vtChar: Result := QuoteText(string(AnsiString(Arg.VChar)));
    vtWideChar: Result := QuoteText(Arg.VWideChar);
    vtUnicodeString: Result := QuoteText(string(Arg.VUnicodeString));
    vtString: Result := QuoteText(string(Arg.VString^));
    vtAnsiString: Result := QuoteText(string(AnsiString(Arg.VAnsiString)));
    vtCurrency: Str(Arg.VCurrency^:0:2, Result);
    vtObject:
      if Arg.VObject = nil then
        Result := 'none'
      else
        Result := Arg.VObject.ClassName;
  else
    Result := '?';
  end;
end;

function JoinArgs(const Args: array of const): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Args) do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + ArgToText(Args[I]);
  end;
end;

end.
