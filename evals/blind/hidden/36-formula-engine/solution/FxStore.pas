unit FxStore;

interface

uses Classes;

type
  { The formulas of the user, by name. The file is described in docs/library-file.md }
  TFormulaStore = class
  private
    FNames: TStringList;
    FTexts: TStringList;
    function GetCount: Integer;
    function GetName(Index: Integer): string;
    function GetText(Index: Integer): string;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Define(const Name, Text: string);
    function IndexOf(const Name: string): Integer;
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Count: Integer read GetCount;
    property Names[Index: Integer]: string read GetName;
    property Texts[Index: Integer]: string read GetText;
  end;

implementation

uses SysUtils, FxTypes;

const
  FileMark = $314C5846;
  NameSize = 31;

type
  TFormulaHeader = packed record
    Name: string[NameSize];
    TextSize: Word;
  end;

constructor TFormulaStore.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FTexts := TStringList.Create;
end;

destructor TFormulaStore.Destroy;
begin
  FTexts.Free;
  FNames.Free;
  inherited Destroy;
end;

procedure TFormulaStore.Clear;
begin
  FNames.Clear;
  FTexts.Clear;
end;

function TFormulaStore.GetCount: Integer;
begin
  Result := FNames.Count;
end;

function TFormulaStore.GetName(Index: Integer): string;
begin
  Result := FNames[Index];
end;

function TFormulaStore.GetText(Index: Integer): string;
begin
  Result := FTexts[Index];
end;

function TFormulaStore.IndexOf(const Name: string): Integer;
begin
  Result := FNames.IndexOf(UpperCase(Name));
end;

procedure TFormulaStore.Define(const Name, Text: string);
var
  Index: Integer;
begin
  if (Name = '') or (Length(Name) > NameSize) then
    raise EFormulaError.CreateFmt('A name has 1 to %d characters', [NameSize]);
  Index := IndexOf(Name);
  if Index >= 0 then
    FTexts[Index] := Text
  else
  begin
    FNames.Add(UpperCase(Name));
    FTexts.Add(Text);
  end;
end;

procedure TFormulaStore.SaveToFile(const FileName: string);
var
  F: TMemoryStream;
  Header: TFormulaHeader;
  Bytes: AnsiString;
  I, Value: Integer;
begin
  F := TMemoryStream.Create;
  try
    Value := FileMark;
    F.WriteBuffer(Value, SizeOf(Value));
    Value := Count;
    F.WriteBuffer(Value, SizeOf(Value));
    for I := 0 to Count - 1 do
    begin
      FillChar(Header, SizeOf(Header), 0);
      Header.Name := ShortString(Names[I]);
      Bytes := AnsiString(Texts[I]);
      Header.TextSize := Length(Bytes);
      F.WriteBuffer(Header, SizeOf(Header));
      F.WriteBuffer(Pointer(Bytes)^, Header.TextSize);
    end;
    F.SaveToFile(FileName);
  finally
    F.Free;
  end;
end;

procedure TFormulaStore.LoadFromFile(const FileName: string);
var
  F: TMemoryStream;
  Header: TFormulaHeader;
  Bytes: AnsiString;
  I, Mark, Total: Integer;
begin
  F := TMemoryStream.Create;
  try
    F.LoadFromFile(FileName);
    F.ReadBuffer(Mark, SizeOf(Mark));
    if Mark <> FileMark then
      raise EFormulaError.CreateFmt('%s is not a library of formulas', [FileName]);
    F.ReadBuffer(Total, SizeOf(Total));
    Clear;
    for I := 1 to Total do
    begin
      F.ReadBuffer(Header, SizeOf(Header));
      SetLength(Bytes, Header.TextSize);
      F.ReadBuffer(Pointer(Bytes)^, Header.TextSize);
      Define(string(Header.Name), string(Bytes));
    end;
  finally
    F.Free;
  end;
end;

end.
