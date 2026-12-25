unit CbSeatFile;

interface

uses CbShows;

{ The map of the seats of a show, which the screens over the doors also read }
procedure SaveSeatFile(const FileName: string; Show: TShow);
procedure LoadSeatFile(const FileName: string; Show: TShow);

implementation

uses SysUtils, Classes, CbTypes, CbHall;

type
  TSeatRow = array[1..MaxSeats] of AnsiChar;

  TSeatPage = packed record
    Show: Integer;
    Day: Integer;
    Rows: Word;
    Seats: Word;
    Map: array[1..MaxRows] of TSeatRow;
  end;

const
  { A held seat is free again when the program starts }
  StateLetters: array[TSeatState] of AnsiChar = (' ', '-', '-', 'X', '#');

procedure SaveSeatFile(const FileName: string; Show: TShow);
var
  F: file;
  Page: TSeatPage;
  Row, Number: Integer;
begin
  Page.Show := Show.Id;
  Page.Day := Show.Day;
  Page.Rows := Show.Hall.Rows;
  Page.Seats := MaxSeats;
  for Row := 1 to MaxRows do
    for Number := 1 to MaxSeats do
      Page.Map[Row, Number] := StateLetters[Show.Hall.States[Row, Number]];
  AssignFile(F, FileName);
  Rewrite(F, 1);
  try
    BlockWrite(F, Page, SizeOf(Page));
  finally
    CloseFile(F);
  end;
end;

procedure LoadSeatFile(const FileName: string; Show: TShow);
var
  F: TFileStream;
  Page: TSeatPage;
  Row, Number: Integer;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if F.Size <> SizeOf(Page) then
      raise ECinemaError.Create('Wrong size of the map of the seats');
    F.ReadBuffer(Page, SizeOf(Page));
  finally
    F.Free;
  end;
  if (Page.Show <> Show.Id) or (Page.Day <> Show.Day) or (Page.Rows <> Show.Hall.Rows) then
    raise ECinemaError.CreateFmt('The map is not of the show %d', [Show.Id]);
  for Row := 1 to Page.Rows do
    for Number := 1 to MaxSeats do
      case Page.Map[Row, Number] of
        'X': Show.Hall.States[Row, Number] := ssSold;
        '#': Show.Hall.States[Row, Number] := ssBlocked;
        '-': Show.Hall.States[Row, Number] := ssFree;
      end;
end;

end.
