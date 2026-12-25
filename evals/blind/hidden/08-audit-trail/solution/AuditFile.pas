unit AuditFile;

interface

uses AuditBuffer;

procedure AppendEvents(const FileName: string; Buffer: TAuditBuffer);
function LastLine(const FileName: string): string;

implementation

uses SysUtils, Classes;

procedure AppendEvents(const FileName: string; Buffer: TAuditBuffer);
var
  F: TFileStream;
  I: Integer;
  Line: AnsiString;
begin
  if FileExists(FileName) then
    F := TFileStream.Create(FileName, fmOpenReadWrite or fmShareDenyWrite)
  else
    F := TFileStream.Create(FileName, fmCreate);
  try
    F.Position := F.Size;
    for I := 0 to Buffer.List.Count - 1 do
    begin
      Line := AnsiString(Buffer[I].AsLine) + #13#10;
      F.WriteBuffer(Pointer(Line)^, Length(Line));
    end;
  finally
    F.Free;
  end;
end;

function LastLine(const FileName: string): string;
var
  Lines: TStringList;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    if Lines.Count > 0 then
      Result := Lines[Lines.Count - 1];
  finally
    Lines.Free;
  end;
end;

end.
