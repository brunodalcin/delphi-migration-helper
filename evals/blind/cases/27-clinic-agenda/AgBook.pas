unit AgBook;

interface

uses Classes, AgTypes, AgGrid, AgRules;

type
  { All appointments and the grids of the days in use }
  TAppointmentBook = class
  private
    FRules: TWorkRules;
    FItems: TList;
    FGrids: TList;
    FLastId: Integer;
    function GetCount: Integer;
    function GetItem(Index: Integer): TAppointment;
    procedure ClearGrids;
  public
    constructor Create(ARules: TWorkRules);
    destructor Destroy; override;
    procedure Clear;
    function Grid(const Doctor: string; Day: TDateTime): TDayGrid;
    function Book(const Doctor, Patient, Phone, Reason: string; Start: TDateTime;
      Minutes: Integer): TAppointment;
    procedure Cancel(Id: Integer);
    procedure MoveTo(Id: Integer; Start: TDateTime);
    function Find(Id: Integer): TAppointment;
    function FindExternal(const ExternalId: string): TAppointment;
    function NextFree(const Doctor: string; From: TDateTime; Minutes: Integer): TDateTime;
    procedure RulesChanged;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TAppointment read GetItem; default;
  end;

implementation

uses SysUtils, AgTime;

const
  SearchDays = 60;

constructor TAppointmentBook.Create(ARules: TWorkRules);
begin
  inherited Create;
  FRules := ARules;
  FItems := TList.Create;
  FGrids := TList.Create;
end;

destructor TAppointmentBook.Destroy;
begin
  Clear;
  FGrids.Free;
  FItems.Free;
  inherited Destroy;
end;

procedure TAppointmentBook.ClearGrids;
var
  I: Integer;
begin
  for I := 0 to FGrids.Count - 1 do
    TDayGrid(FGrids[I]).Free;
  FGrids.Clear;
end;

procedure TAppointmentBook.Clear;
var
  I: Integer;
begin
  ClearGrids;
  for I := 0 to FItems.Count - 1 do
    TAppointment(FItems[I]).Free;
  FItems.Clear;
  FLastId := 0;
end;

function TAppointmentBook.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TAppointmentBook.GetItem(Index: Integer): TAppointment;
begin
  Result := TAppointment(FItems[Index]);
end;

{ The grids are made when they are needed, from the rules and the appointments. }
function TAppointmentBook.Grid(const Doctor: string; Day: TDateTime): TDayGrid;
var
  I: Integer;
begin
  for I := 0 to FGrids.Count - 1 do
  begin
    Result := TDayGrid(FGrids[I]);
    if SameText(Result.Doctor, Doctor) and (Result.Day = Trunc(Day)) then
      Exit;
  end;
  if not FRules.Knows(Doctor) then
    raise EAgendaError.CreateFmt('Doctor %s has no hours', [Doctor]);
  Result := TDayGrid.Create(Doctor, Day);
  FGrids.Add(Result);
  FRules.Apply(Result);
  for I := 0 to Count - 1 do
    if SameText(Items[I].Doctor, Doctor) and (Trunc(Items[I].Start) = Trunc(Day)) then
      Result.Take(Items[I]);
end;

procedure TAppointmentBook.RulesChanged;
begin
  ClearGrids;
end;

function TAppointmentBook.Book(const Doctor, Patient, Phone, Reason: string; Start: TDateTime;
  Minutes: Integer): TAppointment;
begin
  if Trim(Patient) = '' then
    raise EAgendaError.Create('The appointment needs a patient');
  if not Grid(Doctor, Start).CanTake(Start, Minutes) then
    raise EAgendaError.CreateFmt('%s is not free on %s at %s', [Doctor, DayText(Start),
      ClockText(Start)]);
  Result := TAppointment.Create;
  Inc(FLastId);
  Result.Id := FLastId;
  Result.Doctor := Doctor;
  Result.Patient := Trim(Patient);
  Result.Phone := Phone;
  Result.Reason := Reason;
  Result.Start := Start;
  Result.Minutes := Minutes;
  FItems.Add(Result);
  Grid(Doctor, Start).Take(Result);
end;

function TAppointmentBook.Find(Id: Integer): TAppointment;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Id = Id then
      Exit;
  end;
  raise EAgendaError.CreateFmt('Appointment %d not found', [Id]);
end;

function TAppointmentBook.FindExternal(const ExternalId: string): TAppointment;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.ExternalId = ExternalId then
      Exit;
  end;
  Result := nil;
end;

procedure TAppointmentBook.Cancel(Id: Integer);
var
  Appointment: TAppointment;
begin
  Appointment := Find(Id);
  Grid(Appointment.Doctor, Appointment.Start).Release(Appointment);
  FItems.Remove(Appointment);
  Appointment.Free;
end;

procedure TAppointmentBook.MoveTo(Id: Integer; Start: TDateTime);
var
  Appointment: TAppointment;
  Before: TDateTime;
  Possible: Boolean;
begin
  Appointment := Find(Id);
  Before := Appointment.Start;
  Grid(Appointment.Doctor, Before).Release(Appointment);
  Possible := Grid(Appointment.Doctor, Start).CanTake(Start, Appointment.Minutes);
  if Possible then
    Appointment.Start := Start;
  Grid(Appointment.Doctor, Appointment.Start).Take(Appointment);
  if not Possible then
    raise EAgendaError.CreateFmt('%s is not free on %s at %s', [Appointment.Doctor,
      DayText(Start), ClockText(Start)]);
end;

function TAppointmentBook.NextFree(const Doctor: string; From: TDateTime;
  Minutes: Integer): TDateTime;
var
  Day, Slot, First: Integer;
begin
  First := (MinuteOfDay(From) + SlotMinutes - 1) div SlotMinutes;
  for Day := Trunc(From) to Trunc(From) + SearchDays do
  begin
    Slot := Grid(Doctor, Day).FirstFree(First, Minutes);
    if Slot >= 0 then
    begin
      Result := MomentOf(Day, Slot);
      Exit;
    end;
    First := 0;
  end;
  raise EAgendaError.CreateFmt('%s has no free time in %d days', [Doctor, SearchDays]);
end;

end.
