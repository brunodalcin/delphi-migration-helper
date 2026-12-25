unit AgRemind;

interface

uses AgTypes, AgBook;

{ In a model, %PATIENT%, %DOCTOR%, %DAY%, %HOUR% and %REASON% give the values of the
  appointment. }
function MergeModel(const Model: string; Appointment: TAppointment): string;

{ Letters for the patients of a day, in the order of the hours, a page for each one }
function LettersOfDay(Book: TAppointmentBook; const Model: string; Day: TDateTime): string;

implementation

uses SysUtils, Classes, AgTime;

function CompareStarts(Item1, Item2: Pointer): Integer;
var
  Difference: Double;
begin
  Difference := TAppointment(Item1).Start - TAppointment(Item2).Start;
  if Difference < 0 then
    Result := -1
  else if Difference > 0 then
    Result := 1
  else
    Result := TAppointment(Item1).Id - TAppointment(Item2).Id;
end;

function MergeModel(const Model: string; Appointment: TAppointment): string;
begin
  Result := StringReplace(Model, '%PATIENT%', Appointment.Patient, [rfReplaceAll]);
  Result := StringReplace(Result, '%DOCTOR%', Appointment.Doctor, [rfReplaceAll]);
  Result := StringReplace(Result, '%DAY%', DayName(Appointment.Start) + ' ' +
    DayText(Appointment.Start), [rfReplaceAll]);
  Result := StringReplace(Result, '%HOUR%', ClockText(Appointment.Start), [rfReplaceAll]);
  Result := StringReplace(Result, '%REASON%', Appointment.Reason, [rfReplaceAll]);
end;

function LettersOfDay(Book: TAppointmentBook; const Model: string; Day: TDateTime): string;
var
  Chosen: TList;
  I: Integer;
begin
  Result := '';
  Chosen := TList.Create;
  try
    for I := 0 to Book.Count - 1 do
      if (Trunc(Book[I].Start) = Trunc(Day)) and (Book[I].Status in [stBooked, stConfirmed]) then
        Chosen.Add(Book[I]);
    Chosen.Sort(CompareStarts);
    for I := 0 to Chosen.Count - 1 do
      Result := Result + MergeModel(Model, TAppointment(Chosen[I])) + #12;
  finally
    Chosen.Free;
  end;
end;

end.
