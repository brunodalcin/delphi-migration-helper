program StTool;
{ Drives non-visual units of SysTools from the command line. systools.py judges the output.
  Text arguments are UTF-16 in hexadecimal, so that the console code page plays no part.

  StTool encode|decode <encoding> <in> <out>
  StTool message <out> <encoding> <file>...
  StTool extract <message> <folder>             files are written as 0, 1, 2...
  StTool grep <in> <out> <options> <match> <replace> <select>
         options: i ignore case, n line numbers, v avoid the selection, c count only, - none
  StTool string <options> <match> <replace> <text>
  StTool number <text>...
  StTool word <number> <text>
  StTool find <text> <in text>
  StTool array <elements> <element size>
  StTool matrix <rows> <columns> <element size>
  StTool bytes
  StTool merge <template> <out> <name=value>... }
{$APPTYPE CONSOLE}
uses
  SysUtils, Classes, Windows, StBase, StStrL, StUtils, StLArr, StOStr, StMime, StRegEx, StMerge;

function Decode(const Hex: string): string;
var
  Wide: WideString;
  I: Integer;
begin
  SetLength(Wide, Length(Hex) div 4);
  for I := 1 to Length(Wide) do
    Wide[I] := WideChar(StrToInt('$' + Copy(Hex, I * 4 - 3, 4)));
  Result := Wide;
end;

function Encode(const Text: string): string;
var
  Wide: WideString;
  I: Integer;
begin
  Wide := Text;
  Result := '';
  for I := 1 to Length(Wide) do
    Result := Result + IntToHex(Ord(Wide[I]), 4);
end;

procedure Convert(Encoding: Boolean);
var
  Mime: TStMimeConverter;
  Source, Target: TFileStream;
begin
  Mime := TStMimeConverter.Create;
  Source := TFileStream.Create(ParamStr(3), fmOpenRead);
  Target := TFileStream.Create(ParamStr(4), fmCreate);
  Mime.Encoding := 'raw';      { the converter is only made when the encoding changes }
  Mime.Encoding := ParamStr(2);
  Mime.Converter.CurrentFile := 'data.bin';
  if Encoding then
    Mime.Converter.EncodeToStream(Source, Target)
  else
    Mime.Converter.DecodeToStream(Source, Target);
  Target.Free;
  Source.Free;
  Mime.Free;
end;

procedure MakeMessage;
var
  Mime: TStMimeConverter;
  I: Integer;
begin
  Mime := TStMimeConverter.Create;
  Mime.Boundary := 'frontier';
  if ParamStr(3) <> Mime.Encoding then
    Mime.Encoding := ParamStr(3);
  for I := 4 to ParamCount do
    Mime.AddFileAttachment(Decode(ParamStr(I)));
  TMemoryStream(Mime.Stream).SaveToFile(ParamStr(2));
  Mime.Free;
end;

procedure Extract;
var
  Mime: TStMimeConverter;
  Source, Target: TFileStream;
  Item: TStAttachment;
  I: Integer;
