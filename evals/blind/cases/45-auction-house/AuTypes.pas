unit AuTypes;

interface

uses SysUtils;

type
  EAuctionError = class(Exception);

  TLotState = (lsWaiting, lsOpen, lsSold, lsPassed, lsWithdrawn);

  TLot = class
  public
    Number: Integer;
    Title: string;
    Seller: string;
    Estimate: Integer;
    Reserve: Integer;
    State: TLotState;
    Hammer: Integer;
    Winner: Integer;
  end;

  TBidder = class
  public
    Paddle: Integer;
    Name: string;
    City: string;
    Limit: Currency;
    Dealer: Boolean;
  end;

  { A bid that was left before the sale, in whole units of money }
  TWrittenBid = record
    Lot: Integer;
    Paddle: Integer;
    Highest: Integer;
    Order: Integer;
  end;

  TWrittenBids = array of TWrittenBid;

const
  StateNames: array[TLotState] of string = ('waiting', 'open', 'sold', 'passed', 'withdrawn');

implementation

end.
