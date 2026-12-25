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

{ A line is never cut in the middle of a character. }
procedure AddProperty(Lines: TStrings; const Name, Value: string);
var
  Rest: UTF8String;
  Margin: string;
  Cut: Integer;
begin
  Rest := UTF8Encode(Name + ':' + Value);
  Margin := '';
  while Length(Margin) + Length(Rest) > LineLimit do
  begin
    Cut := LineLimit - Length(Margin);
    while Ord(Rest[Cut + 1]) and $C0 = $80 do
      Dec(Cut);
    Lines.Add(Margin + UTF8ToString(Copy(Rest, 1, Cut)));
    Delete(Rest, 1, Cut);
    Margin := ' ';
  end;
  Lines.Add(Margin + UTF8ToString(Rest));
end;

procedure SaveCalendar(const FileName: string; Lines: TStrings);
var
  Stream: TFileStream;
  Raw: UTF8String;
begin
  Raw := UTF8Encode(Lines.Text);
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    Stream.WriteBuffer(Raw[1], Length(Raw));
  finally
    Stream.Free;
  end;
end;

procedure LoadCalendar(const FileName: string; Lines: TStrings);
var
  Stream: TFileStream;
  Raw, Whole: UTF8String;
  I, Count: Integer;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Raw, Stream.Size);
    if Raw <> '' then
      Stream.ReadBuffer(Raw[1], Length(Raw));
  finally
    Stream.Free;
  end;
  I := 1;
  if (Length(Raw) >= 3) and (Raw[1] = AnsiChar($EF)) and (Raw[2] = AnsiChar($BB)) and
    (Raw[3] = AnsiChar($BF)) then
    I := 4;
  { The continuations are joined before the bytes become characters. }
  SetLength(Whole, Length(Raw));
  Count := 0;
  while I <= Length(Raw) do
  begin
    if Raw[I] = #13 then
      Inc(I)
    else if (Raw[I] = #10) and (I < Length(Raw)) and
      ((Raw[I + 1] = ' ') or (Raw[I + 1] = #9)) then
      Inc(I, 2)
    else
    begin
      Inc(Count);
      Whole[Count] := Raw[I];
      Inc(I);
    end;
  end;
  SetLength(Whole, Count);
  Lines.Text := UTF8ToString(Whole);
  for I := Lines.Count - 1 downto 0 do
    if Lines[I] = '' then
      Lines.Delete(I);
end;

end.
