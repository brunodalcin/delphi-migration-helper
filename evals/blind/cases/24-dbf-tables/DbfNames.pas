unit DbfNames;

interface

{ Names for tables in use: CUSTOMER, then CUSTOMER2, CUSTOMER3... }
function NextAlias(const FileName: string): string;

{ Numbers of the work areas, from 1 on }
function NextArea: Integer;

function WithExtension(const FileName, Extension: string): string;

implementation

uses SysUtils, Classes;

var
  Used: TStringList;

function NextAlias(const FileName: string): string;
var
  Base: string;
  Number: Integer;
begin
  Base := UpperCase(ChangeFileExt(ExtractFileName(FileName), ''));
  Result := Base;
  Number := 1;
  while Used.IndexOf(Result) >= 0 do
  begin
    Inc(Number);
    Result := Base + IntToStr(Number);
  end;
  Used.Add(Result);
end;

function NextArea: Integer;
const
  LastArea: Integer = 0;
begin
  Inc(LastArea);
  Result := LastArea;
end;

function WithExtension(const FileName, Extension: string): string;
begin
  if ExtractFileExt(FileName) = '' then
    Result := FileName + Extension
  else
    Result := ChangeFileExt(FileName, Extension);
end;

initialization
  Used := TStringList.Create;
  Used.Sorted := True;

finalization
  Used.Free;

end.
