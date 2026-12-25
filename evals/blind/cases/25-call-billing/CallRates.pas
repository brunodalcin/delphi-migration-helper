unit CallRates;

interface

uses CallTypes, CallPrefix;

type
  TRate = record
    Minute: Currency;        { price of one minute in the full period }
    Reduced: Integer;        { percent of the price from 21h to 7h and on Sundays }
    FirstSeconds: Integer;   { least time charged }
    StepSeconds: Integer;    { then in steps of }
  end;

  TRateTable = class
  private
    FPrefixes: TPrefixTree;
    FRates: array[TCallKind] of TRate;
    procedure ParsePrefix(const Line: string);
    procedure ParseRate(const Line: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    procedure Rate(Call: TCall);
    property Prefixes: TPrefixTree read FPrefixes;
  end;

function IsReduced(Stamp: TDateTime): Boolean;

implementation

uses SysUtils, Classes;

const
  FreeSeconds = 3;     { shorter calls were not answered }

constructor TRateTable.Create;
begin
  inherited Create;
  FPrefixes := TPrefixTree.Create;
end;

destructor TRateTable.Destroy;
begin
  FPrefixes.Free;
  inherited Destroy;
end;

function IsReduced(Stamp: TDateTime): Boolean;
var
  Hour, Minute, Second, Milli: Word;
begin
  DecodeTime(Stamp, Hour, Minute, Second, Milli);
  Result := (DayOfWeek(Stamp) = 1) or (Hour >= 21) or (Hour < 7);
end;

function KindByName(const Name: string): TCallKind;
begin
  for Result := Low(TCallKind) to High(TCallKind) do
    if SameText(KindNames[Result], Trim(Name)) then
      Exit;
  raise ECallError.CreateFmt('Unknown kind of call: %s', [Name]);
end;

function ParsePrice(const Text: string): Currency;
var
  P: Integer;
  Whole, Fraction: string;
begin
  P := Pos('.', Text);
  if P = 0 then
    P := Length(Text) + 1;
  Whole := Copy(Text, 1, P - 1);
  Fraction := Copy(Copy(Text, P + 1, 4) + '0000', 1, 4);
  Result := StrToInt(Whole) + StrToInt(Fraction) / 10000;
end;

procedure Split(const Line: string; Parts: TStrings);
var
  Rest: string;
  P: Integer;
begin
  Parts.Clear;
  Rest := Line;
  repeat
    P := Pos(';', Rest);
    if P = 0 then
      P := Length(Rest) + 1;
    Parts.Add(Trim(Copy(Rest, 1, P - 1)));
    Delete(Rest, 1, P);
  until Rest = '';
end;

{ P;prefix;name;kind }
procedure TRateTable.ParsePrefix(const Line: string);
var
  Parts: TStringList;
begin
  Parts := TStringList.Create;
  try
    Split(Line, Parts);
    if Parts.Count <> 4 then
      raise ECallError.CreateFmt('Invalid prefix: %s', [Line]);
    FPrefixes.Add(Parts[1], Parts[2], KindByName(Parts[3]));
  finally
    Parts.Free;
  end;
end;

{ R;kind;price of the minute;percent in the reduced period;first seconds;step }
procedure TRateTable.ParseRate(const Line: string);
var
  Parts: TStringList;
  Kind: TCallKind;
begin
  Parts := TStringList.Create;
  try
    Split(Line, Parts);
    if Parts.Count <> 6 then
      raise ECallError.CreateFmt('Invalid rate: %s', [Line]);
    Kind := KindByName(Parts[1]);
    FRates[Kind].Minute := ParsePrice(Parts[2]);
    FRates[Kind].Reduced := StrToInt(Parts[3]);
    FRates[Kind].FirstSeconds := StrToInt(Parts[4]);
    FRates[Kind].StepSeconds := StrToInt(Parts[5]);
    if FRates[Kind].StepSeconds < 1 then
      raise ECallError.CreateFmt('Invalid step: %s', [Line]);
  finally
    Parts.Free;
  end;
end;

procedure TRateTable.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  FPrefixes.Clear;
  FillChar(FRates, SizeOf(FRates), 0);
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
      if Copy(Lines[I], 1, 2) = 'P;' then
        ParsePrefix(Lines[I])
      else if Copy(Lines[I], 1, 2) = 'R;' then
        ParseRate(Lines[I])
      else if Trim(Lines[I]) <> '' then
        raise ECallError.CreateFmt('Line not understood: %s', [Lines[I]]);
  finally
    Lines.Free;
  end;
end;

{ Units are steps of time. The cost is calculated in ten thousandths and rounded up. }
procedure TRateTable.Rate(Call: TCall);
var
  Rate: TRate;
  Charged: Integer;
  Price: Int64;
begin
  if not FPrefixes.Find(Call.Number, Call.Destination, Call.Kind) then
  begin
    Call.Destination := 'Unknown';
    Call.Kind := ckLocal;
  end;
  Call.Units := 0;
  Call.Cost := 0;
  if (Call.Kind = ckFree) or (Call.Seconds <= FreeSeconds) then
    Exit;
  Rate := FRates[Call.Kind];
  if Rate.StepSeconds = 0 then
    raise ECallError.CreateFmt('There is no rate for %s calls', [KindNames[Call.Kind]]);
  Charged := Call.Seconds;
  if Charged < Rate.FirstSeconds then
    Charged := Rate.FirstSeconds;
  Call.Units := (Charged + Rate.StepSeconds - 1) div Rate.StepSeconds;
  Charged := Call.Units * Rate.StepSeconds;
  Price := Round(Rate.Minute * 10000);
  if IsReduced(Call.Started) then
    Price := Price * Rate.Reduced div 100;
  Price := (Price * Charged + 59) div 60;       { ten thousandths }
  Price := (Price + 99) div 100;                { cents }
  Call.Cost := Price;
  Call.Cost := Call.Cost / 100;
end;

end.
