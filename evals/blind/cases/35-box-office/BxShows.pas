unit BxShows;

interface

uses Classes, BxHalls, BxSeats;

type
  TShow = class
  private
    FId: Integer;
    FTitle: string;
    FPromoter: string;
    FDay: TDateTime;
    FTime: string;
    FMap: TSeatMap;
    FZones: string;
    FPrices: array of Integer;
  public
    destructor Destroy; override;
    function PriceOf(Zone: Char): Integer;
    property Id: Integer read FId;
    property Title: string read FTitle;
    property Promoter: string read FPromoter;
    property Day: TDateTime read FDay;
    property Time: string read FTime;
    property Map: TSeatMap read FMap;
    property Zones: string read FZones;
  end;

  TShowList = class
  private
    FShows: TList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string; Halls: THallList);
    function Find(Id: Integer): TShow;
  end;

implementation

uses SysUtils, BxTypes, BxText;

destructor TShow.Destroy;
begin
  FMap.Free;
  inherited Destroy;
end;

function TShow.PriceOf(Zone: Char): Integer;
var
  P: Integer;
begin
  P := Pos(Zone, FZones);
  if P = 0 then
    raise EBoxError.CreateFmt('%s has no price for zone %s', [FTitle, Zone]);
  Result := FPrices[P - 1];
end;

constructor TShowList.Create;
begin
  inherited Create;
  FShows := TList.Create;
end;

destructor TShowList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FShows.Count - 1 do
    TShow(FShows[I]).Free;
  FShows.Free;
  inherited Destroy;
end;

{ id;title;promoter;day;time;hall;zone=cents;zone=cents... }
procedure TShowList.LoadFromFile(const FileName: string; Halls: THallList);
var
  Lines: TStringList;
  Line, Price: string;
  Show: TShow;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Show := TShow.Create;
      FShows.Add(Show);
      Show.FId := StrToInt(NextField(Line));
      Show.FTitle := NextField(Line);
      Show.FPromoter := NextField(Line);
      Show.FDay := ParseDate(NextField(Line));
      Show.FTime := NextField(Line);
      Show.FMap := TSeatMap.Create(Halls.Find(UpperCase(NextField(Line))));
      while Line <> '' do
      begin
        Price := NextField(Line);
        if (Length(Price) < 3) or (Price[2] <> '=') then
          raise EBoxError.CreateFmt('Wrong price "%s" of show %d', [Price, Show.FId]);
        Show.FZones := Show.FZones + UpCase(Price[1]);
        SetLength(Show.FPrices, Length(Show.FZones));
        Show.FPrices[High(Show.FPrices)] := StrToInt(Copy(Price, 3, Length(Price)));
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function TShowList.Find(Id: Integer): TShow;
var
  I: Integer;
begin
  for I := 0 to FShows.Count - 1 do
  begin
    Result := TShow(FShows[I]);
    if Result.Id = Id then
      Exit;
  end;
  raise EBoxError.CreateFmt('There is no show %d', [Id]);
end;

end.
