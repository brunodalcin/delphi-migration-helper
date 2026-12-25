program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, SettingTypes, TerminalSettings;
const
  OldFile = '5B7365616C65642073657474696E67735D0D0A73686F702E6E616D653D436166E920962043656E74' +
    '726F0D0A7072696E7465722E706F72743D393130300D0A2A62616E6B2E6B65793D44413642464543' +
    '4442433035363933393737413234380D0A7365616C3D31363834464336380D0A';
var
  Shop, Password: string;
  Failed: Boolean;
begin
  Shop := 'Caf' + Txt([$E9]) + ' ' + Txt([$2013]) + ' Centro';
  Password := Txt([$20AC]) + 'x9' + Txt([$E3]) + '-abcdef';
  SetSetting('shop.name', Shop);
  SetSetting('printer.port', '9100');
  SetSecret('bank.key', Password);
  SaveSettings('new.cfg');
  Check(ReadHex('new.cfg') = OldFile, 'saved bytes');
  WriteHex('old.cfg', OldFile);
  ClearSettings;
  LoadSettings('old.cfg');
  Check(SettingCount = 3, 'count from old file');
  Check(GetSetting('SHOP.NAME', '') = Shop, 'text from old file');
  Check(GetSetting('bank.key', '') = Password, 'secret from old file');
  Check(GetNumber('printer.port', 0) = 9100, 'number from old file');
  SaveSettings('again.cfg');
  Check(ReadHex('again.cfg') = OldFile, 'bytes after load and save');
  WriteHex('bad.cfg', StringReplace(OldFile, '39313030', '39313031', []));
  Failed := False;
  try
    LoadSettings('bad.cfg');
  except
    on ESettingsError do
      Failed := True;
  end;
  Check(Failed, 'changed file refused');
  Writeln('PASS');
end.
