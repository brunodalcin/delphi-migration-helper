program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ChequeBatch;
const
  OldFile = 'E90300004A6F73E920476F6EE7616C7665732096204D450000000000000000000000303431373AE2' +
    '0100000000005520EA030000506164617269612043656E7472616C00000000000000000000000000' +
    '0000303030316722000000000000909F';

procedure CheckWords(Amount: Currency; const Expected: string);
var
  Words: string;
begin
  ClearBatch;
  AddCheque(1, 'X', '0001', Amount);
  Words := ChequeWords(1);
  Check(Length(Words) = 90, 'width of the words');
  while (Words <> '') and (Words[Length(Words)] = '*') do
    Delete(Words, Length(Words), 1);
  Check(Trim(Words) = Expected, 'words of ' + Expected);
end;

var
  Payee: string;
  Failed: Boolean;
begin
  Payee := 'Jos' + Txt([$E9]) + ' Gon' + Txt([$E7]) + 'alves ' + Txt([$2013]) + ' ME';
  CheckWords(1234.5, 'One thousand two hundred and thirty-four and 50/100');
  CheckWords(1000000, 'One million and 00/100');
  CheckWords(0.07, 'Zero and 07/100');
  CheckWords(0.3, 'Zero and 30/100');
  CheckWords(100.01, 'One hundred and 01/100');
  CheckWords(70019.99, 'Seventy thousand nineteen and 99/100');
  ClearBatch;
  AddCheque(1001, Payee, '0417', 1234.5);
  AddCheque(1002, 'Padaria Central', '0001', 88.07);
  SaveBatch('new.dat');
  Check(ReadHex('new.dat') = OldFile, 'saved bytes');
  WriteHex('old.dat', OldFile);
  ClearBatch;
  LoadBatch('old.dat');
  Check(BatchCount = 2, 'count from old file');
  Check(ChequePayee(1001) = Payee, 'payee from old file');
  Check(BatchTotal = 1322.57, 'total from old file');
  WriteHex('bad.dat', Copy(OldFile, 1, 9) + '1' + Copy(OldFile, 11, MaxInt));
  Failed := False;
  try
    LoadBatch('bad.dat');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'changed file refused');
  Writeln('PASS');
end.
