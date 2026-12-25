unit CgText;

interface

function PadRight(const Text: string; Width: Integer): string;
function ZeroPad(Value: Int64; Width: Integer): string;
{ The customs office takes capitals without accents only. }
function PlainText(const Text: string): string;

implementation

uses SysUtils, CgTypes;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function ZeroPad(Value: Int64; Width: Integer): string;
begin
  Result := IntToStr(Value);
  if (Value < 0) or (Length(Result) > Width) then
    raise ECargoError.CreateFmt('%d does not fit in %d digits', [Value, Width]);
  Result := StringOfChar('0', Width - Length(Result)) + Result;
end;

function PlainText(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    case Ord(Text[I]) of
      196, 198, 228, 230: Result := Result + 'AE';
      214, 216, 246, 248: Result := Result + 'OE';
      220, 252: Result := Result + 'UE';
      223: Result := Result + 'SS';
      192..195, 197, 224..227, 229: Result := Result + 'A';
      199, 231: Result := Result + 'C';
      200..203, 232..235: Result := Result + 'E';
      204..207, 236..239: Result := Result + 'I';
      209, 241: Result := Result + 'N';
      210..213, 242..245: Result := Result + 'O';
      217..219, 249..251: Result := Result + 'U';
    else
      Result := Result + UpCase(Text[I]);
    end;
end;

end.
