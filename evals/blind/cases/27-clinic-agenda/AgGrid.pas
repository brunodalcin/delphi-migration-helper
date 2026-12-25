unit AgGrid;

interface

uses AgTypes;

type
  { A slot is free, closed or has an appointment }
  TSlot = record
    case Boolean of
      False: (Code: Integer);
      True: (Appointment: TAppointment);
  end;

  { One day of one doctor, in slots of fifteen minutes }
  TDayGrid = class
  private
    FDoctor: string;
    FDay: TDateTime;
    FSlots: array[0..SlotsPerDay - 1] of TSlot;
    function SlotCount(Minutes: Integer): Integer;
  public
    constructor Create(const ADoctor: string; ADay: TDateTime);
    procedure CloseRange(FromSlot, ToSlot: Integer);
    procedure Take(Appointment: TAppointment);
    procedure Release(Appointment: TAppointment);
    function CanTake(Start: TDateTime; Minutes: Integer): Boolean;
    function IsClosed(Slot: Integer): Boolean;
    function AppointmentAt(Slot: Integer): TAppointment;
    function FirstFree(FromSlot, Minutes: Integer): Integer;
    function FreeMinutes: Integer;
    property Doctor: string read FDoctor;
    property Day: TDateTime read FDay;
  end;

implementation

uses AgTime;

const
  SlotFree = 0;
  SlotClosed = -1;

constructor TDayGrid.Create(const ADoctor: string; ADay: TDateTime);
begin
  inherited Create;
  FDoctor := ADoctor;
  FDay := Trunc(ADay);
end;

function TDayGrid.SlotCount(Minutes: Integer): Integer;
begin
  Result := (Minutes + SlotMinutes - 1) div SlotMinutes;
end;

procedure TDayGrid.CloseRange(FromSlot, ToSlot: Integer);
var
  I: Integer;
begin
  for I := FromSlot to ToSlot do
    FSlots[I].Code := SlotClosed;
end;

function TDayGrid.IsClosed(Slot: Integer): Boolean;
begin
  Result := FSlots[Slot].Code = SlotClosed;
end;

function TDayGrid.AppointmentAt(Slot: Integer): TAppointment;
begin
  if IsClosed(Slot) then
    Result := nil
  else
    Result := FSlots[Slot].Appointment;
end;

function TDayGrid.CanTake(Start: TDateTime; Minutes: Integer): Boolean;
var
  I, First: Integer;
begin
  Result := False;
  First := SlotOf(Start);
  if (Minutes <= 0) or (First + SlotCount(Minutes) > SlotsPerDay) then
    Exit;
  for I := First to First + SlotCount(Minutes) - 1 do
    if FSlots[I].Code <> SlotFree then
      Exit;
  Result := True;
end;

procedure TDayGrid.Take(Appointment: TAppointment);
var
  I, First: Integer;
begin
  First := SlotOf(Appointment.Start);
  for I := First to First + SlotCount(Appointment.Minutes) - 1 do
    FSlots[I].Appointment := Appointment;
end;

procedure TDayGrid.Release(Appointment: TAppointment);
var
  I, First: Integer;
begin
  First := SlotOf(Appointment.Start);
  for I := First to First + SlotCount(Appointment.Minutes) - 1 do
    FSlots[I].Code := SlotFree;
end;

function TDayGrid.FirstFree(FromSlot, Minutes: Integer): Integer;
begin
  for Result := FromSlot to SlotsPerDay - SlotCount(Minutes) do
    if CanTake(MomentOf(FDay, Result), Minutes) then
      Exit;
  Result := -1;
end;

function TDayGrid.FreeMinutes: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to SlotsPerDay - 1 do
    if FSlots[I].Code = SlotFree then
      Inc(Result, SlotMinutes);
end;

end.
