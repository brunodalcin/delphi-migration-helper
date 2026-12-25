unit BxOrders;

interface

uses Classes, BxTypes;

type
  TOrder = class
  public
    Id: Integer;
    ShowId: Integer;
    Buyer: string;
    Email: string;
    State: TOrderState;
    Seats: TSeats;
    function Total: Integer;
  end;

  TOrderList = class
  private
    FOrders: TList;
    FLastId: Integer;
    function GetCount: Integer;
    function GetOrder(Index: Integer): TOrder;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function New(ShowId: Integer; const Buyer, Email: string): TOrder;
    procedure Put(Order: TOrder);
    function Find(Id: Integer): TOrder;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TOrder read GetOrder; default;
  end;

implementation

uses SysUtils;

function TOrder.Total: Integer;
begin
  Result := TotalOf(Seats);
end;

constructor TOrderList.Create;
begin
  inherited Create;
  FOrders := TList.Create;
end;

destructor TOrderList.Destroy;
begin
  Clear;
  FOrders.Free;
  inherited Destroy;
end;

procedure TOrderList.Clear;
var
  I: Integer;
begin
  for I := 0 to FOrders.Count - 1 do
    TOrder(FOrders[I]).Free;
  FOrders.Clear;
  FLastId := 0;
end;

function TOrderList.GetCount: Integer;
begin
  Result := FOrders.Count;
end;

function TOrderList.GetOrder(Index: Integer): TOrder;
begin
  Result := TOrder(FOrders[Index]);
end;

function TOrderList.New(ShowId: Integer; const Buyer, Email: string): TOrder;
begin
  if Trim(Buyer) = '' then
    raise EBoxError.Create('The order needs a name');
  Result := TOrder.Create;
  Result.Id := FLastId + 1;
  Result.ShowId := ShowId;
  Result.Buyer := Trim(Buyer);
  Result.Email := Email;
  Put(Result);
end;

procedure TOrderList.Put(Order: TOrder);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Id = Order.Id then
      raise EBoxError.CreateFmt('Order %d is there twice', [Order.Id]);
  FOrders.Add(Order);
  if Order.Id > FLastId then
    FLastId := Order.Id;
end;

function TOrderList.Find(Id: Integer): TOrder;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Id = Id then
      Exit;
  end;
  raise EBoxError.CreateFmt('There is no order %d', [Id]);
end;

end.
