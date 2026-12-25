unit AgTypes;

interface

uses SysUtils;

type
  EAgendaError = class(Exception);

  TStatus = (stBooked, stConfirmed, stSeen, stMissed);

  TAppointment = class
  public
    Id: Integer;
    Doctor: string;
    Patient: string;
    Phone: string;
    Reason: string;
    Start: TDateTime;
    Minutes: Integer;
    Status: TStatus;
    ExternalId: string;      { UID of the calendar it came from }
    function Finish: TDateTime;
    function Overlaps(AStart: TDateTime; AMinutes: Integer): Boolean;
  end;

const
  StatusNames: array[TStatus] of string = ('booked', 'confirmed', 'seen', 'missed');
  SlotMinutes = 15;
  SlotsPerDay = 24 * 60 div SlotMinutes;

implementation

function TAppointment.Finish: TDateTime;
begin
  Result := Start + Minutes / MinsPerDay;
end;

function TAppointment.Overlaps(AStart: TDateTime; AMinutes: Integer): Boolean;
const
  HalfMinute = 0.5 / MinsPerDay;
begin
  Result := (AStart + AMinutes / MinsPerDay > Start + HalfMinute) and
    (Finish > AStart + HalfMinute);
end;

end.
