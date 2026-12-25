unit FrameLog;

interface

uses Classes;

procedure AppendBytes(const FileName: string; const Data; Size: Integer);
procedure ReadLog(const FileName: string; Lines: TStrings);

implementation

uses SysUtils, FrameTypes, FrameCodec, FrameCursor;

procedure AppendBytes(const FileName: string; const Data; Size: Integer);
var
  F: TFileStream;
begin
  if FileExists(FileName) then
    F := TFileStream.Create(FileName, fmOpenReadWrite or fmShareDenyWrite)
  else
    F := TFileStream.Create(FileName, fmCreate);
  try
    F.Seek(0, soFromEnd);
    F.WriteBuffer(Data, Size);
  finally
    F.Free;
  end;
end;

procedure ReadLog(const FileName: string; Lines: TStrings);
var
  M: TMemoryStream;
  P: Pointer;
  Used, Size: Integer;
  Kind: Byte;
  Serial: Cardinal;
  Text: string;
begin
  Lines.Clear;
  M := TMemoryStream.Create;
  try
    M.LoadFromFile(FileName);
    P := M.Memory;
    Used := 0;
    while Used < M.Size do
    begin
      Size := DecodeFrame(P, M.Size - Used, Kind, Serial, Text);
      Lines.Add(KindName(Kind) + ' ' + IntToHex(Serial, 8) + ' ' + Text);
      P := MoveBy(P, Size);
      Used := BytesBetween(M.Memory, P);
    end;
  finally
    M.Free;
  end;
end;

end.
