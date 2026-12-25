unit AuSale;

interface

uses AuTypes, AuLots, AuBidders;

type
  { One lot on the stand. Written bids answer by themselves until their limit. }
  TStand = class
  private
    FLot: TLot;
    FAmount: Integer;
    FPaddle: Integer;
    FWritten: TWrittenBids;
    FWrittenCount: Integer;
    FBidders: TBidderList;
    procedure AnswerWritten;
    function BestWritten(Holder: Integer): Integer;
    procedure Take(Paddle, Amount: Integer);
  public
    constructor Create(Lot: TLot; Bidders: TBidderList; const Bids: TWrittenBids);
    function Asking: Integer;
    procedure Bid(Paddle, Amount: Integer);
    procedure Finish;
    property Lot: TLot read FLot;
    property Amount: Integer read FAmount;
    property Paddle: Integer read FPaddle;
  end;

implementation

uses AuSteps;

constructor TStand.Create(Lot: TLot; Bidders: TBidderList; const Bids: TWrittenBids);
var
  I: Integer;
begin
  inherited Create;
  FLot := Lot;
  FBidders := Bidders;
  SetLength(FWritten, Length(Bids));
  for I := 0 to High(Bids) do
    if (Bids[I].Lot = Lot.Number) and (Bidders.Find(Bids[I].Paddle) <> nil) then
    begin
      FWritten[FWrittenCount] := Bids[I];
      Inc(FWrittenCount);
    end;
  Lot.State := lsOpen;
  AnswerWritten;
end;

function TStand.Asking: Integer;
begin
  if FPaddle = 0 then
    Result := FirstBid(FLot.Estimate, FLot.Reserve)
  else
    Result := NextBid(FAmount);
end;

{ The highest limit answers first; with the same limit, the form that came first }
function TStand.BestWritten(Holder: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to FWrittenCount - 1 do
  begin
    if FWritten[I].Paddle = Holder then
      Continue;
    if (Result < 0) or (FWritten[I].Highest > FWritten[Result].Highest) or
      ((FWritten[I].Highest = FWritten[Result].Highest) and
      (FWritten[I].Order < FWritten[Result].Order)) then
      Result := I;
  end;
end;

procedure TStand.Take(Paddle, Amount: Integer);
begin
  FPaddle := Paddle;
  FAmount := Amount;
end;

procedure TStand.AnswerWritten;
var
  Best: Integer;
begin
  repeat
    Best := BestWritten(FPaddle);
    if (Best < 0) or (FWritten[Best].Highest < Asking) then
      Break;
    Take(FWritten[Best].Paddle, Asking);
  until False;
end;

procedure TStand.Bid(Paddle, Amount: Integer);
var
  Bidder: TBidder;
begin
  Bidder := FBidders.Get(Paddle);
  if FLot.State <> lsOpen then
    raise EAuctionError.CreateFmt('Lot %d is not open', [FLot.Number]);
  if Paddle = FPaddle then
    raise EAuctionError.CreateFmt('Paddle %d has the bid already', [Paddle]);
  if (Amount < Asking) or (OnLadder(Amount) <> Amount) then
    raise EAuctionError.CreateFmt('Wrong bid: %d', [Amount]);
  if (Bidder.Limit > 0) and (Amount > Bidder.Limit) then
    raise EAuctionError.CreateFmt('Paddle %d is over the limit', [Paddle]);
  Take(Paddle, Amount);
  AnswerWritten;
end;

procedure TStand.Finish;
begin
  if (FPaddle = 0) or (FAmount < FLot.Reserve) then
  begin
    FLot.State := lsPassed;
    Exit;
  end;
  FLot.State := lsSold;
  FLot.Hammer := FAmount;
  FLot.Winner := FPaddle;
end;

end.
