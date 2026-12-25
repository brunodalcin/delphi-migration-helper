unit AgendaDesk;

interface

procedure OpenAgenda;
procedure CloseAgenda;
procedure AddWorkHours(const Doctor: string; WeekDay: Integer; const Start, Finish: string);
procedure AddHoliday(Day: TDateTime);
function BookPatient(const Doctor, Patient, Phone, Reason: string; Start: TDateTime;
  Minutes: Integer): Integer;
procedure CancelBooking(Id: Integer);
procedure MoveBooking(Id: Integer; Start: TDateTime);
procedure ConfirmBooking(Id: Integer);
function BookingCount: Integer;
function BookingText(Id: Integer): string;
function NextFreeTime(const Doctor: string; From: TDateTime; Minutes: Integer): TDateTime;
function DayPage(const Doctor: string; Day: TDateTime): string;
function Letters(const Model: string; Day: TDateTime): string;
function PhoneMessages(const Model: string; Day: TDateTime): string;
function SaveCalendarFile(const FileName, Doctor: string; Stamp: TDateTime): Integer;

{ Returns the messages about events that could not be booked }
function LoadCalendarFile(const FileName, DefaultDoctor: string): string;

implementation

uses SysUtils, Classes, AgTypes, AgTime, AgRules, AgBook, AgPage, AgRemind, AgSms,
  IcsExport, IcsImport;

var
  Rules: TWorkRules;
  Book: TAppointmentBook;

procedure OpenAgenda;
begin
  Book.Clear;
  Rules.Clear;
end;

procedure CloseAgenda;
begin
  OpenAgenda;
end;

procedure AddWorkHours(const Doctor: string; WeekDay: Integer; const Start, Finish: string);
begin
  Rules.AddHours(Doctor, WeekDay, Start, Finish);
  Book.RulesChanged;
end;

procedure AddHoliday(Day: TDateTime);
begin
  Rules.AddHoliday(Day);
  Book.RulesChanged;
end;

function BookPatient(const Doctor, Patient, Phone, Reason: string; Start: TDateTime;
  Minutes: Integer): Integer;
begin
  Result := Book.Book(Doctor, Patient, Phone, Reason, Start, Minutes).Id;
end;

procedure CancelBooking(Id: Integer);
begin
  Book.Cancel(Id);
end;

procedure MoveBooking(Id: Integer; Start: TDateTime);
begin
  Book.MoveTo(Id, Start);
end;

procedure ConfirmBooking(Id: Integer);
begin
  Book.Find(Id).Status := stConfirmed;
end;

function BookingCount: Integer;
begin
  Result := Book.Count;
end;

function BookingText(Id: Integer): string;
var
  Appointment: TAppointment;
begin
  Appointment := Book.Find(Id);
  Result := Format('%s|%s|%s|%s|%s %s|%d|%s', [Appointment.Doctor, Appointment.Patient,
    Appointment.Phone, Appointment.Reason, DayText(Appointment.Start),
    ClockText(Appointment.Start), Appointment.Minutes, StatusNames[Appointment.Status]]);
end;

function NextFreeTime(const Doctor: string; From: TDateTime; Minutes: Integer): TDateTime;
begin
  Result := Book.NextFree(Doctor, From, Minutes);
end;

function DayPage(const Doctor: string; Day: TDateTime): string;
var
  Page: TDayPage;
begin
  Page := TDayPage.Create(Book.Grid(Doctor, Day));
  try
    Result := Page.Text;
  finally
    Page.Free;
  end;
end;

function Letters(const Model: string; Day: TDateTime): string;
begin
  Result := LettersOfDay(Book, Model, Day);
end;

function PhoneMessages(const Model: string; Day: TDateTime): string;
begin
  Result := MessagesOfDay(Book, Model, Day);
end;

function SaveCalendarFile(const FileName, Doctor: string; Stamp: TDateTime): Integer;
begin
  Result := ExportCalendar(Book, FileName, Doctor, Stamp);
end;

function LoadCalendarFile(const FileName, DefaultDoctor: string): string;
var
  Messages: TStringList;
begin
  Messages := TStringList.Create;
  try
    ImportCalendar(Book, FileName, DefaultDoctor, Messages);
    Result := Messages.Text;
  finally
    Messages.Free;
  end;
end;

initialization
  Rules := TWorkRules.Create;
  Book := TAppointmentBook.Create(Rules);

finalization
  Book.Free;
  Rules.Free;

end.
