program CaseTest;
{$APPTYPE CONSOLE}
uses Windows, SysUtils, TestKit, CbOffice;

procedure WriteLines(const FileName: string; const L: array of string);
var
  F: TextFile;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  for I := 0 to High(L) do
    Writeln(F, L[I]);
  CloseFile(F);
end;

{ Each byte of the file as one character }
function FileText(const FileName: string): string;
var
  Hex: string;
  I: Integer;
begin
  Hex := ReadHex(FileName);
  Result := '';
  for I := 1 to Length(Hex) div 2 do
    Result := Result + Char(StrToInt('$' + Copy(Hex, I * 2 - 1, 2)));
end;

procedure SameText(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]),
      What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

procedure SameFile(const FileName, Expected: string);
begin
  SameText(FileText(FileName), Expected, FileName);
end;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

{ The text of a block for the clipboard, each byte as one character }
function BlockText(Block: HGLOBAL): string;
var
  P: PByte;
begin
  Result := '';
  Check(Block <> 0, 'block for the clipboard');
  P := GlobalLock(Block);
  Check(P <> nil, 'block for the clipboard can be read');
  while P^ <> 0 do
  begin
    Result := Result + Char(P^);
    Inc(P);
  end;
  GlobalUnlock(Block);
  GlobalFree(Block);
end;

var
  Code, Codes, Pair: string;
  Failed: Boolean;
