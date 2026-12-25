unit SmTypes;

interface

uses SysUtils;

type
  ESchoolError = class(Exception);

  TOutcome = (otStudying, otPassed, otRecovery, otFailedMarks, otFailedAbsence);

  TStudent = class
  public
    Number: Integer;
    Name: string;
    Group: string;
    Guardian: string;
    Birth: TDateTime;
  end;

const
  TermCount = 4;
  PassMark = 6.0;
  RecoveryMark = 4.0;
  OutcomeNames: array[TOutcome] of string = ('studying', 'passed', 'recovery exam',
    'failed by marks', 'failed by absences');
  OutcomeLetters: array[TOutcome] of Char = ('S', 'P', 'R', 'M', 'A');

function OutcomeOf(Letter: Char): TOutcome;

implementation

function OutcomeOf(Letter: Char): TOutcome;
var
  O: TOutcome;
begin
  for O := Low(TOutcome) to High(TOutcome) do
    if OutcomeLetters[O] = Letter then
    begin
      Result := O;
      Exit;
    end;
  raise ESchoolError.CreateFmt('Unknown outcome: %s', [Letter]);
end;

end.
