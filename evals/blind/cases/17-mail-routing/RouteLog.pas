unit RouteLog;

interface

procedure ClearLog;
procedure LogRoute(const FileName, Department: string);
procedure WriteLog(const FileName: string);

implementation

uses SysUtils, Classes, ShellPath;

const
  NameWidth = 40;

var
  Lines: TStringList;

procedure ClearLog;
begin
  Lines.Clear;
end;

procedure LogRoute(const FileName, Department: string);
begin
  Lines.Add(Format('%-40s -> %s', [ShortPath(FileName, NameWidth), Department]));
end;

procedure WriteLog(const FileName: string);
var
  F: TextFile;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    for I := 0 to Lines.Count - 1 do
      Writeln(F, Lines[I]);
    Writeln(F, Lines.Count, ' files');
  finally
    CloseFile(F);
  end;
end;

initialization
  Lines := TStringList.Create;

finalization
  Lines.Free;

end.
