unit ColdPlaces;

interface

uses Classes;

type
  { A cold room or a truck with a logger }
  TPlace = class
  public
    Address: Integer;
    Name: string;
    Lowest: Integer;           { limits in tenths of a degree }
    Highest: Integer;
    Tolerance: Integer;        { minutes outside of the limits before the alarm }
    NextNumber: LongWord;      { the first reading that was not received }
    function IsInside(Tenths: Integer): Boolean;
  end;

  TPlaceList = class
  private
    FPlaces: TList;
    function GetCount: Integer;
    function GetPlace(Index: Integer): TPlace;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add(Address: Integer; const Name: string; Lowest, Highest, Tolerance: Integer): TPlace;
    function Find(Address: Integer): TPlace;
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Count: Integer read GetCount;
    property Places[Index: Integer]: TPlace read GetPlace; default;
  end;

implementation

uses SysUtils, ColdTypes;

function TPlace.IsInside(Tenths: Integer): Boolean;
begin
  Result := (Tenths >= Lowest) and (Tenths <= Highest);
end;

constructor TPlaceList.Create;
begin
  inherited Create;
  FPlaces := TList.Create;
end;

destructor TPlaceList.Destroy;
begin
  Clear;
  FPlaces.Free;
  inherited Destroy;
end;

procedure TPlaceList.Clear;
var
  I: Integer;
begin
  for I := 0 to FPlaces.Count - 1 do
    TPlace(FPlaces[I]).Free;
  FPlaces.Clear;
end;

function TPlaceList.GetCount: Integer;
begin
  Result := FPlaces.Count;
end;

function TPlaceList.GetPlace(Index: Integer): TPlace;
begin
  Result := TPlace(FPlaces[Index]);
end;

{ They stay in the order of the addresses. }
function TPlaceList.Add(Address: Integer; const Name: string; Lowest, Highest,
  Tolerance: Integer): TPlace;
var
  I: Integer;
begin
  if (Address < 1) or (Address > MaxAddress) or (Highest < Lowest) or (Tolerance < 0) then
    raise EColdError.CreateFmt('Invalid data of logger %d', [Address]);
  I := 0;
  while (I < Count) and (Places[I].Address < Address) do
    Inc(I);
  if (I < Count) and (Places[I].Address = Address) then
    raise EColdError.CreateFmt('Logger %d used twice', [Address]);
  Result := TPlace.Create;
  Result.Address := Address;
  Result.Name := Name;
  Result.Lowest := Lowest;
  Result.Highest := Highest;
  Result.Tolerance := Tolerance;
  FPlaces.Insert(I, Result);
end;

function TPlaceList.Find(Address: Integer): TPlace;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Places[I];
    if Result.Address = Address then
      Exit;
  end;
  raise EColdError.CreateFmt('Logger %d not found', [Address]);
end;

procedure TPlaceList.SaveToFile(const FileName: string);
var
  F: TextFile;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    for I := 0 to Count - 1 do
      with Places[I] do
        Writeln(F, Address, ';', Name, ';', Lowest, ';', Highest, ';', Tolerance, ';', NextNumber);
  finally
    CloseFile(F);
  end;
end;

procedure TPlaceList.LoadFromFile(const FileName: string);
var
  F: TextFile;
  Line, Name: string;
  Address, Lowest, Highest, Tolerance: Integer;
begin
  Clear;
  AssignFile(F, FileName);
  FileMode := fmOpenRead;
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if Trim(Line) = '' then
        Continue;
      Address := StrToInt(TakeField(Line, ';'));
      Name := TakeField(Line, ';');
      Lowest := StrToInt(TakeField(Line, ';'));
      Highest := StrToInt(TakeField(Line, ';'));
      Tolerance := StrToInt(TakeField(Line, ';'));
      Add(Address, Name, Lowest, Highest, Tolerance).NextNumber := StrToInt(TakeField(Line, ';'));
    end;
  finally
    CloseFile(F);
  end;
end;

end.
