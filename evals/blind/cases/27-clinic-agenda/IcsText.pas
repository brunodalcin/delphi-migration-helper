unit IcsText;

interface

uses Classes;

{ Texts of the iCalendar format: UTF-8, lines of 75 bytes at most, continued with a space }
procedure AddProperty(Lines: TStrings; const Name, Value: string);
procedure SaveCalendar(const FileName: string; Lines: TStrings);

{ Whole properties, one in each line, in the characters of the program }
procedure LoadCalendar(const FileName: string; Lines: TStrings);

{ DTSTART;TZID=America/Sao_Paulo:20040315T143000 gives the name DTSTART and what follows
  the colon }
procedure SplitProperty(const Line: string; var Name, Value: string);
function EscapeText(const Text: string): string;
function UnescapeText(const Text: string): string;

implementation

uses SysUtils, AgTypes;

const
  LineLimit = 75;

function EscapeText(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    case Text[I] of
      ',', ';', '\': Result := Result + '\' + Text[I];
      #13: ;
      #10: Result := Result + '\n';
    else
      Result := Result + Text[I];
    end;
end;

function UnescapeText(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Text) do
  begin
    if (Text[I] = '\') and (I < Length(Text)) then
    begin
      Inc(I);
      if (Text[I] = 'n') or (Text[I] = 'N') then
        Result := Result + #13#10
      else
        Result := Result + Text[I];
    end
    else
      Result := Result + Text[I];
    Inc(I);
  end;
end;

procedure SplitProperty(const Line: string; var Name, Value: string);
var
  P, Q: Integer;
begin
  P := Pos(':', Line);
  if P = 0 then
    raise EAgendaError.CreateFmt('Calendar line not understood: %s', [Line]);
  Name := Copy(Line, 1, P - 1);
  Value := Copy(Line, P + 1, MaxInt);
  Q := Pos(';', Name);
  if Q > 0 then
    SetLength(Name, Q - 1);
  Name := UpperCase(Name);
end;

function Coded(const Text: string): string;
begin
  Result := UTF8Encode(Text);
end;

{ A line is never cut in the middle of a character. }
procedure AddProperty(Lines: TStrings; const Name, Value: string);
var
  Rest, Margin: string;
  Cut: Integer;
begin
  Rest := Name + ':' + Coded(Value);
  Margin := '';
  while Length(Margin) + Length(Rest) > LineLimit do
  begin
    Cut := LineLimit - Length(Margin);
    while Ord(Rest[Cut + 1]) and $C0 = $80 do
      Dec(Cut);
    Lines.Add(Margin + Copy(Rest, 1, Cut));
    Delete(Rest, 1, Cut);
    Margin := ' ';
  end;
  Lines.Add(Margin + Rest);
end;

procedure SaveCalendar(const FileName: string; Lines: TStrings);
begin
  Lines.SaveToFile(FileName);
end;

procedure LoadCalendar(const FileName: string; Lines: TStrings);
var
  Raw: TStringList;
  I: Integer;
  Whole: string;
begin
  Lines.Clear;
  Raw := TStringList.Create;
  try
    Raw.LoadFromFile(FileName);
    if (Raw.Count > 0) and (Copy(Raw[0], 1, 3) = #$EF#$BB#$BF) then
      Raw[0] := Copy(Raw[0], 4, MaxInt);
    Whole := '';
    for I := 0 to Raw.Count - 1 do
      if (Raw[I] <> '') and ((Raw[I][1] = ' ') or (Raw[I][1] = #9)) then
        Whole := Whole + Copy(Raw[I], 2, MaxInt)
      else
      begin
        if Whole <> '' then
          Lines.Add(UTF8Decode(Whole));
        Whole := Raw[I];
      end;
    if Whole <> '' then
      Lines.Add(UTF8Decode(Whole));
  finally
    Raw.Free;
  end;
end;

end.
