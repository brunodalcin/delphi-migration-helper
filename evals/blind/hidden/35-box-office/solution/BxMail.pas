unit BxMail;

interface

uses BxShows, BxOrders;

{ The message that confirms an order, ready for the mail server. The form is in docs/mail.md }
function BuildMail(Show: TShow; Order: TOrder): string;

implementation

uses SysUtils, BxTypes, BxText, BxTicket;

const
  Eol = #13#10;
  MaxLine = 72;

{ Quoted-printable, with long lines cut by an equals sign }
function QuoteText(const Text: string): string;
var
  I, Width: Integer;
  Part: string;
  Bytes: AnsiString;
begin
  Result := '';
  Width := 0;
  Bytes := AnsiString(Text);
  for I := 1 to Length(Bytes) do
  begin
    if Bytes[I] in [#13, #10] then
    begin
      Result := Result + Char(Bytes[I]);
      Width := 0;
      Continue;
    end;
    if (Bytes[I] = '=') or (Bytes[I] > #126) then
      Part := '=' + IntToHex(Ord(Bytes[I]), 2)
    else
      Part := Char(Bytes[I]);
    if Width + Length(Part) > MaxLine then
    begin
      Result := Result + '=' + Eol;
      Width := 0;
    end;
    Result := Result + Part;
    Inc(Width, Length(Part));
  end;
end;

function BuildMail(Show: TShow; Order: TOrder): string;
var
  Body: string;
begin
  Body := 'Dear ' + Order.Buyer + ',' + Eol + Eol +
    'thank you for your order. We look forward to seeing you at "' + Show.Title + '" on ' +
    DateText(Show.Day) + ' at ' + Show.Time + ', ' + Show.Map.Hall.Title + '.' + Eol +
    'Seats: ' + SeatsText(Order.Seats) + Eol +
    'Paid: EUR ' + CentsText(Order.Total) + Eol +
    'Your code at the door: ' + PickupCode(Order) + Eol;
  Result := 'To: ' + Order.Email + Eol +
    'Subject: Order ' + IntToStr(Order.Id) + Eol +
    'MIME-Version: 1.0' + Eol +
    'Content-Type: text/plain; charset=windows-1252' + Eol +
    'Content-Transfer-Encoding: quoted-printable' + Eol + Eol + QuoteText(Body);
end;

end.
