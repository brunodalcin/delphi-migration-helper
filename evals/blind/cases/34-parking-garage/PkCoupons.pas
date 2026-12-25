unit PkCoupons;

interface

uses Classes, PkTypes;

type
  { Shops of the street give their customers coupons: a part of the price, or free minutes. }
  TCouponBook = class
  private
    FRules: TStringList;
    FUsed: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    procedure Use(const Coupon: string);
    function FreeMinutes(const Coupon: string): Integer;
    function Reduce(const Coupon: string; Price: TCents): TCents;
  end;

implementation

uses SysUtils;

const
  PrefixSize = 3;

constructor TCouponBook.Create;
begin
  inherited Create;
  FRules := TStringList.Create;
  FUsed := TStringList.Create;
  FUsed.Sorted := True;
end;

destructor TCouponBook.Destroy;
begin
  FUsed.Free;
  FRules.Free;
  inherited Destroy;
end;

{ Lines such as BKR=30m (half an hour) or CIN=50% }
procedure TCouponBook.LoadFromFile(const FileName: string);
begin
  FRules.LoadFromFile(FileName);
end;

function RuleOf(Rules: TStrings; const Coupon: string): string;
begin
  Result := LowerCase(Rules.Values[UpperCase(Copy(Coupon, 1, PrefixSize))]);
  if Result = '' then
    raise EGarageError.CreateFmt('Coupon %s is unknown', [Coupon]);
end;

procedure TCouponBook.Use(const Coupon: string);
begin
  RuleOf(FRules, Coupon);
  if FUsed.IndexOf(Coupon) >= 0 then
    raise EGarageError.CreateFmt('Coupon %s was used before', [Coupon]);
  FUsed.Add(Coupon);
end;

function TCouponBook.FreeMinutes(const Coupon: string): Integer;
var
  Rule: string;
begin
  Result := 0;
  if Coupon = '' then
    Exit;
  Rule := RuleOf(FRules, Coupon);
  if Rule[Length(Rule)] = 'm' then
    Result := StrToInt(Copy(Rule, 1, Length(Rule) - 1));
end;

function TCouponBook.Reduce(const Coupon: string; Price: TCents): TCents;
var
  Rule: string;
begin
  Result := Price;
  if Coupon = '' then
    Exit;
  Rule := RuleOf(FRules, Coupon);
  if Rule[Length(Rule)] = '%' then
    Result := Price - Price * StrToInt(Copy(Rule, 1, Length(Rule) - 1)) div 100;
end;

end.
