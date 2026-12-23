unit Transport;

interface

procedure SendText(const FileName, Text: string);

implementation

uses SysUtils, Classes, FrameTypes;

procedure SendText(const FileName, Text: string);
var
  F: TFileStream;
  Frame: TFrame;
begin
  Frame := BuildFrame(Text);
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(Frame.BodySize, SizeOf(Frame.BodySize));
    if Frame.BodySize > 0 then
      F.WriteBuffer(PAnsiChar(Frame.Body)^, Frame.BodySize);
    F.WriteBuffer(Frame.Check, 1);
  finally
    F.Free;
  end;
end;

end.
