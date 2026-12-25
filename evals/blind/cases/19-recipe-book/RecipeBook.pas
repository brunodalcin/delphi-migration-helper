unit RecipeBook;

interface

procedure ClearBook;
procedure AddRecipe(Code: Integer; const Title: string; Portions: Integer);
procedure AddIngredient(Code: Integer; const Name, Measure: string; Thousandths: Int64);
function RecipeCount: Integer;
function RecipeTitle(Code: Integer): string;
function IngredientCount(Code: Integer): Integer;
function ShoppingLine(Code, Index, Portions: Integer): string;
procedure SaveBook(const FileName: string);
procedure LoadBook(const FileName: string);

implementation

uses Classes, MeasureNames, RecipeTypes, RecipeFile;

var
  Recipes: TList;

procedure ClearBook;
var
  I: Integer;
begin
  for I := 0 to Recipes.Count - 1 do
    TRecipe(Recipes[I]).Free;
  Recipes.Clear;
end;

function IndexOf(Code: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Recipes.Count - 1 do
    if TRecipe(Recipes[I]).Code = Code then
      Result := I;
end;

function Find(Code: Integer): TRecipe;
begin
  if IndexOf(Code) < 0 then
    raise ERecipeError.CreateFmt('Recipe %d not found', [Code]);
  Result := TRecipe(Recipes[IndexOf(Code)]);
end;

procedure AddRecipe(Code: Integer; const Title: string; Portions: Integer);
begin
  if IndexOf(Code) >= 0 then
    raise ERecipeError.CreateFmt('Recipe %d already exists', [Code]);
  Recipes.Add(TRecipe.Create(Code, Title, Portions));
end;

procedure AddIngredient(Code: Integer; const Name, Measure: string; Thousandths: Int64);
begin
  Find(Code).Add(TIngredient.Create(Name, MeasureOf(Measure), Thousandths));
end;

function RecipeCount: Integer;
begin
  Result := Recipes.Count;
end;

function RecipeTitle(Code: Integer): string;
begin
  Result := Find(Code).Title;
end;

function IngredientCount(Code: Integer): Integer;
begin
  Result := Find(Code).Ingredients.Count;
end;

function ShoppingLine(Code, Index, Portions: Integer): string;
begin
  Result := Find(Code).Ingredient(Index).AmountText(Portions, Find(Code).Portions);
end;

procedure SaveBook(const FileName: string);
begin
  WriteRecipes(FileName, Recipes);
end;

procedure LoadBook(const FileName: string);
begin
  ClearBook;
  ReadRecipes(FileName, Recipes);
end;

initialization
  Recipes := TList.Create;

finalization
  ClearBook;
  Recipes.Free;

end.
