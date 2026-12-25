unit LogNames;

interface

{ The file with the readings of a place on a day }
function DayFileName(const Folder, Place: string; Address: Integer; Day: TDateTime): string;

{ The characters that Windows does not take in a name become a line }
function CleanName(const Place: string): string;

implementation

uses SysUtils;

const
  Forbidden = '\/:*?"<>|';

function CleanName(const Place: string): string;
var
  I: Integer;
begin
  Result := Trim(Place);
  for I := 1 to Length(Result) do
    if (Result[I] < ' ') or (Pos(Result[I], Forbidden) > 0) then
      Result[I] := '-';
end;

function DayFileName(const Folder, Place: string; Address: Integer; Day: TDateTime): string;
var
  Year, Month, DayNumber: Word;
begin
  DecodeDate(Day, Year, Month, DayNumber);
  Result := Format('%s %.4d-%.2d-%.2d.log', [CleanName(Place), Year, Month, DayNumber]);
  if Folder <> '' then
    Result := Folder + '\' + Result;
end;

end.
