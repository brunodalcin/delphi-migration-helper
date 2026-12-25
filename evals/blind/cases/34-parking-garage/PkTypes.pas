unit PkTypes;

interface

uses SysUtils;

type
  EGarageError = class(Exception);

  TEntryKind = (ekIn, ekPaid, ekOut, ekPermit, ekLost, ekOpened);

  { Money is kept in cents }
  TCents = Integer;

const
  KindCodes: array[TEntryKind] of string = ('IN', 'PAY', 'OUT', 'PER', 'LOST', 'OPEN');

function CentsText(Value: TCents): string;
function KindOfCode(const Code: string): TEntryKind;
function CutField(var Line: string): string;
function CleanPlate(const Plate: string): string;

implementation

function CentsText(Value: TCents): string;
begin
  Result := Format('%d.%.2d', [Abs(Value) div 100, Abs(Value) mod 100]);
  if Value < 0 then
    Result := '-' + Result;
end;

function KindOfCode(const Code: string): TEntryKind;
begin
  for Result := Low(TEntryKind) to High(TEntryKind) do
    if KindCodes[Result] = Code then
      Exit;
  raise EGarageError.CreateFmt('Unknown entry %s', [Code]);
end;

function CutField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line + ';');
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

{ Cameras and people write plates in many ways: only letters and digits count. }
function CleanPlate(const Plate: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(Plate) do
  begin
    C := UpCase(Plate[I]);
    if ((C >= 'A') and (C <= 'Z')) or ((C >= '0') and (C <= '9')) then
      Result := Result + C;
  end;
end;

end.
