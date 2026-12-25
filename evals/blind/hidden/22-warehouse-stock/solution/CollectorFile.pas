unit CollectorFile;

interface

uses Classes;

type
  TCountLine = class
  public
    Code: string;
    Quantity: Currency;
    Clerk: string;
    Partial: Boolean;
  end;

  { What the portable collector brings back from a count of the warehouse }
  TCountList = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TCountLine;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure LoadFromFile(const FileName: string);
    function QuantityOf(const Code: string; var Quantity: Currency): Boolean;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TCountLine read GetItem; default;
  end;

implementation

uses SysUtils, StkTypes;

type
  TCountRec = packed record
    Code: array[1..CodeSize] of AnsiChar;
    Quantity: Integer;                    { thousandths }
    Clerk: array[1..3] of AnsiChar;
    Mark: AnsiChar;                         { P when the shelf was not finished, * when deleted }
  end;

constructor TCountList.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TCountList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TCountList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TCountLine(FItems[I]).Free;
  FItems.Clear;
end;

function TCountList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TCountList.GetItem(Index: Integer): TCountLine;
begin
  Result := TCountLine(FItems[Index]);
end;

procedure TCountList.LoadFromFile(const FileName: string);
var
  F: file of TCountRec;
  Rec: TCountRec;
  Line: TCountLine;
begin
  Clear;
  AssignFile(F, FileName);
  FileMode := 0;
  Reset(F);
  try
    while not Eof(F) do
    begin
      Read(F, Rec);
      if Rec.Mark = '*' then
        Continue;
      if Rec.Quantity < 0 then
        raise EStockError.CreateFmt('Collector file: negative count of %s',
          [Trim(string(Rec.Code))]);
      Line := TCountLine.Create;
      FItems.Add(Line);
      Line.Code := Trim(string(Rec.Code));
      Line.Quantity := Rec.Quantity / 1000;
      Line.Clerk := Trim(string(Rec.Clerk));
      Line.Partial := Rec.Mark = 'P';
    end;
  finally
    CloseFile(F);
    FileMode := 2;
  end;
end;

{ The same item may be in several shelves. }
function TCountList.QuantityOf(const Code: string; var Quantity: Currency): Boolean;
var
  I: Integer;
begin
  Result := False;
  Quantity := 0;
  for I := 0 to Count - 1 do
    if Items[I].Code = Code then
    begin
      Result := True;
      Quantity := Quantity + Items[I].Quantity;
      if Items[I].Partial then
      begin
        Result := False;
        Exit;
      end;
    end;
end;

end.
