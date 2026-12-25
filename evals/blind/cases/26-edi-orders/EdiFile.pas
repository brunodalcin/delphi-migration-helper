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
  Buffer: array[0..BufferSize - 1] of Char;
  Part: string;
begin
  Result := '';
  Handle := FileOpen(FileName, fmOpenRead or fmShareDenyWrite);
  if Handle < 0 then
    EdiFail('Cannot open %s', [FileName]);
  try
    repeat
      Count := FileRead(Handle, Buffer, SizeOf(Buffer));
      if Count < 0 then
        EdiFail('Cannot read %s', [FileName]);
      SetString(Part, Buffer, Count);
      Result := Result + Part;
    until Count < SizeOf(Buffer);
  finally
    FileClose(Handle);
  end;
end;

procedure WriteTextFile(const FileName, Text: string);
var
  Handle: Integer;
begin
  Handle := FileCreate(FileName);
  if Handle < 0 then
    EdiFail('Cannot create %s', [FileName]);
  try
    if FileWrite(Handle, PChar(Text)^, Length(Text)) <> Length(Text) then
      EdiFail('Cannot write %s', [FileName]);
  finally
    FileClose(Handle);
  end;
end;

end.
