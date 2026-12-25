program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, FormulaEngine;

procedure Same(const Formula, Expected: string);
begin
  Check(Evaluate(Formula) = Expected, Formula);
end;

function HexOf(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]), 2);
end;

function NameField(const Name: string): string;
begin
  Result := IntToHex(Length(Name), 2) + HexOf(Name);
  Result := Result + StringOfChar('0', 64 - Length(Result));
end;

procedure WriteTables;
var
  F: TextFile;
begin
  AssignFile(F, 'tables.txt');
  Rewrite(F);
  Writeln(F, 'PRICE;1;4.80');
  Writeln(F, 'price;50;3.95');
  Writeln(F, 'PRICE;10;4.25');
  Writeln(F, 'FREIGHT;0;12');
  CloseFile(F);
end;

var
  Money: Currency;
  Big: Int64;
  Part, Label1, Expected: string;
  Failed: Boolean;
begin
  Same('=1+2*3', '7');
  Same('(1+2)*3-10/4', '6.5');
  Same('2^3^2', '512');
  Same('-3+ROUND(2.71828, 2)', '-0.28');
  Same('MAX(3, 9, -4) & "/" & MIN(3, 9, -4)', '9/-4');
  Same('"a ""b""" & LEN("abc")', 'a "b"3');
  Same('LEFT("Formula", 4) & MID("Formula", 6, 2)', 'Formla');
  Same('IF("abc" = "ABC", "same", "other")', 'same');
  Same('IF(3 >= 4, 1, 2) + (5 <> 5)', '2');

  Same('3000000000 + 1', '3000000001');
  Same('DIV(98765432109876, 1000)', '98765432109');
  Same('MOD(98765432109876, 1000)', '876');
  Same('-INT(5000000000.75)', '-5000000000');

  Same('1/0', '#DIV/0!');
  Same('MOD(7, 0)', '#DIV/0!');
  Same('0/0', '#NUM!');
  Same('SQRT(2-3)', '#NUM!');
  Same('"a" * 2', '#VALUE!');
  Same('"12" * 2', '24');
  Same('UNKNOWN + 1', '#NAME?');
  Same('SQRT(144)', '12');

  WriteTables;
  LoadTables('tables.txt');
  SetNumber('Qty', 25);
  Same('LOOKUP("PRICE", QTY) * QTY', '106.25');
  SetNumber('Qty', 0);
  Same('LOOKUP("PRICE", QTY)', '#REF!');
  Same('IF(QTY = 0, "none", 100 / QTY)', 'none');
  Same('100 / QTY', '#DIV/0!');

  Part := 'B' + Txt([$FC]) + 'gel';
  Label1 := 'item';
  Money := 19.99;
  Big := 7000000000;
  Check(EvaluateWith('NAME & ": " & QTY * PRICE', ['name', Part, 'QTY', 3, 'PRICE', 2.5]) =
    Part + ': 7.5', 'arguments');
  Check(EvaluateWith('NAME & MONEY & "x" & BIG & FLAG', [Label1 + '', 1, 'NAME', 'Z', 'Money', Money,
    'BIG', Big, 'FLAG', True]) = 'Z19.99x70000000001', 'arguments of other types');
  Check(Evaluate('ITEM') = '1', 'name of an argument in a variable');
  Failed := False;
  try
    EvaluateWith('1', ['A', 1, 'B']);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'name without value');

  ClearVariables;
  DefineFormula('Net', 'QTY * LOOKUP("PRICE", QTY)');
  DefineFormula('Gross', 'ROUND(NET * 1.19, 2) & " ' + Part + '"');
  DefineFormula('Loop', 'LOOP + 1');
  SetNumber('QTY', 60);
  Check(RunFormula('gross') = '282.03 ' + Part, 'formula that uses another');
  Check(RunFormula('LOOP') = '#REF!', 'circle');
  Check(SyntaxProblem('1 + ') <> '', 'wrong formula');
  Check(SyntaxProblem('SQRT(1, 2)') <> '', 'too many arguments');
  Check(SyntaxProblem('IF(A, B, C)') = '', 'right formula');

  SaveLibrary('new.fxl');
  Expected := HexOf('FXL1') + '03000000' + NameField('NET') + '1A00' +
    HexOf('QTY * LOOKUP("PRICE", QTY)') + NameField('GROSS') + '1F00' +
    HexOf('ROUND(NET * 1.19, 2) & " B' + Char($FC) + 'gel"') + NameField('LOOP') + '0800' +
    HexOf('LOOP + 1');
  Check(ReadHex('new.fxl') = Expected, 'library file');
  WriteHex('old.fxl', HexOf('FXL1') + '02000000' + NameField('GREETING') + '0E00' +
    HexOf('"Gr' + Char($FC) + Char($DF) + 'e " & WHO') + NameField('WHO') + '0600' +
    HexOf('"Lena"'));
  LoadLibrary('old.fxl');
  Check(FormulaCount = 2, 'formulas of the old library');
  Check(RunFormula('GREETING') = 'Gr' + Txt([$FC, $DF]) + 'e Lena', 'old formula');
  Writeln('PASS');
end.