begin
  Source := TFileStream.Create(ParamStr(2), fmOpenRead);
  Mime := TStMimeConverter.CreateInit(Source);
  for I := 0 to Mime.Attachments.Count - 1 do
  begin
    Item := TStAttachment(Mime.Attachments.Objects[I]);
    Writeln(Encode(Item.atFileName), ' ', Item.atEncoding, ' ', Item.atContentType);
    Target := TFileStream.Create(ParamStr(3) + '\' + IntToStr(I), fmCreate);
    Mime.ExtractToStream(I, Target);
    Target.Free;
  end;
  Mime.Free;
  Source.Free;
end;

function MakeRegEx(const Options: string; First: Integer): TStStreamRegEx;
begin
  Result := TStStreamRegEx.Create;
  Result.IgnoreCase := Pos('i', Options) > 0;
  Result.LineNumbers := Pos('n', Options) > 0;
  Result.Avoid := Pos('v', Options) > 0;
  if Pos('c', Options) > 0 then
    Result.OutputOptions := [ooCountOnly];
  if ParamStr(First) <> '-' then
    Result.MatchPattern.Add(Decode(ParamStr(First)));
  if ParamStr(First + 1) <> '-' then
    Result.ReplacePattern.Add(Decode(ParamStr(First + 1)));
end;

procedure Grep;
var
  Regex: TStStreamRegEx;
  Source, Target: TFileStream;
begin
  Regex := MakeRegEx(ParamStr(4), 5);
  if ParamStr(7) <> '-' then
    Regex.SelAvoidPattern.Add(Decode(ParamStr(7)));
  Source := TFileStream.Create(ParamStr(2), fmOpenRead);
  Target := TFileStream.Create(ParamStr(3), fmCreate);
  Regex.InputStream := Source;
  Regex.OutputStream := Target;
  Regex.Execute;
  Writeln(Regex.LineCount, ' ', Regex.LinesMatched, ' ', Regex.LinesReplaced);
  Regex.Free;
  Target.Free;
  Source.Free;
end;

procedure OneString;
var
  Regex: TStStreamRegEx;
  Position: TMatchPosition;
  Text: string;
begin
  Regex := MakeRegEx(ParamStr(2), 3);
  Text := Decode(ParamStr(5));
  FillChar(Position, SizeOf(Position), 0);
  if ParamStr(4) = '-' then
    Writeln(Ord(Regex.CheckString(Text, Position)))
  else
  begin
    Regex.ReplaceString(Text, Position);
    Writeln(Encode(Text));
  end;
  Regex.Free;
end;

procedure Numbers;
var
  I: Integer;
  Value: LongInt;
begin
  for I := 2 to ParamCount do
    if Str2LongL(Decode(ParamStr(I)), Value) then
      Writeln(Value)
    else
      Writeln('invalid');
end;

procedure Find;
var
  Text: TStString;
  Position: Cardinal;
  Found: Boolean;    { Delphi may read Position before a call inside Writeln }
begin
  Text := TStString.CreateS(Decode(ParamStr(3)));
  Found := Text.BMSearch(Decode(ParamStr(2)), Position);
  Writeln(Found, ' ', Position);
  Text.Free;
  Text := TStString.CreateS(Decode(ParamStr(3)));
  Found := Text.BMSearchUC(Decode(ParamStr(2)), Position);
  Writeln(Found, ' ', Position);
  Text.Free;
end;

procedure Lists(Matrix: Boolean);
var
  List: TStLArray;
  Table: TStLMatrix;
  A, B: Integer;
begin
  A := StrToInt(ParamStr(2));
  B := StrToInt(ParamStr(3));
  if Matrix then
  begin
    Table := TStLMatrix.Create(A, B, StrToInt(ParamStr(4)));
    Writeln('created ', Table.Rows, ' ', Table.Cols);
    Table.Free;
  end
  else
  begin
    List := TStLArray.Create(A, B);
    Writeln('created ', List.Count);
    List.Free;
  end;
end;

procedure Bytes;
var
  A, B: Byte;
  Block: PAnsiChar;
begin
  Writeln(IntToHex(SwapWord($12345678), 8));
  { On the heap, whose address does not fit in 32 bits in a Win64 program built by Delphi. }
  GetMem(Block, 16);
  Block[0] := 'a';
  Block[5] := 'f';
  Writeln(PAnsiChar(AddWordToPtr(Block, 5)) = Block + 5);
  FreeMem(Block);
  A := 1;
  B := 2;
  ExchangeBytes(A, B);
  Writeln(A, ' ', B);
end;

type
  { The unit never sets Discard before it reads it, so a program must do it here. }
  TKeep = class
    procedure Tag(Sender: TObject; Tag: AnsiString; var Value: AnsiString; var Discard: Boolean);
  end;

procedure TKeep.Tag(Sender: TObject; Tag: AnsiString; var Value: AnsiString; var Discard: Boolean);
begin
  Discard := False;
end;

procedure Merge;
var
  Keep: TKeep;
  Text: TStTextMerge;
  I: Integer;
begin
  Text := TStTextMerge.Create;
  Keep := TKeep.Create;
  Text.OnGotMergeTag := Keep.Tag;
  for I := 4 to ParamCount do
    Text.MergeTags.Add(Decode(ParamStr(I)));
  Text.LoadTemplateFromFile(ParamStr(2));
  Text.Merge;
  Text.SaveMergeToFile(ParamStr(3));
  Keep.Free;
  Text.Free;
end;

var
  Command: string;
begin
  try
    Command := ParamStr(1);
    if Command = 'encode' then Convert(True)
    else if Command = 'decode' then Convert(False)
    else if Command = 'message' then MakeMessage
    else if Command = 'extract' then Extract
    else if Command = 'grep' then Grep
    else if Command = 'string' then OneString
    else if Command = 'number' then Numbers
    else if Command = 'word' then
      Writeln(Encode(ExtractAsciiL(StrToInt(ParamStr(2)), Decode(ParamStr(3)), ' ', '"')))
    else if Command = 'find' then Find
    else if Command = 'array' then Lists(False)
    else if Command = 'matrix' then Lists(True)
    else if Command = 'bytes' then Bytes
    else if Command = 'merge' then Merge
    else
      raise Exception.Create('Unknown command');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
