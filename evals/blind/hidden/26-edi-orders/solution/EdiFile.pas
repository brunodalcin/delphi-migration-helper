unit EdiFile;

interface

function ReadTextFile(const FileName: string): string;
procedure WriteTextFile(const FileName, Text: string);

implementation

uses SysUtils, EdiTypes;

const
  BufferSize = 2048;

function ReadTextFile(const FileName: string): string;
var
  Handle, Count: Integer;
  Buffer: array[0..BufferSize - 1] of AnsiChar;
  Part, Raw: AnsiString;
begin
  Raw := '';
  Handle := FileOpen(FileName, fmOpenRead or fmShareDenyWrite);
  if Handle < 0 then
    EdiFail('Cannot open %s', [FileName]);
  try
    repeat
      Count := FileRead(Handle, Buffer, SizeOf(Buffer));
      if Count < 0 then
        EdiFail('Cannot read %s', [FileName]);
      SetString(Part, PAnsiChar(@Buffer[0]), Count);
      Raw := Raw + Part;
    until Count < SizeOf(Buffer);
  finally
    FileClose(Handle);
  end;
  Result := string(Raw);
end;

procedure WriteTextFile(const FileName, Text: string);
var
  Handle: Integer;
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  Handle := FileCreate(FileName);
  if Handle < 0 then
    EdiFail('Cannot create %s', [FileName]);
  try
    if FileWrite(Handle, PAnsiChar(Raw)^, Length(Raw)) <> Length(Raw) then
      EdiFail('Cannot write %s', [FileName]);
  finally
    FileClose(Handle);
  end;
end;

end.
