unit LibReaders;

interface

uses Classes, LibTypes;

type
  TReaderList = class
  private
    FReaders: TList;
    function GetCount: Integer;
    function GetReader(Index: Integer): TReader;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add(Id: Integer; const Name: string; Teacher: Boolean): TReader;
    function Find(Id: Integer): TReader;

    { number|name|T or S|debt in cents|remarks }
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Count: Integer read GetCount;
    property Readers[Index: Integer]: TReader read GetReader; default;
  end;

implementation

uses SysUtils, LibSecret;

const
  TypeLetters: array[Boolean] of Char = ('S', 'T');

constructor TReaderList.Create;
begin
  inherited Create;
  FReaders := TList.Create;
end;

destructor TReaderList.Destroy;
begin
  Clear;
  FReaders.Free;
  inherited Destroy;
end;

procedure TReaderList.Clear;
var
  I: Integer;
begin
  for I := 0 to FReaders.Count - 1 do
    TReader(FReaders[I]).Free;
  FReaders.Clear;
end;

function TReaderList.GetCount: Integer;
begin
  Result := FReaders.Count;
end;

function TReaderList.GetReader(Index: Integer): TReader;
begin
  Result := TReader(FReaders[Index]);
end;

function TReaderList.Add(Id: Integer; const Name: string; Teacher: Boolean): TReader;
var
  I: Integer;
begin
  if (Id < 1) or (Id > 999999) or (Trim(Name) = '') or (Pos('|', Name) > 0) then
    raise ELibraryError.CreateFmt('Invalid reader %d', [Id]);
  for I := 0 to Count - 1 do
    if Readers[I].Id = Id then
      raise ELibraryError.CreateFmt('Reader %d exists already', [Id]);
  Result := TReader.Create;
  Result.Id := Id;
  Result.Name := Trim(Name);
  Result.Teacher := Teacher;
  FReaders.Add(Result);
end;

function TReaderList.Find(Id: Integer): TReader;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Readers[I];
    if Result.Id = Id then
      Exit;
  end;
  raise ELibraryError.CreateFmt('Reader %d not found', [Id]);
end;

procedure TReaderList.SaveToFile(const FileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    for I := 0 to Count - 1 do
      Lines.Add(Format('%d|%s|%s|%d|%s', [Readers[I].Id, Readers[I].Name,
        TypeLetters[Readers[I].Teacher], Round(Readers[I].Debt * 100),
        HideText(Readers[I].Remarks, Readers[I].Id)]));
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

procedure TReaderList.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  I, Id: Integer;
  Line, Name: string;
  Reader: TReader;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Line = '' then
        Continue;
      Id := StrToInt(TakeField(Line));
      Name := TakeField(Line);
      Reader := Add(Id, Name, TakeField(Line) = TypeLetters[True]);
      Reader.Debt := StrToInt(TakeField(Line));
      Reader.Debt := Reader.Debt / 100;
      Reader.Remarks := ShowText(TakeField(Line), Id);
    end;
  finally
    Lines.Free;
  end;
end;

end.
