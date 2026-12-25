unit AuHouse;

interface

{ Board is the name of the memory that the screen reads }
procedure OpenSale(const House: string; Number: Integer; const Board: string);
procedure CloseSale;
procedure LoadLots(const FileName: string);
procedure RegisterBidder(Paddle: Integer; const Name, City: string; Limit: Currency;
  Dealer: Boolean);
{ Returns the number of bids that count for this sale }
function LoadWrittenBids(const FileName: string): Integer;
{ Puts the next lot on the stand and returns its number, or 0 when there is none }
function NextLot: Integer;
procedure Bid(Paddle, Amount: Integer);
function CurrentAmount: Integer;
function CurrentPaddle: Integer;
function AskingAmount: Integer;
{ Returns True when the lot was sold }
function Knock: Boolean;
procedure Withdraw(Lot: Integer);
function LotState(Lot: Integer): string;
function TotalFor(Paddle: Integer): Currency;
function PaymentFor(const Seller: string): Currency;
procedure PrintSlip(Paddle: Integer; const Device: string);
procedure SaveResults(const FileName: string);

implementation

uses SysUtils, AuTypes, AuLots, AuBidders, AuBidFile, AuSale, AuBoard, AuPrinter, AuInvoice,
  AuResults;

var
  HouseName: string;
  SaleNumber: Integer;
  Lots: TLotList;
  Bidders: TBidderList;
  Written: TWrittenBids;
  Stand: TStand;
  Screen: TBoard;

procedure NeedOpen;
begin
  if Lots = nil then
    raise EAuctionError.Create('No sale is open');
end;

procedure NeedStand;
begin
  if Stand = nil then
    raise EAuctionError.Create('No lot is on the stand');
end;

procedure CloseSale;
begin
  FreeAndNil(Stand);
  FreeAndNil(Screen);
  FreeAndNil(Bidders);
  FreeAndNil(Lots);
  Written := nil;
end;

procedure OpenSale(const House: string; Number: Integer; const Board: string);
begin
  CloseSale;
  HouseName := House;
  SaleNumber := Number;
  Lots := TLotList.Create;
  Bidders := TBidderList.Create;
  Screen := TBoard.Create(Board);
  Screen.Clear(House);
end;

procedure LoadLots(const FileName: string);
begin
  NeedOpen;
  Lots.LoadFromFile(FileName);
end;

procedure RegisterBidder(Paddle: Integer; const Name, City: string; Limit: Currency;
  Dealer: Boolean);
begin
  NeedOpen;
  Bidders.Register(Paddle, Name, City, Limit, Dealer);
end;

function LoadWrittenBids(const FileName: string): Integer;
begin
  NeedOpen;
  Written := ReadWrittenBids(FileName, SaleNumber);
  Result := Length(Written);
end;

procedure ShowStand;
begin
  Screen.Show(Stand.Lot.Number, Stand.Amount, Stand.Asking, Stand.Paddle, Stand.Lot.Title);
end;

function NextLot: Integer;
var
  Lot: TLot;
begin
  NeedOpen;
  if Stand <> nil then
    raise EAuctionError.Create('The lot on the stand is not finished');
  Result := 0;
  Lot := Lots.NextWaiting;
  if Lot = nil then
  begin
    Screen.Clear('The end');
    Exit;
  end;
  Stand := TStand.Create(Lot, Bidders, Written);
  ShowStand;
  Result := Lot.Number;
end;

procedure Bid(Paddle, Amount: Integer);
begin
  NeedStand;
  Stand.Bid(Paddle, Amount);
  ShowStand;
end;

function CurrentAmount: Integer;
begin
  NeedStand;
  Result := Stand.Amount;
end;

function CurrentPaddle: Integer;
begin
  NeedStand;
  Result := Stand.Paddle;
end;

function AskingAmount: Integer;
begin
  NeedStand;
  Result := Stand.Asking;
end;

function Knock: Boolean;
begin
  NeedStand;
  Stand.Finish;
  Result := Stand.Lot.State = lsSold;
  Screen.Clear(StateNames[Stand.Lot.State]);
  FreeAndNil(Stand);
end;

procedure Withdraw(Lot: Integer);
begin
  NeedOpen;
  if Lots.Get(Lot).State <> lsWaiting then
    raise EAuctionError.CreateFmt('Lot %d is %s', [Lot, StateNames[Lots.Get(Lot).State]]);
  Lots.Get(Lot).State := lsWithdrawn;
end;

function LotState(Lot: Integer): string;
begin
  NeedOpen;
  Result := StateNames[Lots.Get(Lot).State];
end;

function TotalFor(Paddle: Integer): Currency;
begin
  NeedOpen;
  Result := SumsOf(Lots, Bidders.Get(Paddle)).Total;
end;

function PaymentFor(const Seller: string): Currency;
begin
  NeedOpen;
  Result := SellerAmount(Lots, Seller);
end;

procedure PrintSlip(Paddle: Integer; const Device: string);
var
  Printer: TSlipPrinter;
begin
  NeedOpen;
  Printer := TSlipPrinter.Create;
  try
    PrintInvoice(Printer, HouseName, Lots, Bidders.Get(Paddle));
    Printer.PrintTo(Device);
  finally
    Printer.Free;
  end;
end;

procedure SaveResults(const FileName: string);
begin
  NeedOpen;
  WriteResults(FileName, HouseName, SaleNumber, Lots);
end;

initialization

finalization
  CloseSale;

end.
