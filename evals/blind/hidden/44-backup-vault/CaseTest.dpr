program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, BvVault;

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

procedure WriteBytes(const FileName: string; Count: Integer);
var
  I, Value: Integer;
  Hex: string;
begin
  Hex := '';
  Value := 7;
  for I := 1 to Count do
  begin
    Value := (Value * 109 + 57) mod 65536;
    Hex := Hex + IntToHex(Value div 256, 2);
  end;
  WriteHex(FileName, Hex);
end;

var
  Report, Password: string;
  I: Integer;
  Failed: Boolean;
begin
  Report := 'Relat' + Char($F3) + 'rio';
  Password := 'S' + Char($E3) + 'o Jo' + Char($E3) + 'o ' + Txt([$20AC]) + ' 2004 backup';
  SaveText('a.txt', 'one two three, one two three, one two four: ' + Report + ' ' + Report + ' ' + Report);
  WriteBytes('b.bin', 90);
  WriteHex('empty.txt', '');
  CreateVault('plain.bv', '', 1);
  AddFile('a.txt', 'C:\Docs\' + Report + '.txt', '2004-02-28');
  AddFile('b.bin', '/data/b.bin', '2004-03-01');
  AddFile('empty.txt', 'data\empty.txt', '2003-12-31');
  Check(FileCount = 3, 'files');
  Check(HasFile('docs\' + 'RELAT' + Char($D3) + 'RIO.TXT'), 'path in another case');
  CloseVault;
  Check(ReadHex('plain.bv') = '42564C5402000000010000005FD68C0C030000009D000000FF6F6E652074776F207F74687265652C200E0FFE0E' +
    '02666F75723A2052FF656C6174F372696F06090F696F035DC019EAE61490BC633082654FE0C891E7B201AB27F0' +
    '87E0CBA7781C4FA3AD0BEE70C519A5591A712F6BC9000A72AE7170F965325E4E496D907B770F814DCBC36F4FE1' +
    'F754CE14D5ECD6814AB5330402E971396885DB7BA945EE12000000446F63735C52656C6174F372696F2E747874' +
    '24CA3101490000002B0000000C702BC2011800000000EE0A000000646174615C622E62696E6DCA31015A000000' +
    '5A00000003EF97EA004300000000EE0E000000646174615C656D7074792E747874FFA631010000000000000000' +
    '00000000009D000000007B000000', 'vault without a password');

  CreateVault('hidden.bv', Password, $89ABCDEF);
  AddFile('a.txt', Report + '.txt', '2004-02-28');
  AddFile('b.bin', 'data\old\of the year before\' + 'b.bin', '2004-03-01');
  CloseVault;
  Check(ReadHex('hidden.bv') = '42564C5402000100EFCDAB89918B9E0F020000009D000000BD51EE4BB33C2D8397384CE2D58FEE5195A6471092' +
    '26EA806B5A966FA05218EC899A9F243210E9DB19751755582C2885623DFDB362BE1EC440E5B1C2B3F6118C6C91' +
    '8C9A7FF97730BFE55B5784F49B19FF92AB387DD9DB5EFEBE3DB18A6BB1D7DB0B1627B99A169EA9F1453134D4A5' +
    '0C52A76EF97004325979DAC9CAC154563E7BA34035BAEE0D00000052656C6174F372696F2E74787424CA310149' +
    '0000002B0000000C702BC2011800000000EE21000000646174615C6F6C645C6F66207468652079656172206265' +
    '666F72655C622E62696E6DCA31015A0000005A00000003EF97EA00430000000064000000', 'vault with a password');

  WriteHex('old.bv', ReadHex('hidden.bv'));
  Failed := False;
  try
    OpenVault('old.bv', 'other');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'wrong password');
  OpenVault('old.bv', Password);
  SaveText('list.txt', ListText('*'));
  SameFile('list.txt', 'Relat' + Char($F3) + 'rio.txt                    2004-02-28      73  58% C22B700C packed'#13#10 +
    '...\old\of the year before\b.bin 2004-03-01      90 100% EA97EF03 stored'#13#10 +
    '2 file(s), 163 bytes'#13#10);
  Check(TestVault, 'every file is good');
  RestoreFile(Report + '.txt', 'a2.txt');
  RestoreFile('data/old/of the year before/b.bin', 'b2.bin');
  Check(ReadHex('a2.txt') = ReadHex('a.txt'), 'text restored');
  Check(ReadHex('b2.bin') = ReadHex('b.bin'), 'bytes restored');

  Report := '';
  for I := 1 to 400 do
    Report := Report + 'line ' + IntToStr(I * I mod 97) + #13#10;
  SaveText('long.txt', Report);
  AddFile('long.txt', 'log\today.log', '2004-03-02');
  AddFile('a.txt', 'log\today.log', '2004-03-03');
  AddFile('long.txt', 'log\first.log', '2004-01-10');
  RestoreFile('log\first.log', 'long2.txt');
  Check(FileText('long2.txt') = Report, 'long text restored');
  Check((FileCount = 4) and (DayOfFile('LOG\Today.log') = '2004-03-03'), 'newer file replaces');
  WriteLines('rules.txt', ['# rules', 'log\f*.log; *.tmp = 30', '*.log=60', '*b.bi?=1']);
  Check(ApplyRules('rules.txt', '2004-03-02') = 1, 'files that are too old');
  Check(not HasFile('log\first.log'), 'old file is gone');
  Check(RemoveFiles('*.xyz;*.bin') = 1, 'removed by mask');
  Check(CompactVault('small.bv') > 1000, 'space saved');
  OpenVault('small.bv', Password);
  Check((FileCount = 2) and TestVault, 'compact vault');
  Check(RestoreAll('log\*', '.') = 1, 'restored by mask');
  Check(ReadHex('today.log') = ReadHex('a.txt'), 'file restored by mask');
  CloseVault;
  WriteHex('broken.bv', Copy(ReadHex('hidden.bv'), 1, 60) + '0000' +
    Copy(ReadHex('hidden.bv'), 65, MaxInt));
  OpenVault('broken.bv', Password);
  Check(not TestVault, 'damaged vault');
  Writeln('PASS');
end.