begin
  WriteLines('blue.txt', ['..oooooo..', 'oooooooooo', 'oooooxoooo', 'ooooo.oooo', 'wwoooossss']);
  WriteLines('red.txt', ['ooo', 'ooo']);
  WriteLines('shows.txt', ['7|Azul|O Pagador de Promessas ' + Txt([$2013]) + ' S' + Char($E3) + 'o Paulo|14|20040318|2030|98|1600',
    '8|Azul|Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + Char($E3) + 'o do Drag' + Char($E3) + 'o|0|20040318|1500|120|1605',
    '12|Vermelha|Fim|18|20040319|1700|60|1000']);
  OpenOffice('Cine Para' + Char($ED) + 'so', 'journal.txt');
  AddHall('Azul', 'blue.txt');
  AddHall('Vermelha', 'red.txt');
  LoadProgramme('shows.txt');
  Check((FreeCount(7) = 44) and (FreeCount(12) = 6), 'free seats');
  WriteLines('late.txt', ['13|Vermelha|Curta|0|20040319|1815|30|500']);
  Failed := False;
  try
    LoadProgramme('late.txt');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'time for cleaning');

  Check(SuggestSeats(7, 2) = 'D4 D5', 'best seats for two');
  SaveText('s1.txt', SuggestSeats(7, 2));
  Pair := SuggestSeats(7, 2);
  HoldSeats(7, Pair);
  Check(SuggestSeats(7, 5) = 'B3 B4 B5 B6 B7', 'best seats for five');
  SaveText('s2.txt', SuggestSeats(7, 5));
  Check(SuggestSeats(12, 4) = '', 'no four seats together');
  Check(SellSeats(7, Pair, 'full', 30, False) = 32, 'price of the evening');
  HoldSeats(8, 'E7 E8 D1');
  Check(SellSeats(8, 'E7 E8', 'half', 9, False) = 21.84, 'half in the afternoon, on a sofa');
  Check(SellSeats(8, 'D1', 'member', 40, False) = 8.99, 'member');
  HoldSeats(7, 'a4');
  Failed := False;
  try
    SellSeats(7, 'A4', 'full', 11, True);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'too young');
  Check(SellSeats(7, 'A4', 'invited', 12, True) = 0, 'with an adult');
  Failed := False;
  try
    HoldSeats(7, 'A5 A4');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed and (SoldCount(7) = 3), 'seat that is sold');
  RefundSeat(8, 'D1', 'member');
  HoldSeats(7, 'B1');

  Code := BarCode(7, Copy(Pair, 1, 2), 'full');
  Codes := Code + ' ' + BarCode(8, 'E7', 'half') + ' ' + BarCode(12, 'A1', 'invited');
  SaveText('codes.txt', Codes);
  Check(Codes = '000070404092E91012 000080507157201493 000120101330CC0499', 'codes of the tickets');
  Check(GateOpens(7, Code), 'gate opens');
  Check(not GateOpens(7, BarCode(7, 'D1', 'full')), 'seat was not sold');
  Check(not GateOpens(8, Code), 'code of another show');
  Code[9] := '9';
  Check(not GateOpens(7, Code), 'changed code');
  SaveText('ticket.txt', PrintTicket(8, 'E7', 'half'));
  SameFile('ticket.txt', 'Cine Para' + Char($ED) + 'so                        '#13#10 +
    'Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + Char($E3) + 'o do '#13#10 +
    '18/03/2004 15:00             Azul E7'#13#10 +
    'half                           10.92'#13#10 +
    '000080507157201493'#13#10);

  SaveSeats(7, 'seats.dat');
  Check(ReadHex('seats.dat') = '07000000B094000005001E0020202D582D2D2D2D202020202020202020202020202020202020202020202D2D2D' +
    '2D2D2D2D2D2D2D20202020202020202020202020202020202020202D2D2D2D2D232D2D2D2D2020202020202020' +
    '2020202020202020202020202D2D2D5858202D2D2D2D20202020202020202020202020202020202020202D2D2D' +
    '2D2D2D2D2D2D2D2020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020202020202020202020202020202020202020' +
    '202020202020202020202020202020202020202020202020202020', 'map of the seats');
  SaveText('prog.txt', ProgrammeText);
  SameFile('prog.txt', 'Cine Para' + Char($ED) + 'so'#13#10 +
    '18/03/2004 20:30 Azul    O Pagador de Promessas ' + Char($96) + ' S' + Char($E3) + 'o P  40'#13#10 +
    '18/03/2004 15:00 Azul    Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + '  42'#13#10 +
    '19/03/2004 17:00 VermelhaFim                              6'#13#10);
  SameText(BlockText(ProgrammeBlock), FileText('prog.txt'), 'programme for the clipboard');
  CloseOffice;
  SameFile('journal.txt', 'sale|7|D4 D5|3200|O Pagador de Promessas ' + Char($96) + ' S' + Char($E3) + 'o Paulo'#13#10 +
    'sale|8|E7 E8|2184|Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + Char($E3) + 'o do Drag' + Char($E3) + 'o'#13#10 +
    'sale|8|D1|899|Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + Char($E3) + 'o do Drag' + Char($E3) + 'o'#13#10 +
    'sale|7|A4|0|O Pagador de Promessas ' + Char($96) + ' S' + Char($E3) + 'o Paulo'#13#10 +
    'refund|8|D1|899|Os Tr' + Char($EA) + 's Mosqueteiros e o Cora' + Char($E7) + Char($E3) + 'o do Drag' + Char($E3) + 'o'#13#10);
  Check(CashOf('journal.txt') = 53.84, 'cash');

  WriteLines('journal2.txt', ['sale|1|A1|100|Old']);
  OpenOffice('Cine Para' + Char($ED) + 'so', 'journal2.txt');
  AddHall('Azul', 'blue.txt');
  AddHall('Vermelha', 'red.txt');
  LoadProgramme('shows.txt');
  LoadSeats(7, 'seats.dat');
  Check((SoldCount(7) = 3) and (FreeCount(7) = 41), 'seats of the file');
  HoldSeats(12, 'A1');
  SellSeats(12, 'A1', 'full', 18, False);
  CloseOffice;
  SameFile('journal2.txt', 'sale|1|A1|100|Old'#13#10'sale|12|A1|1000|Fim'#13#10);
  Writeln('PASS');
end.
