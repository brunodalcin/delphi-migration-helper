unit RecipeTypes;

interface

uses SysUtils, Classes;

type
  ERecipeError = class(Exception);

  TIngredient = class
  private
    FName: string;
    FMeasure: Integer;
    FThousandths: Int64;
  public
    constructor Create(const AName: string; AMeasure: Integer; AThousandths: Int64);
    function AmountText(Portions, YieldPortions: Integer): string;
    property Name: string read FName;
    property Measure: Integer read FMeasure;
    property Thousandths: Int64 read FThousandths;
  end;

  TRecipe = class
  private
    FCode: Integer;
    FTitle: string;
    FPortions: Integer;
    FIngredients: TList;
  public
    constructor Create(ACode: Integer; const ATitle: string; APortions: Integer);
    destructor Destroy; override;
    procedure Add(Ingredient: TIngredient);
    function Ingredient(Index: Integer): TIngredient;
    property Code: Integer read FCode;
    property Title: string read FTitle;
    property Portions: Integer read FPortions;
    property Ingredients: TList read FIngredients;
  end;

implementation

uses MeasureNames;

constructor TIngredient.Create(const AName: string; AMeasure: Integer; AThousandths: Int64);
begin
  inherited Create;
  if AThousandths <= 0 then
    raise ERecipeError.CreateFmt('Invalid amount of %s', [AName]);
  FName := AName;
  FMeasure := AMeasure;
  FThousandths := AThousandths;
end;

function TIngredient.AmountText(Portions, YieldPortions: Integer): string;
var
  Amount: Int64;
begin
  Amount := (FThousandths * Portions + YieldPortions div 2) div YieldPortions;
  if (Amount < 1000) and (SmallMeasure(FMeasure) <> FMeasure) then
    Result := Format('%d %s %s', [Amount, MeasureNames.UnitName(SmallMeasure(FMeasure)), FName])
  else if Amount mod 1000 = 0 then
    Result := Format('%d %s %s', [Amount div 1000, MeasureNames.UnitName(FMeasure), FName])
  else
    Result := Format('%d.%.3d %s %s', [Amount div 1000, Amount mod 1000, MeasureNames.UnitName(FMeasure), FName]);
end;

constructor TRecipe.Create(ACode: Integer; const ATitle: string; APortions: Integer);
begin
  inherited Create;
  if APortions <= 0 then
    raise ERecipeError.CreateFmt('Recipe %d has no portions', [ACode]);
  FCode := ACode;
  FTitle := ATitle;
  FPortions := APortions;
  FIngredients := TList.Create;
end;

destructor TRecipe.Destroy;
var
  I: Integer;
begin
  for I := 0 to FIngredients.Count - 1 do
    Ingredient(I).Free;
  FIngredients.Free;
  inherited Destroy;
end;

procedure TRecipe.Add(Ingredient: TIngredient);
begin
  FIngredients.Add(Ingredient);
end;

function TRecipe.Ingredient(Index: Integer): TIngredient;
begin
  Result := TIngredient(FIngredients[Index]);
end;

end.
