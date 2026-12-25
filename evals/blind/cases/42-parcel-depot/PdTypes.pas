unit PdTypes;

interface

uses SysUtils;

type
  EDepotError = class(Exception);

  TParcelState = (psExpected, psReceived, psOnRoute, psDelivered, psReturned);

  TParcel = class
  public
    Code: string;
    Sender: string;
    Receiver: string;
    Street: string;
    PostCode: string;
    Grams: Integer;
    Depth, Width, Height: Integer;
    CashOnDelivery: Currency;
    State: TParcelState;
    Zone: string;
    Attempts: Integer;
    SignedBy: string;
    Signature: string;
  end;

const
  StateNames: array[TParcelState] of string = ('expected', 'in the depot', 'on route',
    'delivered', 'returned');

function MoneyText(Value: Currency): string;

implementation

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

end.
