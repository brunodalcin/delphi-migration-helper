unit SettingTypes;

interface

uses SysUtils, Classes;

type
  ESettingsError = class(Exception);

  TSetting = class
  private
    FName: string;
    FValue: string;
    FSecret: Boolean;
  public
    constructor Create(const AName, AValue: string; ASecret: Boolean);
    property Name: string read FName;
    property Value: string read FValue write FValue;
    property Secret: Boolean read FSecret write FSecret;
  end;

  TSettingList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TSetting;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Find(const Name: string): TSetting;
    procedure Put(const Name, Value: string; Secret: Boolean);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TSetting read GetItem; default;
  end;

function ValidName(const Name: string): Boolean;

implementation

function ValidName(const Name: string): Boolean;
var
  I: Integer;
begin
  Result := Name <> '';
  for I := 1 to Length(Name) do
    if not (Name[I] in ['A'..'Z', 'a'..'z', '0'..'9', '.', '_']) then
      Result := False;
end;

constructor TSetting.Create(const AName, AValue: string; ASecret: Boolean);
begin
  inherited Create;
  if not ValidName(AName) then
    raise ESettingsError.CreateFmt('Invalid setting name "%s"', [AName]);
  FName := AName;
  FValue := AValue;
  FSecret := ASecret;
end;

constructor TSettingList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TSettingList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TSettingList.Clear;
var
  I: Integer;
begin
  for I := FItems.Count - 1 downto 0 do
    Items[I].Free;
  FItems.Clear;
end;

function TSettingList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TSettingList.GetItem(Index: Integer): TSetting;
begin
  Result := TSetting(FItems[Index]);
end;

function TSettingList.Find(const Name: string): TSetting;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, Name) then
    begin
      Result := Items[I];
      Break;
    end;
end;

procedure TSettingList.Put(const Name, Value: string; Secret: Boolean);
var
  Setting: TSetting;
begin
  Setting := Find(Name);
  if Setting = nil then
    FItems.Add(TSetting.Create(Name, Value, Secret))
  else
  begin
    Setting.Value := Value;
    Setting.Secret := Secret;
  end;
end;

end.
