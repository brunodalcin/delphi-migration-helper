unit PkPermits;

interface

uses Classes;

type
  TPermit = class
  private
    FPlate: string;
    FHolder: string;
    FFirstMonth: Integer;
    FLastMonth: Integer;
  public
    function ValidOn(const Stamp: string): Boolean;
    property Plate: string read FPlate;
    property Holder: string read FHolder;
  end;

  TPermitList = class
  private
    FPermits: TStringList;
    function GetCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Plate: string): TPermit;
    property Count: Integer read GetCount;
  end;

implementation

uses SysUtils, PkTypes;

{ Months are kept as year * 100 + month. }
function TPermit.ValidOn(const Stamp: string): Boolean;
var
  Month: Integer;
begin
  Month := StrToInt(Copy(Stamp, 1, 6));
  Result := (Month >= FFirstMonth) and (Month <= FLastMonth);
end;

constructor TPermitList.Create;
begin
  inherited Create;
  FPermits := TStringList.Create;
  FPermits.Sorted := True;
  FPermits.Duplicates := dupError;
end;

destructor TPermitList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FPermits.Count - 1 do
    FPermits.Objects[I].Free;
  FPermits.Free;
  inherited Destroy;
end;

function TPermitList.GetCount: Integer;
begin
  Result := FPermits.Count;
end;

{ plate;holder;first month;last month }
procedure TPermitList.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Permit: TPermit;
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
      Permit := TPermit.Create;
      Permit.FPlate := CleanPlate(CutField(Line));
      Permit.FHolder := CutField(Line);
      Permit.FFirstMonth := StrToInt(CutField(Line));
      Permit.FLastMonth := StrToIntDef(CutField(Line), 999912);
      FPermits.AddObject(Permit.FPlate, Permit);
    end;
  finally
    Lines.Free;
  end;
end;

function TPermitList.Find(const Plate: string): TPermit;
var
  Index: Integer;
begin
  Result := nil;
  if FPermits.Find(CleanPlate(Plate), Index) then
    Result := TPermit(FPermits.Objects[Index]);
end;

end.
