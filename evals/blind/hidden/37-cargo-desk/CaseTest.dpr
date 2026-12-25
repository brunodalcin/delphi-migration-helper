program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, CargoDesk;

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

{ One card of 80 bytes in EBCDIC, as hexadecimal text }
function Card(const Text: string): string;
const
  Known = ' .&-/,?';
  Codes = '404B5060616B6F';
var
  I, Code: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
  begin
    case Text[I] of
      'A'..'I': Code := $C1 + Ord(Text[I]) - Ord('A');
      'J'..'R': Code := $D1 + Ord(Text[I]) - Ord('J');
      'S'..'Z': Code := $E2 + Ord(Text[I]) - Ord('S');
      '0'..'9': Code := $F0 + Ord(Text[I]) - Ord('0');
    else
      Code := StrToInt('$' + Copy(Codes, Pos(Text[I], Known) * 2 - 1, 2));
    end;
    Result := Result + IntToHex(Code, 2);
  end;
  while Length(Result) < 160 do
    Result := Result + '40';
end;

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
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

var
  Expected: string;
  Failed: Boolean;
begin
  WriteLines('countries.txt', ['DE;Germany;U', 'CN;China;O', 'DK;Denmark;U', 'CH;Switzerland;P',
    'CL;Chile;P', 'BR;Brasil;O', 'CI;C' + Txt([$F4]) + 'te d''Ivoire (Ivory Coast);P']);
  WriteLines('tariff.txt', ['84;27;0', '8471;0;0', '61;120;96', '1801;32', '22;185;150']);
  WriteLines('manifest.txt', [
    'C;msku 123456-5;M' + Txt([$FC]) + 'ller & S' + Txt([$F6]) + 'hne Import-Export GmbH;K' +
      Txt([$F6]) + 'ln;CN',
    'G;84713000;Computers, portable;120;2400;9600000', 'G;61091000;T-Shirts;300;1500;1234567',
    'C;TGHU7654320;Kaffee Br' + Txt([$FC]) + 'ck;Bremen;CI', 'G;18010000;Cocoa beans;250;15000;3000099',
    'C;HLXU2000001;Nordlicht;Flensburg;DK', 'G;22030001;Beer;10;500;99900']);
  OpenVoyage('Santa ' + Txt([$C9]) + 'lodie', '044/N', 'countries.txt', 'tariff.txt');
  LoadManifest('manifest.txt');
  Check(ContainerCount = 3, 'containers');
  Check(DutyText('MSKU1234565') = '108345.67 1481.48 17572.34', 'duty of the first');
  Check(DutyText('TGHU 765432-0') = '30000.99 960.03 4953.76', 'duty with preference');
  Check(DutyText('HLXU2000001') = '999.00 0.00 159.84', 'no duty in the union');

  Expected := 'M' + Txt([$FC]) + 'ller & S' + Txt([$F6]) + 'hne Import-E'#13#10'K' + Txt([$D6]) +
    'LN'#13#10'MSKU 123456-5  3900 kg'#13#10'From China'#13#10;
  CheckSame(DoorLabel('MSKU1234565'), Expected, 'label');
  Expected := 'Kaffee Br' + Txt([$FC]) + 'ck'#13#10'BREMEN'#13#10'TGHU 765432-0  15000 kg'#13#10 +
    'From C' + Txt([$F4]) + 'te d''Ivoire ('#13#10;
  CheckSame(DoorLabel('TGHU7654320'), Expected, 'second label');

  StartLog;
  StartLog;
  Check(Declare('declare.bin') = 3, 'declared');
  Expected := Card('H' + Fill('SANTA ELODIE', 30) + '044/N') +
    Card('CMSKU1234565MUELLER & SOEHNE IMPORT-EXPO' + 'CN' + '003900' + '00420' + '00010834567' +
      '00148148' + '01757234') +
    Card('G00184713000' + Fill('COMPUTERS, PORTABLE', 40) + '00120' + '002400' + '00009600000') +
    Card('G00261091000' + Fill('T-SHIRTS', 40) + '00300' + '001500' + '00001234567') +
    Card('CTGHU7654320' + Fill('KAFFEE BRUECK', 28) + 'CI' + '015000' + '00250' +
      '00003000099' + '00096003' + '00495376') +
    Card('G00118010000' + Fill('COCOA BEANS', 40) + '00250' + '015000' + '00003000099') +
    Card('CHLXU2000001' + Fill('NORDLICHT', 28) + 'DK' + '000500' + '00010' + '00000099900' +
      '00000000' + '00015984') +
    Card('G00122030001' + Fill('BEER', 40) + '00010' + '000500' + '00000099900') + Card('T00003000009');
  Check(ReadHex('declare.bin') = Expected, 'declaration');
  Check(Declare('again.bin') = 0, 'declared only once');
  Check(ReadHex('again.bin') = Card('H' + Fill('SANTA ELODIE', 30) + '044/N') + Card('T00000000002'),
    'empty declaration');

  WriteHex('reply.bin', Card('M ANSWER OF THE OFFICE') +
    Card('RTGHU7654320HD' + Fill('26DE0042', 18) + 'X-RAY, GATE 4') +
    Card('RMSKU1234565RL26DE00400000000017'));
  Check(TakeReply('reply.bin') = 2, 'answers');
  Check(StatusText('TGHU7654320') = 'held', 'held');
  Check(ReferenceOf('MSKU1234565') = '26DE00400000000017', 'reference');
  Check(ReadyCount = 1, 'containers for the lorry');
  StopLog;
  WriteHex('reply2.bin', Card('RTGHU7654320RL' + Fill('26DE0042', 18)));
  Check(TakeReply('reply2.bin') = 1, 'second answer');
  Check(ReadyCount = 2, 'one more for the lorry');
  Expected := 'MSKU 123456-5 loaded -> declared'#13#10'TGHU 765432-0 loaded -> declared'#13#10 +
    'HLXU 200000-1 loaded -> declared'#13#10 +
    'TGHU 765432-0 declared -> held (X-RAY, GATE 4)'#13#10 +
    'MSKU 123456-5 declared -> released'#13#10;
  CheckSame(LogText, Expected, 'log');

  Failed := False;
  try
    DutyText('MSKU1234566');
  except
    on E: Exception do
      Failed := Pos('check digit', E.Message) > 0;
  end;
  Check(Failed, 'wrong check digit');
  Writeln('PASS');
end.
