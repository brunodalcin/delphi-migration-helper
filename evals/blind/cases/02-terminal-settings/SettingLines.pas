unit SettingLines;

interface

uses Classes, SettingTypes;

procedure SettingsToLines(Settings: TSettingList; Lines: TStrings);
procedure LinesToSettings(Lines: TStrings; Settings: TSettingList);

implementation

uses SysUtils, Scramble;

const
  SecretMark = '*';

procedure SettingsToLines(Settings: TSettingList; Lines: TStrings);
var
  I: Integer;
  Setting: TSetting;
begin
  Lines.Clear;
  for I := 0 to Settings.Count - 1 do
  begin
    Setting := Settings[I];
    if Setting.Secret then
      Lines.Add(SecretMark + Setting.Name + '=' + HideText(Setting.Value))
    else
      Lines.Add(Setting.Name + '=' + Setting.Value);
  end;
end;

procedure LinesToSettings(Lines: TStrings; Settings: TSettingList);
var
  I, P: Integer;
  Line, Name, Value: string;
  Secret: Boolean;
begin
  Settings.Clear;
  for I := 0 to Lines.Count - 1 do
  begin
    Line := Lines[I];
    if Trim(Line) = '' then
      Continue;
    P := Pos('=', Line);
    if P = 0 then
      raise ESettingsError.CreateFmt('Line %d has no value', [I + 1]);
    Name := Copy(Line, 1, P - 1);
    Value := Copy(Line, P + 1, MaxInt);
    Secret := (Name <> '') and (Name[1] = SecretMark);
    if Secret then
    begin
      Delete(Name, 1, 1);
      Value := ShowText(Value);
    end;
    Settings.Put(Name, Value, Secret);
  end;
end;

end.
