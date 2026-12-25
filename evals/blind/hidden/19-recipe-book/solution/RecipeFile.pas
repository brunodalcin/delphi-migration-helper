unit RecipeFile;

interface

uses Classes;

procedure WriteRecipes(const FileName: string; Recipes: TList);
procedure ReadRecipes(const FileName: string; Recipes: TList);

implementation

uses SysUtils, RecipeTypes, BinStore;

const
  FileSign = $31434552;

procedure PutRecipe(Stream: TStream; Recipe: TRecipe);
var
  I: Integer;
begin
  PutValue(Stream, Recipe.Code);
  PutValue(Stream, Recipe.Title);
  PutValue(Stream, Recipe.Portions);
  PutValue(Stream, Integer(Recipe.Ingredients.Count));
  for I := 0 to Recipe.Ingredients.Count - 1 do
    with Recipe.Ingredient(I) do
    begin
      PutValue(Stream, Name);
      PutValue(Stream, Measure);
      PutValue(Stream, Thousandths);
    end;
end;

function GetRecipe(Stream: TStream): TRecipe;
var
  Code, Portions, Count, Measure, I: Integer;
  Thousandths: Int64;
  Title, Name: string;
begin
  GetValue(Stream, Code);
  GetValue(Stream, Title);
  GetValue(Stream, Portions);
  GetValue(Stream, Count);
  Result := TRecipe.Create(Code, Title, Portions);
  for I := 1 to Count do
  begin
    GetValue(Stream, Name);
    GetValue(Stream, Measure);
    GetValue(Stream, Thousandths);
    Result.Add(TIngredient.Create(Name, Measure, Thousandths));
  end;
end;

procedure WriteRecipes(const FileName: string; Recipes: TList);
var
  Stream: TFileStream;
  I: Integer;
begin
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    PutValue(Stream, FileSign);
    PutValue(Stream, Integer(Recipes.Count));
    for I := 0 to Recipes.Count - 1 do
      PutRecipe(Stream, TRecipe(Recipes[I]));
  finally
    Stream.Free;
  end;
end;

procedure ReadRecipes(const FileName: string; Recipes: TList);
var
  Stream: TFileStream;
  Sign, Count, I: Integer;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    GetValue(Stream, Sign);
    if Sign <> FileSign then
      raise ERecipeError.Create('Not a recipe file');
    GetValue(Stream, Count);
    for I := 1 to Count do
      Recipes.Add(GetRecipe(Stream));
  finally
    Stream.Free;
  end;
end;

end.
