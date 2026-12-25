unit StkStore;

interface

uses Classes, StkTypes, ItemIndex;

procedure SaveItems(const FileName: string; Items: TItemIndex);
procedure LoadItems(const FileName: string; Items: TItemIndex);

implementation

uses SysUtils;

const
  Signature = $314B5453;

type
  TStoreMove = packed record
    Kind: Byte;
    Day: Integer;
    Quantity: Currency;
    Cost: Currency;
  end;

  TStoreFile = class
  private
    FStream: TFileStream;
  public
    constructor Create(const FileName: string; Mode: Word);
    destructor Destroy; override;
    procedure PutInteger(Value: Integer);
    procedure PutCurrency(const Value: Currency);
    procedure PutText(const Value: string);
    function GetInteger: Integer;
    function GetCurrency: Currency;
    function GetText: string;
    procedure PutItem(Item: TStockItem);
    function GetItem: TStockItem;
  end;

constructor TStoreFile.Create(const FileName: string; Mode: Word);
begin
  inherited Create;
  FStream := TFileStream.Create(FileName, Mode);
end;

destructor TStoreFile.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

procedure TStoreFile.PutInteger(Value: Integer);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TStoreFile.PutCurrency(const Value: Currency);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TStoreFile.PutText(const Value: string);
var
  Raw: AnsiString;
  Size: Word;
begin
  Raw := AnsiString(Value);
  Size := Length(Raw);
  FStream.WriteBuffer(Size, SizeOf(Size));
  if Size > 0 then
    FStream.WriteBuffer(Raw[1], Size);
end;

function TStoreFile.GetInteger: Integer;
begin
  FStream.ReadBuffer(Result, SizeOf(Result));
end;

function TStoreFile.GetCurrency: Currency;
begin
  FStream.ReadBuffer(Result, SizeOf(Result));
end;

function TStoreFile.GetText: string;
var
  Raw: AnsiString;
  Size: Word;
begin
  FStream.ReadBuffer(Size, SizeOf(Size));
  SetLength(Raw, Size);
  if Size > 0 then
    FStream.ReadBuffer(Raw[1], Size);
  Result := string(Raw);
end;

procedure TStoreFile.PutItem(Item: TStockItem);
var
  I: Integer;
  Rec: TStoreMove;
begin
  PutText(Item.Code);
  PutText(Item.Description);
  PutInteger(Item.Measure);
  PutCurrency(Item.Minimum);
  PutInteger(Item.MoveCount);
  for I := 0 to Item.MoveCount - 1 do
  begin
    Rec.Kind := Ord(Item.Moves[I].Kind);
    Rec.Day := Trunc(Item.Moves[I].Day);
    Rec.Quantity := Item.Moves[I].Quantity;
    Rec.Cost := Item.Moves[I].Cost;
    FStream.WriteBuffer(Rec, SizeOf(Rec));
    PutText(Item.Moves[I].Document);
  end;
end;

function TStoreFile.GetItem: TStockItem;
var
  Code, Description: string;
  I, Measure, Total: Integer;
  Rec: TStoreMove;
begin
  Code := GetText;
  Description := GetText;
  Measure := GetInteger;
  Result := TStockItem.Create(Code, Description, Measure, GetCurrency);
  try
    Total := GetInteger;
    for I := 1 to Total do
    begin
      FStream.ReadBuffer(Rec, SizeOf(Rec));
      if Rec.Kind > Ord(High(TMoveKind)) then
        raise EStockError.Create('Stock file is damaged');
      Result.AddMove(TMoveKind(Rec.Kind), Rec.Day, Rec.Quantity, Rec.Cost, GetText);
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure SaveItems(const FileName: string; Items: TItemIndex);
var
  Store: TStoreFile;
  I: Integer;
begin
  Store := TStoreFile.Create(FileName, fmCreate);
  try
    Store.PutInteger(Signature);
    Store.PutInteger(Items.Count);
    for I := 0 to Items.Count - 1 do
      Store.PutItem(Items[I]);
  finally
    Store.Free;
  end;
end;

procedure LoadItems(const FileName: string; Items: TItemIndex);
var
  Store: TStoreFile;
  I, Total: Integer;
begin
  Store := TStoreFile.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if Store.GetInteger <> Signature then
      raise EStockError.CreateFmt('%s is not a stock file', [FileName]);
    Items.Clear;
    Total := Store.GetInteger;
    for I := 1 to Total do
      Items.Add(Store.GetItem);
  finally
    Store.Free;
  end;
end;

end.
