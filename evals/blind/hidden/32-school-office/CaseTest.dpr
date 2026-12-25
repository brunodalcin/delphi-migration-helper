program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, SchoolOffice;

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

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    if I <= Length(Expected) then
      Check(Got[I] = Expected[I], What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

function HexText(const Text: string; Size: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]), 2);
  Result := Result + StringOfChar('0', Size * 2 - Length(Result));
end;

const
  Dash = $2013;
  Euro = $20AC;
var
  Zoe, Remark, Expected, OldRecord: string;
  Failed: Boolean;
begin
  Zoe := 'Zo' + Txt([$EB]) + ' N' + Txt([$FA, $F1]) + 'ez';
  WriteLines('pupils.txt', ['''number;name;class;parent;groups',
    '1201;' + Zoe + ';7b;Mr. N' + Txt([$FA, $F1]) + 'ez;MF', '1202;Tom Baker;7B;Mrs. Baker;F',
    '1203;Ida Lund;7b;Mr. Lund;M', '1204;Max Stone;7B;Mrs. Stone;', '1301;Eva Moss;8A;Mr. Moss;M']);
  WriteLines('subjects.txt', ['MAT;Mathematics;*;5', 'ENG;English;*;4', 'MUS;Music;M;2',
    'FRE;French;F;3']);
  WriteLines('marks.txt', [
    '1201;MAT;1;T;8.5', '1201;MAT;1;O;9', '1201;MAT;2;T;7.25', '1201;MAT;3;E;9.1',
    '1201;ENG;1;T;6', '1201;ENG;2;T;7', '1201;ENG;3;T;8', '1201;MUS;1;O;10', '1201;MUS;2;O;9',
    '1201;MUS;3;O;9.5', '1201;FRE;1;T;5', '1201;FRE;2;H;6.33', '1201;FRE;3;E;7',
    '1202;MAT;1;T;9.5', '1202;MAT;2;T;9.5', '1202;MAT;3;T;9.5', '1202;ENG;1;T;9', '1202;ENG;2;T;9',
    '1202;ENG;3;T;9', '1202;FRE;1;T;4', '1202;FRE;2;T;4', '1202;FRE;3;T;4.5',
    '1203;MAT;1;T;9', '1203;MAT;2;T;9', '1203;MAT;3;T;9', '1203;ENG;1;T;8.8', '1203;ENG;2;T;8.8',
    '1203;ENG;3;T;8.8', '1203;MUS;1;T;10', '1203;MUS;2;T;10', '1203;MUS;3;T;10',
    '1204;MAT;1;T;3',
    '1301;MAT;1;T;4', '1301;MAT;2;T;4', '1301;MAT;3;T;4', '1301;ENG;1;T;4', '1301;ENG;2;T;4',
    '1301;ENG;3;T;4', '1301;MUS;1;T;4', '1301;MUS;2;T;4', '1301;MUS;3;T;4']);
  WriteLines('absences.txt', ['1202;12', '1202;7']);
  OpenYear('Lindenhof School', 2006);
  LoadPupils('pupils.txt');
  LoadSubjects('subjects.txt');
  LoadMarks('marks.txt');
  LoadAbsences('absences.txt');

  Check(PupilAverage(1201) = '7.83', 'average of 1201');
  Check(PupilAverage(1202) = '8.02', 'average of 1202');
  Check(PupilAverage(1203) = '9.10', 'average of 1203');
  Check(PupilAverage(1204) = '--', 'no average');
  Check(PupilOutcome(1201) = 'Passed', 'passed');
  Check(PupilOutcome(1202) = 'Council decides', 'council');
  Check(PupilOutcome(1204) = 'Incomplete', 'incomplete');
  Check(PupilOutcome(1301) = 'Repeats the year', 'repeats');
  Check((PupilPlace(1203) = 1) and (PupilPlace(1202) = 2) and (PupilPlace(1201) = 3) and
    (PupilPlace(1204) = 0), 'places');

  Expected := StringOfChar(' ', 24) + 'Lindenhof School'#13#10 + Fill(Zoe, 56) + 'class 7B'#13#10 +
    StringOfChar('=', 64) + #13#10 +
    Fill('Mathematics', 32) + '    8.70    7.25    9.10    8.53'#13#10 +
    Fill('English', 32) + '    6.00    7.00    8.00    7.25'#13#10 +
    Fill('Music', 32) + '   10.00    9.00    9.50    9.50'#13#10 +
    Fill('French', 32) + '    5.00    6.33    7.00    6.33'#13#10 +
    StringOfChar('=', 64) + #13#10 + Fill('Passed', 60) + '7.83'#13#10;
  CheckSame(ReportCard(1201), Expected, 'report card');
  Expected := 'Class 7B'#13#10'  1 ' + Fill('Ida Lund', 36) + '  9.10'#13#10'  2 ' +
    Fill('Tom Baker', 36) + '  8.02'#13#10'  3 ' + Fill(Zoe, 36) + '  7.83'#13#10 +
    Fill('Mean', 40) + '  8.31'#13#10;
  CheckSame(ClassList('7b'), Expected, 'class list');

  Remark := 'School trip ' + Txt([Dash]) + ' pay 15 ' + Txt([Euro]) + ' {cash}';
  Expected := '{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0 Arial;}}\f0\fs22 ' +
    '{\b Lindenhof School}\par'#13#10'Dear Mr. N\''fa\''f1ez,\par'#13#10 +
    'these are the results of Zo\''eb, class 7B.\par'#13#10 +
    'Average 7.83, place 3 of 4 in the class.\par'#13#10'{\b Passed}\par'#13#10 +
    'School trip \''96 pay 15 \''80 \{cash\}\par'#13#10'}';
  CheckSame(ParentLetter(1201, Remark), Expected, 'letter');
  Check(Pos('Hours missed: 19\par', ParentLetter(1202, '')) > 0, 'absences in the letter');
  SaveLetter(1201, Remark, 'letter.rtf');
  Check(ReadHex('letter.rtf') = HexText(Expected, Length(Expected)), 'letter in a file');

  Check(DiplomaOf(1201) = '2006-001201-36E50706', 'diploma');
  Check(CheckDiploma('2006-001201-36E50706', Zoe), 'genuine diploma');
  Check(CheckDiploma('1998-000077-3A280645', 'Ren' + Txt([$E9]) + ' Fabre'), 'old diploma');
  Check(not CheckDiploma('1998-000077-3A280645', 'Rene Fabre'), 'false diploma');

  OldRecord := 'D507' + 'B1040000' + HexText('Zo' + Char($EB) + ' N' + Char($FA) + Char($F1) + 'ez', 36) +
    HexText('6B', 4) + '43' + '7D02' + '0B';
  WriteHex('archive.dat', OldRecord);
  Check(ArchiveYear('archive.dat') = 4, 'pupils in the archive');
  Expected := OldRecord +
    'D607' + 'B3040000' + HexText('Ida Lund', 36) + HexText('7B', 4) + '50' + '8E03' + '01' +
    'D607' + 'B2040000' + HexText('Tom Baker', 36) + HexText('7B', 4) + '43' + '2203' + '02' +
    'D607' + 'B1040000' + HexText('Zo' + Char($EB) + ' N' + Char($FA) + Char($F1) + 'ez', 36) +
    HexText('7B', 4) + '50' + '0F03' + '03' +
    'D607' + '15050000' + HexText('Eva Moss', 36) + HexText('8A', 4) + '52' + '9001' + '01';
  Check(ReadHex('archive.dat') = Expected, 'archive file');
  Expected := '2005 6B ' + Zoe + ': 6.37, place 11, Council decides'#13#10 + '2006 7B ' + Zoe +
    ': 7.83, place 3, Passed'#13#10;
  CheckSame(ArchiveText('archive.dat', 1201), Expected, 'archive of a pupil');

  WriteLines('wrong.txt', ['1202;MUS;1;T;8']);
  Failed := False;
  try
    LoadMarks('wrong.txt');
  except
    on E: Exception do
      Failed := E.Message = 'Tom Baker does not attend Music';
  end;
  Check(Failed, 'mark of a course that the pupil does not attend');
  Writeln('PASS');
end.
