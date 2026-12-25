unit CbTicket;

interface

uses CbTypes, CbShows;

{ The code that the gate reads: show, seat, kind and a sum with the title }
function TicketCode(Show: TShow; const Seat: TSeat; Kind: TTicketKind): string;
function CodeIsGood(Show: TShow; const Code: string): Boolean;
function SeatInCode(const Code: string): TSeat;
function TicketText(const Cinema: string; Show: TShow; const Seat: TSeat; Kind: TTicketKind): string;

implementation

uses SysUtils, CbText, CbSum, CbPrices;

const
  TicketWidth = 36;
  BodyLength = 10;

function SealOf(Show: TShow; const Body: string): string;
begin
  Result := IntToHex(SumOfText(Body + '/' + Show.Title + '/' + Zeros(Show.Day, 6)), 8);
end;

function TicketCode(Show: TShow; const Seat: TSeat; Kind: TTicketKind): string;
var
  Body: string;
begin
  Body := Zeros(Show.Id, 5) + Zeros(Seat.Row, 2) + Zeros(Seat.Number, 2) + IntToStr(Ord(Kind));
  Result := Body + SealOf(Show, Body);
end;

function CodeIsGood(Show: TShow; const Code: string): Boolean;
var
  Body: string;
begin
  Body := Copy(Code, 1, BodyLength);
  Result := (Length(Code) = BodyLength + 8) and (Body + SealOf(Show, Body) = Code) and
    (StrToIntDef(Copy(Body, 1, 5), 0) = Show.Id);
end;

function SeatInCode(const Code: string): TSeat;
begin
  Result := SeatOf(StrToIntDef(Copy(Code, 6, 2), 0), StrToIntDef(Copy(Code, 8, 2), 0));
end;

function TicketText(const Cinema: string; Show: TShow; const Seat: TSeat;
  Kind: TTicketKind): string;
begin
  Result := PadRight(Cinema, TicketWidth) + #13#10 + PadRight(Show.Title, TicketWidth) + #13#10 +
    PadRight(DayText(Show.Day) + ' ' + Show.Clock, 18) +
    PadLeft(Show.Hall.Name + ' ' + SeatName(Seat), 18) + #13#10 +
    PadRight(TicketNames[Kind], 18) +
    PadLeft(MoneyText(PriceOf(Show, Kind, Show.Hall.Kinds[Seat.Row, Seat.Number])), 18) + #13#10 +
    TicketCode(Show, Seat, Kind) + #13#10;
end;

end.
