unit IcsImport;

interface

uses Classes, AgBook;

{ Books the events of a calendar made by another program. The location is the doctor and the
  summary is the patient, with the reason after " - ". Events already booked, by their UID,
  only change the time. Messages receives what could not be booked. }
function ImportCalendar(Book: TAppointmentBook; const FileName, DefaultDoctor: string;
  Messages: TStrings): Integer;

implementation

uses SysUtils, AgTypes, AgTime, IcsText;

type
  TEvent = record
    Id: string;
    Summary: string;
    Contact: string;
    Location: string;
    Start: TDateTime;
    Minutes: Integer;
  end;

procedure ClearEvent(var Event: TEvent);
begin
  Event.Id := '';
  Event.Summary := '';
  Event.Contact := '';
  Event.Location := '';
  Event.Start := 0;
  Event.Minutes := 0;
end;

procedure BookEvent(Book: TAppointmentBook; const Event: TEvent; const DefaultDoctor: string);
var
  Appointment: TAppointment;
  Doctor, Patient, Reason: string;
  P: Integer;
begin
  if Event.Id <> '' then
  begin
    Appointment := Book.FindExternal(Event.Id);
    if Appointment <> nil then
    begin
      Book.MoveTo(Appointment.Id, Event.Start);
      Exit;
    end;
  end;
  Doctor := Event.Location;
  if Doctor = '' then
    Doctor := DefaultDoctor;
  Patient := Event.Summary;
  Reason := '';
  P := Pos(' - ', Patient);
  if P > 0 then
  begin
    Reason := Copy(Patient, P + 3, MaxInt);
    SetLength(Patient, P - 1);
  end;
  Appointment := Book.Book(Doctor, Patient, Event.Contact, Reason, Event.Start, Event.Minutes);
  Appointment.ExternalId := Event.Id;
end;

function ImportCalendar(Book: TAppointmentBook; const FileName, DefaultDoctor: string;
  Messages: TStrings): Integer;
var
  Lines: TStringList;
  Event: TEvent;
  Name, Value: string;
  I: Integer;
  Inside: Boolean;
begin
  Result := 0;
  Inside := False;
  ClearEvent(Event);
  Lines := TStringList.Create;
  try
    LoadCalendar(FileName, Lines);
    if (Lines.Count = 0) or (Lines[0] <> 'BEGIN:VCALENDAR') then
      raise EAgendaError.CreateFmt('%s is not a calendar', [FileName]);
    for I := 0 to Lines.Count - 1 do
    begin
      SplitProperty(Lines[I], Name, Value);
      if (Name = 'BEGIN') and (Value = 'VEVENT') then
      begin
        Inside := True;
        ClearEvent(Event);
      end
      else if (Name = 'END') and (Value = 'VEVENT') then
      begin
        Inside := False;
        try
          BookEvent(Book, Event, DefaultDoctor);
          Inc(Result);
        except
          on E: EAgendaError do
            Messages.Add(E.Message);
        end;
      end
      else if not Inside then
        Continue
      else if Name = 'UID' then
        Event.Id := UnescapeText(Value)
      else if Name = 'SUMMARY' then
        Event.Summary := UnescapeText(Value)
      else if Name = 'CONTACT' then
        Event.Contact := UnescapeText(Value)
      else if Name = 'LOCATION' then
        Event.Location := UnescapeText(Value)
      else if Name = 'DTSTART' then
        Event.Start := ParseStamp(Value)
      else if Name = 'DTEND' then
        Event.Minutes := Round((ParseStamp(Value) - Event.Start) * MinsPerDay)
      else if Name = 'DURATION' then
        Event.Minutes := DurationMinutes(Value);
    end;
  finally
    Lines.Free;
  end;
end;

end.
