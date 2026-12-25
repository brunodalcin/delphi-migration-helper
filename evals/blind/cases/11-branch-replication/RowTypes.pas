unit RowTypes;

interface

uses SysUtils, Classes, Variants;

type
  ERowError = class(Exception);

  TRowField = class
  private
    FName: string;
    FValue: Variant;
    FIsKey: Boolean;
  public
    constructor Create(const AName: string; const AValue: Variant; AIsKey: Boolean);
    property Name: string read FName;
    property Value: Variant read FValue;
    property IsKey: Boolean read FIsKey;
  end;

  TRow = class
  private
    FTable: string;
    FFields: TList;
    function GetCount: Integer;
    function GetField(Index: Integer): TRowField;
  public
    constructor Create(const ATable: string);
    destructor Destroy; override;
    procedure AddKey(const Name: string; const Value: Variant);
    procedure AddField(const Name: string; const Value: Variant);
    function HasKey: Boolean;
    property Table: string read FTable;
    property Count: Integer read GetCount;
    property Fields[Index: Integer]: TRowField read GetField; default;
  end;

implementation

constructor TRowField.Create(const AName: string; const AValue: Variant; AIsKey: Boolean);
begin
  inherited Create;
  if AName = '' then
    raise ERowError.Create('Field without a name');
  FName := UpperCase(AName);
  FValue := AValue;
  FIsKey := AIsKey;
end;

constructor TRow.Create(const ATable: string);
begin
  inherited Create;
  FTable := UpperCase(ATable);
  FFields := TList.Create;
end;

destructor TRow.Destroy;
var
  I: Integer;
begin
  for I := 0 to FFields.Count - 1 do
    TRowField(FFields[I]).Free;
  FFields.Free;
  inherited Destroy;
end;

function TRow.GetCount: Integer;
begin
  Result := FFields.Count;
end;

function TRow.GetField(Index: Integer): TRowField;
begin
  Result := TRowField(FFields[Index]);
end;

procedure TRow.AddKey(const Name: string; const Value: Variant);
begin
  FFields.Add(TRowField.Create(Name, Value, True));
end;

procedure TRow.AddField(const Name: string; const Value: Variant);
begin
  FFields.Add(TRowField.Create(Name, Value, False));
end;

function TRow.HasKey: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Count - 1 do
    if Fields[I].IsKey then
      Result := True;
end;

end.
