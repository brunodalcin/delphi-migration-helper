unit CbShows;

interface

uses Classes, CbTypes, CbHall;

type
  TShow = class
  public
    Id: Integer;
    Title: string;
    Rating: Integer;
    Start: TDateTime;
    Minutes: Integer;
    Price: Currency;
    Hall: THall;
    destructor Destroy; override;
    function Day: Integer;
    function Clock: string;
  end;

  TProgramme = class
  private
    FShows: TList;
    FHalls: TStringList;
    function GetCount: Integer;
    function GetShow(Index: Integer): TShow;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddHall(const Name, PlanFile: string);
    function AddShow(Id: Integer; const Hall, Title: string; Rating: Integer; Start: TDateTime;
      Minutes: Integer; Price: Currency): TShow;
    procedure LoadFromFile(const FileName: string);
    function Get(Id: Integer): TShow;
    property Count: Integer read GetCount;
    property Shows[Index: Integer]: TShow read GetShow; default;
  end;

implementation

uses SysUtils, CbText;

const
  CleaningMinutes = 20;

destructor TShow.Destroy;
begin
  Hall.Free;
  inherited Destroy;
end;

function TShow.Day: Integer;
begin
  Result := Trunc(Start);
end;

function TShow.Clock: string;
var
  H, M, S, T: Word;
begin
  DecodeTime(Start, H, M, S, T);
  Result := Format('%.2d:%.2d', [H, M]);
end;

constructor TProgramme.Create;
begin
  inherited Create;
  FShows := TList.Create;
  FHalls := TStringList.Create;
end;

destructor TProgramme.Destroy;
var
  I: Integer;
begin
  for I := 0 to FShows.Count - 1 do
    Shows[I].Free;
  for I := 0 to FHalls.Count - 1 do
    FHalls.Objects[I].Free;
  FHalls.Free;
  FShows.Free;
  inherited Destroy;
end;

function TProgramme.GetCount: Integer;
begin
  Result := FShows.Count;
end;

function TProgramme.GetShow(Index: Integer): TShow;
begin
  Result := TShow(FShows[Index]);
end;

procedure TProgramme.AddHall(const Name, PlanFile: string);
var
  Hall: THall;
begin
  if FHalls.IndexOf(Name) >= 0 then
    raise ECinemaError.CreateFmt('The room %s is there already', [Name]);
  Hall := THall.Create(Name);
  FHalls.AddObject(Name, Hall);
  Hall.LoadPlan(PlanFile);
end;

{ Two shows in the same room need time for cleaning between them }
function TProgramme.AddShow(Id: Integer; const Hall, Title: string; Rating: Integer;
  Start: TDateTime; Minutes: Integer; Price: Currency): TShow;
var
  Index, I: Integer;
  First, Last, OtherFirst, OtherLast: Int64;
begin
  Index := FHalls.IndexOf(Hall);
  if Index < 0 then
    raise ECinemaError.CreateFmt('There is no room %s', [Hall]);
  First := Round(Start * 1440);
  Last := First + Minutes + CleaningMinutes;
  for I := 0 to Count - 1 do
  begin
    if Shows[I].Id = Id then
      raise ECinemaError.CreateFmt('Show %d is there twice', [Id]);
    OtherFirst := Round(Shows[I].Start * 1440);
    OtherLast := OtherFirst + Shows[I].Minutes + CleaningMinutes;
    if SameText(Shows[I].Hall.Name, Hall) and (First < OtherLast) and (OtherFirst < Last) then
      raise ECinemaError.CreateFmt('Shows %d and %d are at the same time', [Shows[I].Id, Id]);
  end;
  Result := TShow.Create;
  FShows.Add(Result);
  Result.Id := Id;
  Result.Title := Title;
  Result.Rating := Rating;
  Result.Start := Start;
  Result.Minutes := Minutes;
  Result.Price := Price;
  Result.Hall := THall.Create(FHalls[Index]);
  Result.Hall.CopyPlan(THall(FHalls.Objects[Index]));
end;

{ id|room|title|rating|yyyymmdd|hhmm|minutes|price in cents }
procedure TProgramme.LoadFromFile(const FileName: string);
var
  F: TextFile;
  Line, Hall, Title, Day, Clock: string;
  Id, Rating, Minutes: Integer;
  Start: TDateTime;
begin
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if Trim(Line) = '' then
        Continue;
      Id := StrToInt(NextPart(Line, '|'));
      Hall := NextPart(Line, '|');
      Title := NextPart(Line, '|');
      Rating := StrToIntDef(NextPart(Line, '|'), 0);
      Day := NextPart(Line, '|');
      Clock := NextPart(Line, '|');
      Minutes := StrToInt(NextPart(Line, '|'));
      Start := EncodeDate(StrToInt(Copy(Day, 1, 4)), StrToInt(Copy(Day, 5, 2)),
        StrToInt(Copy(Day, 7, 2))) + EncodeTime(StrToInt(Copy(Clock, 1, 2)),
        StrToInt(Copy(Clock, 3, 2)), 0, 0);
      AddShow(Id, Hall, Title, Rating, Start, Minutes, CentsOf(NextPart(Line, '|')));
    end;
  finally
    CloseFile(F);
  end;
end;

function TProgramme.Get(Id: Integer): TShow;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Shows[I].Id = Id then
    begin
      Result := Shows[I];
      Exit;
    end;
  raise ECinemaError.CreateFmt('There is no show %d', [Id]);
end;

end.
