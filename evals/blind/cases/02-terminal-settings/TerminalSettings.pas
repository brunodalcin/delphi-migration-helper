unit TerminalSettings;

interface

procedure ClearSettings;
procedure SetSetting(const Name, Value: string);
procedure SetSecret(const Name, Value: string);
function GetSetting(const Name, Default: string): string;
function GetNumber(const Name: string; Default: Integer): Integer;
function SettingCount: Integer;
procedure SaveSettings(const FileName: string);
procedure LoadSettings(const FileName: string);

implementation

uses SysUtils, SettingTypes, SettingLines, SealedList;

var
  Settings: TSettingList;

procedure ClearSettings;
begin
  Settings.Clear;
end;

procedure SetSetting(const Name, Value: string);
begin
  Settings.Put(Name, Value, False);
end;

procedure SetSecret(const Name, Value: string);
begin
  Settings.Put(Name, Value, True);
end;

function GetSetting(const Name, Default: string): string;
var
  Setting: TSetting;
begin
  Setting := Settings.Find(Name);
  if Setting = nil then
    Result := Default
  else
    Result := Setting.Value;
end;

function GetNumber(const Name: string; Default: Integer): Integer;
begin
  Result := StrToIntDef(Trim(GetSetting(Name, '')), Default);
end;

function SettingCount: Integer;
begin
  Result := Settings.Count;
end;

procedure SaveSettings(const FileName: string);
var
  Lines: TSealedList;
begin
  Lines := TSealedList.Create;
  try
    SettingsToLines(Settings, Lines);
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

procedure LoadSettings(const FileName: string);
var
  Lines: TSealedList;
begin
  Lines := TSealedList.Create;
  try
    Lines.OpenSealed(FileName);
    LinesToSettings(Lines, Settings);
  finally
    Lines.Free;
  end;
end;

initialization
  Settings := TSettingList.Create;

finalization
  Settings.Free;

end.
