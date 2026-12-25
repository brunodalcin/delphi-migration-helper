unit ObjFile;

interface

uses Classes, FleetModel, ObjIndex;

type
  { Writes objects one after the other and notes where each one begins }
  TObjectWriter = class
  private
    FText: string;
    FNames: TStringList;
    FIndex: TObjectIndex;
  public
    constructor Create(AIndex: TObjectIndex);
    destructor Destroy; override;
    procedure Write(Item: TFleetObject);
    property Text: string read FText;
  end;

  TObjectReader = class
  private
    FText: string;
    FPosition: Integer;
    function ReadLine: string;
  public
    constructor Create(const AText: string);
    function AtEnd: Boolean;
    function Read: TFleetObject;
    property Position: Integer read FPosition write FPosition;
  end;

implementation

uses SysUtils, ObjProps;

const
  Eol = #13#10;

constructor TObjectWriter.Create(AIndex: TObjectIndex);
begin
  inherited Create;
  FIndex := AIndex;
  FNames := TStringList.Create;
end;

destructor TObjectWriter.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TObjectWriter.Write(Item: TFleetObject);
var
  I: Integer;
begin
  Item.Check;
  FIndex.Add(Item, Length(FText));
  FText := FText + Format('object %s %d', [Item.ClassName, Item.Id]) + Eol;
  ListProperties(Item, FNames);
  for I := 0 to FNames.Count - 1 do
    FText := FText + '  ' + FNames[I] + ' = ' + PropertyText(Item, FNames[I]) + Eol;
  FText := FText + 'end' + Eol;
end;

constructor TObjectReader.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
end;

function TObjectReader.AtEnd: Boolean;
begin
  Result := FPosition >= Length(FText);
end;

function TObjectReader.ReadLine: string;
var
  Start: Integer;
begin
  Start := FPosition + 1;
  while (FPosition < Length(FText)) and (FText[FPosition + 1] <> #13) do
    Inc(FPosition);
  Result := Trim(Copy(FText, Start, FPosition - Start + 1));
  Inc(FPosition, 2);
end;

function TObjectReader.Read: TFleetObject;
var
  Line, Name: string;
  P: Integer;
begin
  Line := ReadLine;
  if Copy(Line, 1, 7) <> 'object ' then
    raise EFleetError.CreateFmt('An object was expected: %s', [Line]);
  Delete(Line, 1, 7);
  P := Pos(' ', Line);
  Result := FleetClassOf(Copy(Line, 1, P - 1)).Create(StrToInt(Copy(Line, P + 1, 10)));
  try
    repeat
      if AtEnd then
        raise EFleetError.CreateFmt('Object %d has no end', [Result.Id]);
      Line := ReadLine;
      if Line <> 'end' then
      begin
        P := Pos(' = ', Line);
        Name := Copy(Line, 1, P - 1);
        SetPropertyText(Result, Name, Copy(Line, P + 3, MaxInt));
      end;
    until Line = 'end';
    Result.Check;
  except
    Result.Free;
    raise;
  end;
end;

end.
