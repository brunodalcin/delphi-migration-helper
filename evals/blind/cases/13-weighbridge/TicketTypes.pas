unit TicketTypes;

interface

uses SysUtils, Classes;

type
  EScaleError = class(Exception);

  TPlate = string[7];
  TProduct = string[15];

  TTicketRec = packed record
    Number: Integer;
    Plate: TPlate;
    Product: TProduct;
    Gross: Extended;
    Tare: Extended;
    Price: Extended;
    Closed: Boolean;
  end;
  PTicketRec = ^TTicketRec;

  TTicketList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): PTicketRec;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Add(const Rec: TTicketRec);
    function Find(Number: Integer): PTicketRec;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: PTicketRec read GetItem; default;
  end;

function CleanPlate(const Text: string): TPlate;
function NetWeight(Ticket: PTicketRec): Extended;

implementation

function CleanPlate(const Text: string): TPlate;
var
  Plate: string;
  I: Integer;
begin
  Plate := '';
  for I := 1 to Length(Text) do
    if Text[I] in ['0'..'9', 'A'..'Z', 'a'..'z'] then
      Plate := Plate + UpCase(Text[I]);
  if Length(Plate) <> 7 then
    raise EScaleError.CreateFmt('Invalid plate "%s"', [Text]);
  Result := Plate;
end;

function NetWeight(Ticket: PTicketRec): Extended;
begin
  if not Ticket^.Closed then
    raise EScaleError.CreateFmt('Ticket %d is still open', [Ticket^.Number]);
  Result := Ticket^.Gross - Ticket^.Tare;
end;

constructor TTicketList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TTicketList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TTicketList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    Dispose(PTicketRec(FItems[I]));
  FItems.Clear;
end;

function TTicketList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TTicketList.GetItem(Index: Integer): PTicketRec;
begin
  Result := PTicketRec(FItems[Index]);
end;

procedure TTicketList.Add(const Rec: TTicketRec);
var
  Item: PTicketRec;
begin
  if Find(Rec.Number) <> nil then
    raise EScaleError.CreateFmt('Ticket %d already exists', [Rec.Number]);
  New(Item);
  Item^ := Rec;
  FItems.Add(Item);
end;

function TTicketList.Find(Number: Integer): PTicketRec;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I]^.Number = Number then
      Result := Items[I];
end;

end.
