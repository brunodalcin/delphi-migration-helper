unit BvReport;

interface

uses BvCatalog;

function CatalogText(Catalog: TCatalog; const Masks: string): string;

implementation

uses SysUtils, BvTypes, BvMask;

const
  NameWidth = 32;

{ A long path loses its start }
function ShortPath(const Path: string): string;
begin
  Result := Path;
  if Length(Result) > NameWidth then
    Result := '...' + Copy(Result, Length(Result) - NameWidth + 4, NameWidth);
  Result := Result + StringOfChar(' ', NameWidth - Length(Result));
end;

function PercentOf(Part, Whole: Integer): Integer;
begin
  Result := 100;
  if Whole > 0 then
    Result := Int64(Part) * 100 div Whole;
end;

function CatalogText(Catalog: TCatalog; const Masks: string): string;
var
  I, Count, Sum: Integer;
  Entry: TEntry;
begin
  Result := '';
  Count := 0;
  Sum := 0;
  for I := 0 to Catalog.Count - 1 do
  begin
    Entry := Catalog[I];
    if Entry.Deleted or not FitsOne(Entry.Path, Masks) then
      Continue;
    Result := Result + Format('%s %s %7d %3d%% %s %s'#13#10, [ShortPath(Entry.Path),
      DayText(Entry.Day), Entry.Size, PercentOf(Entry.PackedSize, Entry.Size),
      IntToHex(Entry.Crc, 8), MethodNames[Entry.Method]]);
    Inc(Count);
    Inc(Sum, Entry.Size);
  end;
  Result := Result + Format('%d file(s), %d bytes'#13#10, [Count, Sum]);
end;

end.
