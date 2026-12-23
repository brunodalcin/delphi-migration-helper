unit LabelFile;

interface

procedure SaveLabel(const FileName, Text: string);

implementation

uses SysUtils, Classes;

procedure SaveLabel(const FileName, Text: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    if Text <> '' then
      F.WriteBuffer(Text[1], Length(Text));
  finally
    F.Free;
  end;
end;

end.
