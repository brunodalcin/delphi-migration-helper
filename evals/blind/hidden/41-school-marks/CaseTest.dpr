program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, SmSchool;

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

var
  Joao, Dash, History: string;
  Failed: Boolean;
begin
  Joao := 'Gon' + Char($E7) + 'alves, Jo' + Char($E3) + 'o';
  Dash := Txt([$2013]);
  WriteLines('roll.txt', ['12;"' + Joao + '";7a;03/05/1991;"Maria; or Pedro"',
    '7;"Prado, Ana";7A;21/11/1990;"Helena Prado"', '9;Bia;7A;01/02/1991;Rui',
    '30;"Dias, Caio";8B;09/09/1989;Luiza', '31;Davi;8B;10/09/1989;Lia']);
  WriteLines('marks.txt', ['12;Maths;1;4,4;1', '12;Maths;1;3,3;1', '12;Maths;1;5,5;1',
    '12;Maths;2;8,8;2', '12;Maths;2;8,8;1', '12;"Hist' + Char($F3) + 'ria ' + Dash + ' Arte";1;6,45',
    '7;Maths;1;10', '7;Maths;2;7,9;3']);
  OpenYear('Escola S' + Char($E3) + 'o Jorge ' + Dash + ' Centro', 2003);
  LoadRoll('roll.txt');
  Check(StudentCount = 5, 'students');
  Check(ClassList = '7A,8B', 'classes');
  Failed := False;
  try
    LoadMarks('marks.txt');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'mark with two decimals refused');

  OpenYear('Escola S' + Char($E3) + 'o Jorge ' + Dash + ' Centro', 2003);
  LoadRoll('roll.txt');
  WriteLines('marks.txt', ['12;Maths;1;4,4;1', '12;Maths;1;3,3;1', '12;Maths;1;5,5;1',
    '12;Maths;2;8,8;2', '12;Maths;2;8,8;1', '12;"Hist' + Char($F3) + 'ria ' + Dash + ' Arte";1;6,4',
    '12;"Hist' + Char($F3) + 'ria ' + Dash + ' Arte";3;8,3;3',
    '7;Maths;1;10', '7;Maths;2;7,9;3', '7;Maths;2;7,8;1', '9;Maths;1;7,9;1', '9;Maths;1;8,5;1',
    '9;Maths;1;8,7;1', '9;Maths;1;8,1;3', '30;Maths;4;3,9', '31;Maths;1;8;1', '31;Maths;2;9;1']);
  LoadMarks('marks.txt');
  Check(TermAverage(12, 'maths', 1) = 4.4, 'average of 4.4, 3.3 and 5.5');
  Check(TermAverage(12, 'Maths', 2) = 8.8, 'average of three times 8.8');
  Check(TermAverage(9, 'Maths', 1) = 8.2, 'the rest is dropped');
  Check(TermAverage(7, 'Maths', 2) = 7.8, 'rest of the weighted average is dropped');
  Check(YearAverage(12, 'Maths') = 6.6, 'average of the year');
  Check(TermAverage(12, 'Maths', 4) = -1, 'term without marks');
  AddAttendance(12, 'PPPPPAPPLLPL');
  AddAttendance(31, 'PPAAJ');
  AddAttendance(31, 'PPPPA');
  JudgeStudents;
  Check(OutcomeText(12) = 'passed', 'passed');
  Check(OutcomeText(30) = 'failed by marks', 'failed by marks');
  Check(OutcomeText(31) = 'failed by absences', 'failed by absences');
  Check((PlaceInClass(7) = 1) and (PlaceInClass(9) = 2) and (PlaceInClass(12) = 3), 'places');
  SaveReportCards('7a', 'cards.rtf');
  SameFile('cards.rtf', '{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0 Arial;}}'#13#10 +
    '\pard\qc\fs32\b Escola S\''e3o Jorge \''96 Centro\b0\par'#13#10 +
    '\pard\fs24 Prado, Ana (7A)\par'#13#10 +
    '\trowd\cellx3000\cellx3900\cellx4800\cellx5700\cellx6600\cellx7700'#13#10 +
    '\intbl\fs20 Maths\cell 10,0\cell 7,8\cell -\cell -\cell 8,9\cell\row'#13#10 +
    '\pard\fs20\b 2003: passed, 0 absences\b0\par'#13#10 +
    '\page'#13#10 +
    '\pard\qc\fs32\b Escola S\''e3o Jorge \''96 Centro\b0\par'#13#10 +
    '\pard\fs24 Bia (7A)\par'#13#10 +
    '\trowd\cellx3000\cellx3900\cellx4800\cellx5700\cellx6600\cellx7700'#13#10 +
    '\intbl\fs20 Maths\cell 8,2\cell -\cell -\cell -\cell 8,2\cell\row'#13#10 +
    '\pard\fs20\b 2003: passed, 0 absences\b0\par'#13#10 +
    '\page'#13#10 +
    '\pard\qc\fs32\b Escola S\''e3o Jorge \''96 Centro\b0\par'#13#10 +
    '\pard\fs24 Gon\''e7alves, Jo\''e3o (7A)\par'#13#10 +
    '\trowd\cellx3000\cellx3900\cellx4800\cellx5700\cellx6600\cellx7700'#13#10 +
    '\intbl\fs20 Hist\''f3ria \''96 Arte\cell 6,4\cell -\cell 8,3\cell -\cell 7,3\cell\row'#13#10 +
    '\trowd\cellx3000\cellx3900\cellx4800\cellx5700\cellx6600\cellx7700'#13#10 +
    '\intbl\fs20 Maths\cell 4,4\cell 8,8\cell -\cell -\cell 6,6\cell\row'#13#10 +
    '\pard\fs20\b 2003: passed, 2 absences\b0\par'#13#10 +
    '\page'#13#10 +
    '}'#13#10);

  WriteHex('book.dat', 'D2070C000000476F6EE7616C7665732C204A6FE36F2020202020202020202020202020' +
    '2020202020202020202020364320201C025200');
  AddToBook('book.dat');
  Check(ReadHex('book.dat') = 'D2070C000000476F6EE7616C7665732C204A6FE36F202020202020202020202020202020202020202020202020' +
    '20364320201C025200D30707000000507261646F2C20416E612020202020202020202020202020202020202020' +
    '20202020202020202020374120207A035000D30709000000426961202020202020202020202020202020202020' +
    '202020202020202020202020202020202020203741202034035000D3070C000000476F6EE7616C7665732C204A' +
    '6FE36F2020202020202020202020202020202020202020202020202037412020B7025002D3071F000000446176' +
    '692020202020202020202020202020202020202020202020202020202020202020202020203842202052034103' +
    'D3071E000000446961732C204361696F2020202020202020202020202020202020202020202020202020202020' +
    '203842202086014D00', 'year book');
  History := BookHistory('book.dat', 12);
  Check(History = '2002 ' + Joao + ': recovery exam'#13#10'2003 ' + Joao + ': passed'#13#10,
    'history of a student');

  WriteLines('letter.txt', ['Dear {guardian},', '', '{name} ({class}, born {birth}) has {absences} absences',
    'and the result of {year} is: {outcome}. {} {this is not a place, it is much too long}',
    'Dire' + Char($E7) + Char($E3) + 'o, {school}']);
  LoadLetter('letter.txt');
  Check(LetterPlaces = 8, 'places of the letter');
  SaveText('merged.txt', LetterFor(12));
  SameFile('merged.txt', 'Dear Maria; or Pedro,'#13#10 +
    #13#10 +
    'Gon' + Char($E7) + 'alves, Jo' + Char($E3) + 'o (7A, born 03-05-1991) has 2 absences'#13#10 +
    'and the result of 2003 is: passed. {} {this is not a place, it is much too long}'#13#10 +
    'Dire' + Char($E7) + Char($E3) + 'o, Escola S' + Char($E3) + 'o Jorge ' + Char($96) + ' Centro'#13#10);
  WriteLines('letter2.txt', ['Dear {mother}']);
  LoadLetter('letter2.txt');
  Failed := False;
  try
    LetterFor(12);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'letter with an unknown place');
  Writeln('PASS');
end.
