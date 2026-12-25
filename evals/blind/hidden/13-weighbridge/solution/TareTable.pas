unit TareTable;

interface

uses TicketTypes;

function ReadTareFile(const FileName: string): Boolean;
function FindTare(const Plate: TPlate; var Kilos: Integer): Boolean;
function TareCount: Integer;

implementation

uses SysUtils;

type
  TTareRec = packed record
    Plate: TPlate;
    Kilos: Integer;
  end;

var
  Tares: array of TTareRec;

function ReadTareFile(const FileName: string): Boolean;
var
  Handle: THandle;
  Rec: TTareRec;
begin
  Result := False;
  Handle := FileOpen(FileName, fmOpenRead or fmShareDenyNone);
  if Handle = THandle(-1) then
    Exit;
  try
    SetLength(Tares, 0);
    while FileRead(Handle, Rec, SizeOf(Rec)) = SizeOf(Rec) do
    begin
      SetLength(Tares, Length(Tares) + 1);
      Tares[High(Tares)] := Rec;
    end;
  finally
    FileClose(Handle);
  end;
  Result := True;
end;

function FindTare(const Plate: TPlate; var Kilos: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Tares) do
    if Tares[I].Plate = Plate then
    begin
      Kilos := Tares[I].Kilos;
      Result := True;
    end;
end;

function TareCount: Integer;
begin
  Result := Length(Tares);
end;

end.
