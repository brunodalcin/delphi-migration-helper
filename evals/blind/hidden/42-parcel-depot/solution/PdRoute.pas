unit PdRoute;

interface

uses Classes, PdTypes, PdParcels;

type
  TRoute = class
  private
    FStops: TList;
    function GetCount: Integer;
    function GetStop(Index: Integer): TParcel;
  public
    Zone: string;
    Driver: string;
    constructor Create(const AZone, ADriver: string);
    destructor Destroy; override;
    function Fill(Table: TParcelTable; MaxGrams: Integer): Integer;
    function Grams: Integer;
    function Cash: Currency;
    procedure SaveForTerminal(const FileName: string; Day: Integer; const Greeting: WideString);
    function SheetText: string;
    property Count: Integer read GetCount;
    property Stops[Index: Integer]: TParcel read GetStop; default;
  end;

implementation

uses SysUtils, PdSpool, PdText, PdTariff, PdCodes;

const
  TerminalMark = 'RT';
  TerminalVersion = 3;

constructor TRoute.Create(const AZone, ADriver: string);
begin
  inherited Create;
  Zone := AZone;
  Driver := ADriver;
  FStops := TList.Create;
end;

destructor TRoute.Destroy;
begin
  FStops.Free;
  inherited Destroy;
end;

function TRoute.GetCount: Integer;
begin
  Result := FStops.Count;
end;

function TRoute.GetStop(Index: Integer): TParcel;
begin
  Result := TParcel(FStops[Index]);
end;

function CompareStops(Item1, Item2: Pointer): Integer;
begin
  Result := CompareStr(TParcel(Item1).PostCode, TParcel(Item2).PostCode);
  if Result = 0 then
    Result := CompareStr(TParcel(Item1).Code, TParcel(Item2).Code);
end;

{ Parcels that were tried most often go first into the van }
function TRoute.Fill(Table: TParcelTable; MaxGrams: Integer): Integer;
var
  Attempts, I: Integer;
begin
  for Attempts := 2 downto 0 do
    for I := 0 to Table.Count - 1 do
      if (Table[I].State = psReceived) and (Table[I].Zone = Zone) and
        (Table[I].Attempts = Attempts) and (Grams + Table[I].Grams <= MaxGrams) then
      begin
        FStops.Add(Table[I]);
        Table[I].State := psOnRoute;
      end;
  FStops.Sort(CompareStops);
  Result := Count;
end;

function TRoute.Grams: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Inc(Result, Stops[I].Grams);
end;

function TRoute.Cash: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Stops[I].CashOnDelivery;
end;

procedure TRoute.SaveForTerminal(const FileName: string; Day: Integer;
  const Greeting: WideString);
var
  F: TFileStream;
  Spool: TSpool;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Spool := TSpool.Create(F);
    try
      Spool.PutMark(TerminalMark);
      Spool.Put(Byte(TerminalVersion));
      Spool.Put(Day);
      Spool.Put(Greeting);
      Spool.Put(AnsiString(Driver));
      Spool.Put(Count);
      for I := 0 to Count - 1 do
      begin
        Spool.Put(AnsiString(Stops[I].Code));
        Spool.Put(AnsiString(Stops[I].Receiver));
        Spool.Put(AnsiString(Stops[I].Street));
        Spool.Put(Stops[I].Grams);
        Spool.Put(Stops[I].CashOnDelivery);
      end;
    finally
      Spool.Free;
    end;
  finally
    F.Free;
  end;
end;

function TRoute.SheetText: string;
var
  I: Integer;
begin
  Result := 'Zone ' + Zone + ', ' + Driver + #13#10;
  for I := 0 to Count - 1 do
    Result := Result + Format('%.2d ', [I + 1]) + Bars128(Stops[I].Code) + ' ' +
      PadTo(Stops[I].Receiver, 20) + PadTo(Stops[I].PostCode, 10) +
      MoneyText(Stops[I].CashOnDelivery) + #13#10;
  Result := Result + Format('%d parcels, %d g, to collect %s', [Count, Grams, MoneyText(Cash)]) +
    #13#10;
end;

end.
