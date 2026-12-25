program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, RecipeBook;
const
  NewFile = '52454331020000000C0000000950E36F206465206CF3080000000300000007666172696E68610100' +
    '0000FA000000000000000661E7FA63617201000000DC05000000000000046F766F73050000007017' +
    '000000000000280000000C4D6F6C686F209620636166E90400000001000000056C65697465030000' +
    '005802000000000000';
  OldFile = '5245433102000000070000000F4665696AE36F2074726F706569726F0A0000000300000006666569' +
    '6AE36F01000000E803000000000000086C696E677569E76101000000200300000000000004F36C65' +
    '6F04000000F0490200000000000800000004C16775610100000000000000';

procedure CheckLine(Code, Index, Portions: Integer; const Expected: string);
begin
  Check(ShoppingLine(Code, Index, Portions) = Expected, 'line: ' + ShoppingLine(Code, Index, Portions));
end;

var
  Refused: Boolean;
begin
  AddRecipe(12, 'P' + Txt([$E3]) + 'o de l' + Txt([$F3]), 8);
  AddIngredient(12, 'farinha', 'KG', 250);
  AddIngredient(12, 'a' + Txt([$E7, $FA]) + 'car', 'kg', 1500);
  AddIngredient(12, 'ovos', 'un', 6000);
  AddRecipe(40, 'Molho ' + Txt([$2013]) + ' caf' + Txt([$E9]), 4);
  AddIngredient(40, 'leite', 'l', 600);
  CheckLine(12, 0, 8, '250 g farinha');
  CheckLine(12, 0, 32, '1 kg farinha');
  CheckLine(12, 1, 8, '1.500 kg a' + Txt([$E7, $FA]) + 'car');
  CheckLine(12, 1, 3, '563 g a' + Txt([$E7, $FA]) + 'car');
  CheckLine(12, 2, 24, '18 un ovos');
  CheckLine(40, 0, 1, '150 ml leite');
  Refused := False;
  try
    AddIngredient(40, 'sal', 'spoon', 1);
  except
    on Exception do
      Refused := True;
  end;
  Check(Refused, 'unknown measure');
  SaveBook('new.rec');
  Check(ReadHex('new.rec') = NewFile, 'bytes of the recipe file');
  LoadBook('new.rec');
  Check(RecipeCount = 2, 'recipes after loading');
  Check(IngredientCount(12) = 3, 'ingredients after loading');
  CheckLine(12, 2, 8, '6 un ovos');
  WriteHex('old.rec', OldFile);
  LoadBook('old.rec');
  Check(RecipeCount = 2, 'recipes of the old version');
  Check(RecipeTitle(7) = 'Feij' + Txt([$E3]) + 'o tropeiro', 'title of the old version');
  Check(IngredientCount(8) = 0, 'recipe without ingredients');
  CheckLine(7, 1, 10, '800 g lingui' + Txt([$E7]) + 'a');
  CheckLine(7, 2, 10, '150 ml ' + Txt([$F3]) + 'leo');
  SaveBook('old2.rec');
  Check(ReadHex('old2.rec') = OldFile, 'old file written again');
  Writeln('PASS');
end.
