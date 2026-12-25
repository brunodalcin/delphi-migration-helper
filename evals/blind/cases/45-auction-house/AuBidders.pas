unit AuBidders;

interface

uses Classes, AuTypes;

type
  TBidderList = class
  private
    FBidders: TStringList;
    function GetCount: Integer;
    function GetBidder(Index: Integer): TBidder;
    function KeyOf(Paddle: Integer): string;
  public
    constructor Create;
    destructor Destroy; override;
    function Register(Paddle: Integer; const Name, City: string; Limit: Currency;
      Dealer: Boolean): TBidder;
    function Find(Paddle: Integer): TBidder;
    function Get(Paddle: Integer): TBidder;
    property Count: Integer read GetCount;
    property Bidders[Index: Integer]: TBidder read GetBidder; default;
  end;

implementation

uses SysUtils;

constructor TBidderList.Create;
begin
  inherited Create;
  FBidders := TStringList.Create;
  FBidders.Sorted := True;
end;

destructor TBidderList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FBidders.Count - 1 do
    FBidders.Objects[I].Free;
  FBidders.Free;
  inherited Destroy;
end;

function TBidderList.KeyOf(Paddle: Integer): string;
begin
  Result := Format('%.6d', [Paddle]);
end;

function TBidderList.GetCount: Integer;
begin
  Result := FBidders.Count;
end;

function TBidderList.GetBidder(Index: Integer): TBidder;
begin
  Result := TBidder(FBidders.Objects[Index]);
end;

function TBidderList.Register(Paddle: Integer; const Name, City: string; Limit: Currency;
  Dealer: Boolean): TBidder;
begin
  if Trim(Name) = '' then
    raise EAuctionError.Create('A bidder needs a name');
  if Find(Paddle) <> nil then
    raise EAuctionError.CreateFmt('Paddle %d is taken', [Paddle]);
  Result := TBidder.Create;
  Result.Paddle := Paddle;
  Result.Name := Name;
  Result.City := City;
  Result.Limit := Limit;
  Result.Dealer := Dealer;
  FBidders.AddObject(KeyOf(Paddle), Result);
end;

function TBidderList.Find(Paddle: Integer): TBidder;
var
  Index: Integer;
begin
  Result := nil;
  if FBidders.Find(KeyOf(Paddle), Index) then
    Result := Bidders[Index];
end;

function TBidderList.Get(Paddle: Integer): TBidder;
begin
  Result := Find(Paddle);
  if Result = nil then
    raise EAuctionError.CreateFmt('Nobody has the paddle %d', [Paddle]);
end;

end.
