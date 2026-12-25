unit CbPrices;

interface

uses CbTypes, CbShows;

function PriceOf(Show: TShow; Kind: TTicketKind; SeatKind: TSeatKind): Currency;
function AgeAllowed(Show: TShow; Age: Integer; WithAdult: Boolean): Boolean;

implementation

uses SysUtils;

const
  SofaCents = 450;
  EveningStart = 17 / 24;
  AfternoonPercent = 80;
  MemberPercent = 70;

{ Until 17:00 it is cheaper; half is half of the full price of that moment }
function PriceOf(Show: TShow; Kind: TTicketKind; SeatKind: TSeatKind): Currency;
var
  Cents: Integer;
begin
  Cents := Round(Show.Price * 100);
  if Frac(Show.Start) < EveningStart - 1 / 86400 then
    Cents := (Cents * AfternoonPercent + 50) div 100;
  case Kind of
    tkHalf: Cents := (Cents + 1) div 2;
    tkMember: Cents := (Cents * MemberPercent + 50) div 100;
    tkInvited: Cents := 0;
  end;
  if (SeatKind = skSofa) and (Kind <> tkInvited) then
    Inc(Cents, SofaCents);
  Result := Cents;
  Result := Result / 100;
end;

{ With an adult it may be two years less, but never for 18 }
function AgeAllowed(Show: TShow; Age: Integer; WithAdult: Boolean): Boolean;
begin
  Result := Age >= Show.Rating;
  if not Result and WithAdult and (Show.Rating < 18) then
    Result := Age >= Show.Rating - 2;
end;

end.
