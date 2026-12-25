unit ObjText;

interface

{ Texts of the file: between quotes, with the characters that are not plain given by their
  code, as in 'Caf'#233' da manh'#227 }
function QuotedText(const Text: string): string;
function UnquotedText(const Text: string): string;

implementation

uses SysUtils, FleetModel;

function IsPlain(C: Char): Boolean;
begin
  Result := (C >= ' ') and (C <= '~');
end;

{ The code in Windows-1252 and the character of a code }
function CodeOf(C: Char): Integer;
var
  Raw: AnsiString;
begin
  Raw := AnsiString(string(C));
  Result := Ord(Raw[1]);
end;

function CharOf(Code: Integer): string;
var
  Raw: AnsiString;
begin
  SetLength(Raw, 1);
  Raw[1] := AnsiChar(Code);
  Result := string(Raw);
end;

function QuotedText(const Text: string): string;
var
  I: Integer;
  Inside: Boolean;
begin
  Result := '';
  Inside := False;
  for I := 1 to Length(Text) do
  begin
    if IsPlain(Text[I]) <> Inside then
    begin
      Result := Result + '''';
      Inside := not Inside;
    end;
    if not Inside then
      Result := Result + '#' + IntToStr(CodeOf(Text[I]))
    else if Text[I] = '''' then
      Result := Result + ''''''
    else
      Result := Result + Text[I];
  end;
  if Inside then
    Result := Result + '''';
  if Result = '' then
    Result := '''''';
end;

function UnquotedText(const Text: string): string;
var
  I, Code: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Text) do
    if Text[I] = '#' then
    begin
      Code := 0;
      Inc(I);
      while (I <= Length(Text)) and (Text[I] >= '0') and (Text[I] <= '9') do
      begin
        Code := Code * 10 + Ord(Text[I]) - Ord('0');
        Inc(I);
      end;
      if Code > 255 then
        raise EFleetError.CreateFmt('Invalid character in %s', [Text]);
      Result := Result + CharOf(Code);
    end
    else if Text[I] = '''' then
    begin
      Inc(I);
      while I <= Length(Text) do
      begin
        if Text[I] = '''' then
          if (I < Length(Text)) and (Text[I + 1] = '''') then
            Inc(I)
          else
            Break;
        Result := Result + Text[I];
        Inc(I);
      end;
      if I > Length(Text) then
        raise EFleetError.CreateFmt('Text without end: %s', [Text]);
      Inc(I);
    end
    else
      raise EFleetError.CreateFmt('Invalid text: %s', [Text]);
end;

end.
