unit PkStays;

interface

uses PkTypes;

type
  TCarStay = class
  private
    FSerial: Integer;
    FPlate: string;
    FArrival: Integer;
    FPaid: TCents;
    FPaidUntil: Integer;
  public
    constructor Create(ASerial: Integer; const APlate: string; AArrival: Integer);
    procedure Pay(Amount: TCents; Until_: Integer);
    property Serial: Integer read FSerial;
    property Plate: string read FPlate;
    property Arrival: Integer read FArrival;
    property Paid: TCents read FPaid;
    property PaidUntil: Integer read FPaidUntil;
  end;

  { The cars that are inside now, in the order of their arrival }
  TStayTable = class
  private
    FItems: array of TCarStay;
    FCount: Integer;
    function GetItem(Index: Integer): TCarStay;
    procedure Grow;
  public
    destructor Destroy; override;
    procedure Insert(Stay: TCarStay);
    procedure Remove(Stay: TCarStay);
    function FindSerial(Serial: Integer): TCarStay;
    function FindPlate(const Plate: string): TCarStay;
    property Count: Integer read FCount;
    property Items[Index: Integer]: TCarStay read GetItem; default;
  end;

implementation

uses SysUtils;

constructor TCarStay.Create(ASerial: Integer; const APlate: string; AArrival: Integer);
begin
  inherited Create;
  FSerial := ASerial;
  FPlate := CleanPlate(APlate);
  FArrival := AArrival;
end;

procedure TCarStay.Pay(Amount: TCents; Until_: Integer);
begin
  Inc(FPaid, Amount);
  FPaidUntil := Until_;
end;

destructor TStayTable.Destroy;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    FItems[I].Free;
  inherited Destroy;
end;

function TStayTable.GetItem(Index: Integer): TCarStay;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EGarageError.CreateFmt('Place %d is out of the table', [Index]);
  Result := FItems[Index];
end;

procedure TStayTable.Grow;
begin
  if FCount = Length(FItems) then
    SetLength(FItems, FCount + 16);
end;

{ Tickets of two entrances may come in a different order than the cars. }
procedure TStayTable.Insert(Stay: TCarStay);
var
  Index: Integer;
begin
  Grow;
  Index := FCount;
  while (Index > 0) and (FItems[Index - 1].Arrival > Stay.Arrival) do
    Dec(Index);
  if Index < FCount then
    Move(FItems[Index], FItems[Index + 1], (FCount - Index) * SizeOf(TCarStay));
  FItems[Index] := Stay;
  Inc(FCount);
end;

procedure TStayTable.Remove(Stay: TCarStay);
var
  Index: Integer;
begin
  Index := 0;
  while (Index < FCount) and (FItems[Index] <> Stay) do
    Inc(Index);
  if Index = FCount then
    raise EGarageError.Create('The car is not inside');
  FItems[Index].Free;
  Dec(FCount);
  if Index < FCount then
    Move(FItems[Index + 1], FItems[Index], (FCount - Index) * SizeOf(TCarStay));
end;

function TStayTable.FindSerial(Serial: Integer): TCarStay;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FCount - 1 do
    if FItems[I].Serial = Serial then
      Result := FItems[I];
end;

function TStayTable.FindPlate(const Plate: string): TCarStay;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FCount - 1 do
    if FItems[I].Plate = CleanPlate(Plate) then
      Result := FItems[I];
end;

end.
