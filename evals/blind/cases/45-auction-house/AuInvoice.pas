unit AuInvoice;

interface

uses AuTypes, AuLots, AuPrinter;

type
  TSums = record
    Lots: Integer;
    Hammer: Currency;
    Premium: Currency;
    Tax: Currency;
    Total: Currency;
  end;

function PremiumOf(Hammer: Integer): Currency;
function SumsOf(Lots: TLotList; Bidder: TBidder): TSums;
function SellerAmount(Lots: TLotList; const Seller: string): Currency;
procedure PrintInvoice(Printer: TSlipPrinter; const House: string; Lots: TLotList;
  Bidder: TBidder);

implementation

uses SysUtils, AuText;

const
  { In hundredths: 20 per cent until 50000, and 12 on what is above }
  LowPremium = 20;
  HighPremium = 12;
  PremiumLimit = 50000;
  TaxPercent = 9;
  SellerPercent = 10;
  LowestFee = 15;

function PremiumOf(Hammer: Integer): Currency;
begin
  if Hammer <= PremiumLimit then
    Result := Hammer * LowPremium
  else
    Result := PremiumLimit * LowPremium + (Hammer - PremiumLimit) * HighPremium;
  Result := Result / 100;
end;

{ Dealers pay no tax on the premium }
function SumsOf(Lots: TLotList; Bidder: TBidder): TSums;
var
  I: Integer;
begin
  Result.Lots := 0;
  Result.Hammer := 0;
  Result.Premium := 0;
  Result.Tax := 0;
  for I := 0 to Lots.Count - 1 do
    if (Lots[I].State = lsSold) and (Lots[I].Winner = Bidder.Paddle) then
    begin
      Inc(Result.Lots);
      Result.Hammer := Result.Hammer + Lots[I].Hammer;
      Result.Premium := Result.Premium + PremiumOf(Lots[I].Hammer);
    end;
  if not Bidder.Dealer then
  begin
    Result.Tax := Round(Result.Premium * TaxPercent);
    Result.Tax := Result.Tax / 100;
  end;
  Result.Total := Result.Hammer + Result.Premium + Result.Tax;
end;

function SellerAmount(Lots: TLotList; const Seller: string): Currency;
var
  I: Integer;
  Fee: Currency;
begin
  Result := 0;
  for I := 0 to Lots.Count - 1 do
    if (Lots[I].State = lsSold) and AnsiSameText(Lots[I].Seller, Seller) then
    begin
      Fee := Lots[I].Hammer * SellerPercent;
      Fee := Fee / 100;
      if Fee < LowestFee then
        Fee := LowestFee;
      Result := Result + Lots[I].Hammer - Fee;
    end;
end;

procedure PrintInvoice(Printer: TSlipPrinter; const House: string; Lots: TLotList;
  Bidder: TBidder);
var
  Sums: TSums;
  I: Integer;
begin
  Sums := SumsOf(Lots, Bidder);
  if Sums.Lots = 0 then
    raise EAuctionError.CreateFmt('Paddle %d bought nothing', [Bidder.Paddle]);
  Printer.Title(House);
  Printer.Line(Format('%d %s', [Bidder.Paddle, Bidder.Name]));
  Printer.Line(Bidder.City);
  Printer.Rule;
  for I := 0 to Lots.Count - 1 do
    if (Lots[I].State = lsSold) and (Lots[I].Winner = Bidder.Paddle) then
      Printer.Line(Right(IntToStr(Lots[I].Number), 4) + ' ' + Left(Lots[I].Title, 30) +
        Right(MoneyOfWhole(Lots[I].Hammer), 13));
  Printer.Rule;
  Printer.Line(Left('Hammer', 34) + Right(Money(Sums.Hammer), 14));
  Printer.Line(Left('Premium', 34) + Right(Money(Sums.Premium), 14));
  if Sums.Tax > 0 then
    Printer.Line(Left('Tax on the premium', 34) + Right(Money(Sums.Tax), 14));
  Printer.Box('To pay ' + Money(Sums.Total));
end;

end.
