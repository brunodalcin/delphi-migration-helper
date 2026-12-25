unit HtTypes;

interface

uses SysUtils;

type
  EHotelError = class(Exception);

  TRoomState = (rsClean, rsDirty, rsBlocked);
  TStayState = (ssBooked, ssInHouse, ssLeft, ssCancelled);
  TChargeKind = (ckRoom, ckPhone, ckMinibar, ckService, ckDiscount, ckPayment);

  TPhoneCall = record
    Extension: Integer;
    Start: TDateTime;
    Seconds: Integer;
    Number: string;
    Pulses: Integer;
    Outgoing: Boolean;
  end;

  TPhoneCalls = array of TPhoneCall;

const
  ChargeNames: array[TChargeKind] of string = ('Room', 'Telephone', 'Minibar', 'Services',
    'Discount', 'Payment');
  StateLetters: array[TRoomState] of Char = ('C', 'D', 'X');

{ Half cents go away from zero, as the accountant wants. }
function RoundCents(Value: Currency): Currency;
function PercentOf(Value: Currency; Percent: Currency): Currency;

implementation

function RoundCents(Value: Currency): Currency;
var
  Units: Int64;
begin
  Units := Round(Value * 10000);
  if Units >= 0 then
    Units := (Units + 50) div 100
  else
    Units := (Units - 50) div 100;
  Result := Units;
  Result := Result / 100;
end;

function PercentOf(Value: Currency; Percent: Currency): Currency;
begin
  Result := RoundCents(Value * Percent / 100);
end;

end.
