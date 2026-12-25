unit BvRules;

interface

uses Classes, BvCatalog;

type
  { What to keep: rules of the kind  mask=days  in a text file, the first that fits counts }
  TRules = class
  private
    FMasks: TStringList;
    FDays: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function DaysFor(const Path: string): Integer;
    { Marks what is too old; returns how many }
    function Apply(Catalog: TCatalog; Today: Integer): Integer;
  end;

implementation

uses SysUtils, BvTypes, BvMask;

const
  Forever = -1;

constructor TRules.Create;
begin
  inherited Create;
  FMasks := TStringList.Create;
  FDays := TStringList.Create;
end;

destructor TRules.Destroy;
begin
  FDays.Free;
  FMasks.Free;
  inherited Destroy;
end;

procedure TRules.LoadFromFile(const FileName: string);
var
  F: TextFile;
  Line: string;
  P: Integer;
begin
  FMasks.Clear;
  FDays.Clear;
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      Line := Trim(Line);
      if (Line = '') or (Line[1] = '#') then
        Continue;
      P := Pos('=', Line);
      if P = 0 then
        raise EVaultError.CreateFmt('Wrong rule: %s', [Line]);
      FMasks.Add(Copy(Line, 1, P - 1));
      FDays.Add(Trim(Copy(Line, P + 1, MaxInt)));
    end;
  finally
    CloseFile(F);
  end;
end;

function TRules.DaysFor(const Path: string): Integer;
var
  I: Integer;
begin
  Result := Forever;
  for I := 0 to FMasks.Count - 1 do
    if FitsOne(Path, FMasks[I]) then
    begin
      Result := StrToIntDef(FDays[I], Forever);
      Exit;
    end;
end;

function RealDay(Day: Integer): TDateTime;
begin
  Result := EncodeDate(Day div 10000, Day div 100 mod 100, Day mod 100);
end;

function TRules.Apply(Catalog: TCatalog; Today: Integer): Integer;
var
  I, Days: Integer;
begin
  Result := 0;
  for I := 0 to Catalog.Count - 1 do
  begin
    if Catalog[I].Deleted then
      Continue;
    Days := DaysFor(Catalog[I].Path);
    if (Days <> Forever) and (RealDay(Catalog[I].Day) + Days < RealDay(Today)) then
    begin
      Catalog[I].Deleted := True;
      Inc(Result);
    end;
  end;
end;

end.
