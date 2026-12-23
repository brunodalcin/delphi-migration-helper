unit LabelFile;

interface

procedure SaveLabel(const FileName, Text: string);

implementation

uses SysUtils, Classes;

procedure SaveLabel(const FileName, Text: string);
var
  F: TFileStream;
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  F := TFileStream.Create(FileName, fmCreate);
  try
    if Raw <> '' then
      F.WriteBuffer(Raw[1], Length(Raw));
  finally
    F.Free;
  end;
end;

end.
