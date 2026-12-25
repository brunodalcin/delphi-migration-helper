unit IcsExport;

interface

uses AgBook;

{ The appointments of a doctor, or of everybody when Doctor is empty }
function ExportCalendar(Book: TAppointmentBook; const FileName, Doctor: string;
  Stamp: TDateTime): Integer;

implementation

uses SysUtils, Classes, AgTypes, AgTime, IcsText;

const
  ProductId = '-//Clinic Agenda//EN';
  IcsStatus: array[TStatus] of string = ('TENTATIVE', 'CONFIRMED', 'CONFIRMED', 'CANCELLED');

procedure AddEvent(Lines: TStrings; Appointment: TAppointment; Stamp: TDateTime);
var
  Id: string;
begin
  Id := Appointment.ExternalId;
  if Id = '' then
    Id := Format('%.6d@clinic.agenda', [Appointment.Id]);
  AddProperty(Lines, 'BEGIN', 'VEVENT');
  AddProperty(Lines, 'UID', EscapeText(Id));
  AddProperty(Lines, 'DTSTAMP', CompactStamp(Stamp));
  AddProperty(Lines, 'DTSTART', CompactStamp(Appointment.Start));
  AddProperty(Lines, 'DTEND', CompactStamp(Appointment.Finish));
  AddProperty(Lines, 'SUMMARY', EscapeText(Appointment.Patient + ' - ' + Appointment.Reason));
  AddProperty(Lines, 'CONTACT', EscapeText(Appointment.Phone));
  AddProperty(Lines, 'LOCATION', EscapeText(Appointment.Doctor));
  AddProperty(Lines, 'STATUS', IcsStatus[Appointment.Status]);
  AddProperty(Lines, 'END', 'VEVENT');
end;

function ExportCalendar(Book: TAppointmentBook; const FileName, Doctor: string;
  Stamp: TDateTime): Integer;
var
  Lines: TStringList;
  I: Integer;
begin
  Result := 0;
  Lines := TStringList.Create;
  try
    AddProperty(Lines, 'BEGIN', 'VCALENDAR');
    AddProperty(Lines, 'VERSION', '2.0');
    AddProperty(Lines, 'PRODID', ProductId);
    for I := 0 to Book.Count - 1 do
      if (Doctor = '') or SameText(Book[I].Doctor, Doctor) then
      begin
        AddEvent(Lines, Book[I], Stamp);
        Inc(Result);
      end;
    AddProperty(Lines, 'END', 'VCALENDAR');
    SaveCalendar(FileName, Lines);
  finally
    Lines.Free;
  end;
end;

end.
