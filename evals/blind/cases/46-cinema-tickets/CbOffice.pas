unit CbOffice;

interface

uses Windows;

procedure OpenOffice(const Cinema, JournalFile: string);
procedure CloseOffice;
procedure AddHall(const Name, PlanFile: string);
procedure LoadProgramme(const FileName: string);
{ Seats are written as A12 and separated by spaces }
function SuggestSeats(Show, Count: Integer): string;
procedure HoldSeats(Show: Integer; const Seats: string);
procedure FreeSeats(Show: Integer; const Seats: string);
{ Sells seats that are held and returns the price of all }
function SellSeats(Show: Integer; const Seats, Kind: string; Age: Integer;
  WithAdult: Boolean): Currency;
procedure RefundSeat(Show: Integer; const Seat, Kind: string);
function FreeCount(Show: Integer): Integer;
function SoldCount(Show: Integer): Integer;
function PrintTicket(Show: Integer; const Seat, Kind: string): string;
function BarCode(Show: Integer; const Seat, Kind: string): string;
{ What the gate asks: the code is good and the seat was sold }
function GateOpens(Show: Integer; const Code: string): Boolean;
procedure SaveSeats(Show: Integer; const FileName: string);
procedure LoadSeats(Show: Integer; const FileName: string);
function ProgrammeText: string;
{ The programme for the clipboard, as a block of global memory for CF_TEXT }
function ProgrammeBlock: HGLOBAL;
function CashOf(const JournalFile: string): Currency;

implementation

uses SysUtils, CbTypes, CbText, CbHall, CbShows, CbSeller, CbPrices, CbTicket, CbSeatFile,
  CbJournal, CbClip;

var
  CinemaName: string;
  Programme: TProgramme;
  Journal: TJournal;

function ShowOf(Id: Integer): TShow;
begin
  if Programme = nil then
    raise ECinemaError.Create('The office is closed');
  Result := Programme.Get(Id);
end;

procedure CloseOffice;
begin
  FreeAndNil(Journal);
  FreeAndNil(Programme);
end;

procedure OpenOffice(const Cinema, JournalFile: string);
begin
  CloseOffice;
  CinemaName := Cinema;
  Programme := TProgramme.Create;
  Journal := TJournal.Create(JournalFile);
end;

procedure AddHall(const Name, PlanFile: string);
begin
  Programme.AddHall(Name, PlanFile);
end;

procedure LoadProgramme(const FileName: string);
begin
  Programme.LoadFromFile(FileName);
end;

function SuggestSeats(Show, Count: Integer): string;
begin
  Result := SeatNames(BestSeats(ShowOf(Show).Hall, Count));
end;

procedure HoldSeats(Show: Integer; const Seats: string);
begin
  MarkSeats(ShowOf(Show).Hall, ParseSeats(Seats), ssFree, ssHeld);
end;

procedure FreeSeats(Show: Integer; const Seats: string);
begin
  MarkSeats(ShowOf(Show).Hall, ParseSeats(Seats), ssHeld, ssFree);
end;

procedure Note(const What: string; Show: TShow; const Seats: string; Amount: Currency);
begin
  Journal.Add(What + '|' + IntToStr(Show.Id) + '|' + Seats + '|' +
    IntToStr(Round(Amount * 100)) + '|' + Show.Title);
end;

function SellSeats(Show: Integer; const Seats, Kind: string; Age: Integer;
  WithAdult: Boolean): Currency;
var
  S: TShow;
  List: TSeats;
  I: Integer;
begin
  S := ShowOf(Show);
  if not AgeAllowed(S, Age, WithAdult) then
    raise ECinemaError.CreateFmt('%s is not for %d years', [S.Title, Age]);
  List := ParseSeats(Seats);
  Result := 0;
  for I := 0 to High(List) do
    Result := Result + PriceOf(S, TicketKindOf(Kind), S.Hall.Kinds[List[I].Row, List[I].Number]);
  MarkSeats(S.Hall, List, ssHeld, ssSold);
  Note('sale', S, SeatNames(List), Result);
end;

procedure RefundSeat(Show: Integer; const Seat, Kind: string);
var
  S: TShow;
  List: TSeats;
begin
  S := ShowOf(Show);
  List := ParseSeats(Seat);
  if Length(List) <> 1 then
    raise ECinemaError.Create('Only one seat at a time');
  MarkSeats(S.Hall, List, ssSold, ssFree);
  Note('refund', S, SeatNames(List), PriceOf(S, TicketKindOf(Kind),
    S.Hall.Kinds[List[0].Row, List[0].Number]));
end;

function FreeCount(Show: Integer): Integer;
begin
  Result := ShowOf(Show).Hall.CountIn(ssFree);
end;

function SoldCount(Show: Integer): Integer;
begin
  Result := ShowOf(Show).Hall.CountIn(ssSold);
end;

function PrintTicket(Show: Integer; const Seat, Kind: string): string;
begin
  Result := TicketText(CinemaName, ShowOf(Show), ParseSeat(Seat), TicketKindOf(Kind));
end;

function BarCode(Show: Integer; const Seat, Kind: string): string;
begin
  Result := TicketCode(ShowOf(Show), ParseSeat(Seat), TicketKindOf(Kind));
end;

function GateOpens(Show: Integer; const Code: string): Boolean;
var
  Seat: TSeat;
begin
  Result := CodeIsGood(ShowOf(Show), Code);
  if not Result then
    Exit;
  Seat := SeatInCode(Code);
  Result := ShowOf(Show).Hall.States[Seat.Row, Seat.Number] = ssSold;
end;

procedure SaveSeats(Show: Integer; const FileName: string);
begin
  SaveSeatFile(FileName, ShowOf(Show));
end;

procedure LoadSeats(Show: Integer; const FileName: string);
begin
  LoadSeatFile(FileName, ShowOf(Show));
end;

function ProgrammeText: string;
var
  I: Integer;
begin
  Result := CinemaName + #13#10;
  for I := 0 to Programme.Count - 1 do
    Result := Result + DayText(Programme[I].Day) + ' ' + Programme[I].Clock + ' ' +
      PadRight(Programme[I].Hall.Name, 8) + PadRight(Programme[I].Title, 30) +
      PadLeft(IntToStr(Programme[I].Hall.CountIn(ssFree)), 4) + #13#10;
end;

function ProgrammeBlock: HGLOBAL;
begin
  Result := TextBlock(ProgrammeText);
end;

function CashOf(const JournalFile: string): Currency;
begin
  Result := JournalSum(JournalFile, 'sale') - JournalSum(JournalFile, 'refund');
end;

initialization

finalization
  CloseOffice;

end.
