unit ScTypes;

interface

uses SysUtils;

const
  Terms = 3;
  PassMark = 500;        { marks are kept in hundredths: 0 to 1000 }
  TopMark = 1000;
  NoMark = -1;

type
  ESchoolError = class(Exception);

  TMarkKind = (mkTest, mkOral, mkHomework, mkExam);
  TOutcome = (ocPassed, ocCouncil, ocRepeats, ocIncomplete);

const
  KindLetters: array[TMarkKind] of Char = ('T', 'O', 'H', 'E');
  KindWeights: array[TMarkKind] of Integer = (3, 2, 1, 5);
  OutcomeNames: array[TOutcome] of string = ('Passed', 'Council decides', 'Repeats the year',
    'Incomplete');
  OutcomeLetters: array[TOutcome] of Char = ('P', 'C', 'R', 'I');

function KindOf(Letter: Char): TMarkKind;
function MarkText(Mark: Integer): string;
function ParseMark(const Text: string): Integer;

implementation

function KindOf(Letter: Char): TMarkKind;
begin
  for Result := Low(TMarkKind) to High(TMarkKind) do
    if KindLetters[Result] = Letter then
      Exit;
  raise ESchoolError.CreateFmt('Unknown kind of mark: %s', [Letter]);
end;

function MarkText(Mark: Integer): string;
begin
  if Mark = NoMark then
    Result := '--'
  else
    Result := Format('%d.%.2d', [Mark div 100, Mark mod 100]);
end;

{ Accepts 7, 7.5 and 7.25 }
function ParseMark(const Text: string): Integer;
var
  P: Integer;
  Cents: string;
begin
  P := Pos('.', Text);
  if P = 0 then
    Result := StrToInt(Text) * 100
  else
  begin
    Cents := Copy(Copy(Text, P + 1, 2) + '00', 1, 2);
    Result := StrToInt(Copy(Text, 1, P - 1)) * 100 + StrToInt(Cents);
  end;
  if (Result < 0) or (Result > TopMark) then
    raise ESchoolError.CreateFmt('Mark out of range: %s', [Text]);
end;

end.
