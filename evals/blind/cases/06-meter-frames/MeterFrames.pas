unit MeterFrames;

interface

uses Classes;

function FrameHex(Kind: Byte; Serial: Cardinal; const Text: string): string;
procedure AppendFrame(const FileName: string; Kind: Byte; Serial: Cardinal; const Text: string);
procedure ListFrames(const FileName: string; Lines: TStrings);
function CountKind(const FileName: string; Kind: Byte): Integer;

implementation

uses SysUtils, FrameTypes, FrameCodec, FrameLog, BitTools;

function FrameHex(Kind: Byte; Serial: Cardinal; const Text: string): string;
var
  Buffer: TFrameBuffer;
  Size: Integer;
begin
  Size := EncodeFrame(Kind, Serial, Text, Buffer);
  Result := HexOfBytes(Buffer, Size);
end;

procedure AppendFrame(const FileName: string; Kind: Byte; Serial: Cardinal; const Text: string);
var
  Buffer: TFrameBuffer;
  Size: Integer;
begin
  Size := EncodeFrame(Kind, Serial, Text, Buffer);
  AppendBytes(FileName, Buffer, Size);
end;

procedure ListFrames(const FileName: string; Lines: TStrings);
begin
  ReadLog(FileName, Lines);
end;

function CountKind(const FileName: string; Kind: Byte): Integer;
var
  Lines: TStringList;
  I: Integer;
  Start: string;
begin
  Result := 0;
  Start := KindName(Kind) + ' ';
  Lines := TStringList.Create;
  try
    ReadLog(FileName, Lines);
    for I := 0 to Lines.Count - 1 do
      if Copy(Lines[I], 1, Length(Start)) = Start then
        Inc(Result);
  finally
    Lines.Free;
  end;
end;

end.
