unit FleetModel;

interface

uses Classes, SysUtils;

type
  EFleetError = class(Exception);

  TFuel = (fuAlcohol, fuGasoline, fuFlex, fuDiesel, fuElectric);
  TSituation = (siActive, siInShop, siSold);
  TServiceKind = (skOil, skTires, skBrakes, skRevision, skRepair);

  { Everything that is kept in the file: the published properties and the number }
  TFleetObject = class(TPersistent)
  private
    FId: Integer;
  public
    constructor Create(AId: Integer); virtual;
    procedure Check; virtual;
    property Id: Integer read FId;
  end;

  TFleetClass = class of TFleetObject;

  TVehicle = class(TFleetObject)
  private
    FPlate: string;
    FModel: string;
    FYear: Integer;
    FFuel: TFuel;
    FOdometer: Integer;
    FBought: TDateTime;
    FPrice: Currency;
    FTank: Double;
    FSituation: TSituation;
    FNotes: string;
  public
    procedure Check; override;
  published
    property Plate: string read FPlate write FPlate;
    property Model: string read FModel write FModel;
    property Year: Integer read FYear write FYear;
    property Fuel: TFuel read FFuel write FFuel;
    property Odometer: Integer read FOdometer write FOdometer;
    property Bought: TDateTime read FBought write FBought;
    property Price: Currency read FPrice write FPrice;
    property Tank: Double read FTank write FTank;
    property Situation: TSituation read FSituation write FSituation;
    property Notes: string read FNotes write FNotes;
  end;

  TService = class(TFleetObject)
  private
    FVehicle: Integer;
    FKind: TServiceKind;
    FDay: TDateTime;
    FOdometer: Integer;
    FShop: string;
    FText: string;
    FLabour: Currency;
    FParts: Currency;
  public
    procedure Check; override;
    function Cost: Currency;
  published
    property Vehicle: Integer read FVehicle write FVehicle;
    property Kind: TServiceKind read FKind write FKind;
    property Day: TDateTime read FDay write FDay;
    property Odometer: Integer read FOdometer write FOdometer;
    property Shop: string read FShop write FShop;
    property Text: string read FText write FText;
    property Labour: Currency read FLabour write FLabour;
    property Parts: Currency read FParts write FParts;
  end;

const
  KindTexts: array[TServiceKind] of string = ('Oil', 'Tires', 'Brakes', 'Revision', 'Repair');

{ ABC1234, or ABC1D23 }
function ValidPlate(const Plate: string): Boolean;
function FleetClassOf(const Name: string): TFleetClass;

implementation

constructor TFleetObject.Create(AId: Integer);
begin
  inherited Create;
  FId := AId;
end;

procedure TFleetObject.Check;
begin
  if FId <= 0 then
    raise EFleetError.Create('Invalid number');
end;

procedure TVehicle.Check;
begin
  inherited Check;
  if not ValidPlate(FPlate) then
    raise EFleetError.CreateFmt('Invalid plate "%s"', [FPlate]);
  if (FYear < 1950) or (FOdometer < 0) or (FPrice < 0) then
    raise EFleetError.CreateFmt('Invalid data of vehicle %s', [FPlate]);
end;

procedure TService.Check;
begin
  inherited Check;
  if (FVehicle <= 0) or (FDay <= 0) or (FOdometer < 0) then
    raise EFleetError.CreateFmt('Invalid service %d', [Id]);
  if (FLabour < 0) or (FParts < 0) then
    raise EFleetError.CreateFmt('Service %d with negative cost', [Id]);
end;

function TService.Cost: Currency;
begin
  Result := FLabour + FParts;
end;

function ValidPlate(const Plate: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(Plate) <> 7 then
    Exit;
  for I := 1 to 7 do
    case I of
      1..3:
        if (Plate[I] < 'A') or (Plate[I] > 'Z') then
          Exit;
      5:
        if not (((Plate[I] >= '0') and (Plate[I] <= '9')) or
          ((Plate[I] >= 'A') and (Plate[I] <= 'J'))) then
          Exit;
    else
      if (Plate[I] < '0') or (Plate[I] > '9') then
        Exit;
    end;
  Result := True;
end;

function FleetClassOf(const Name: string): TFleetClass;
begin
  if SameText(Name, TVehicle.ClassName) then
    Result := TVehicle
  else if SameText(Name, TService.ClassName) then
    Result := TService
  else
    raise EFleetError.CreateFmt('Unknown kind of object: %s', [Name]);
end;

end.
