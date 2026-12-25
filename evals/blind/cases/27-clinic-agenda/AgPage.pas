unit AgPage;

interface

uses Classes, AgTypes, AgGrid;

type
  { The page of a day for the reception desk }
  TDayPage = class
  private
    FGrid: TDayGrid;
    FLines: TStringList;
    procedure AddSlots;
    function SlotLine(Slot: Integer): string;
  public
    constructor Create(AGrid: TDayGrid);
    destructor Destroy; override;
    function IsClosed: Boolean;
    function IsEmpty: Boolean;
    function Text: string;
  end;

implementation

uses SysUtils, AgTime;

constructor TDayPage.Create(AGrid: TDayGrid);
begin
  inherited Create;
  FGrid := AGrid;
  FLines := TStringList.Create;
end;

destructor TDayPage.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

{ Nobody works on this day }
function TDayPage.IsClosed: Boolean;
var
  Slot: Integer;
begin
  Result := False;
  for Slot := 0 to SlotsPerDay - 1 do
    if not FGrid.IsClosed(Slot) then
      Exit;
  Result := True;
end;

{ There is no appointment on this day }
function TDayPage.IsEmpty: Boolean;
var
  Slot: Integer;
begin
  Result := False;
  for Slot := 0 to SlotsPerDay - 1 do
    if FGrid.AppointmentAt(Slot) <> nil then
      Exit;
  Result := True;
end;

function TDayPage.SlotLine(Slot: Integer): string;
var
  Appointment: TAppointment;
begin
  Result := ClockText(MomentOf(FGrid.Day, Slot)) + ' ';
  Appointment := FGrid.AppointmentAt(Slot);
  if Appointment = nil then
    Result := Result + '-'
  else if (Slot > 0) and (FGrid.AppointmentAt(Slot - 1) = Appointment) then
    Result := Result + '"'
  else
    Result := Result + Format('%s, %s (%s)', [Appointment.Patient, Appointment.Phone,
      StatusNames[Appointment.Status]]);
end;

procedure TDayPage.AddSlots;
var
  Slot: Integer;
begin
  for Slot := 0 to SlotsPerDay - 1 do
    if not FGrid.IsClosed(Slot) then
      FLines.Add(SlotLine(Slot));
end;

function TDayPage.Text: string;
begin
  FLines.Clear;
  FLines.Add(FGrid.Doctor + ', ' + DayName(FGrid.Day) + ' ' + DayText(FGrid.Day));
  with FLines do
  begin
    if IsClosed then
      Add('Closed')
    else if IsEmpty then
      Add('No appointments')
    else
    begin
      AddSlots;
      Add(Format('%d minutes free', [FGrid.FreeMinutes]));
    end;
  end;
  Result := FLines.Text;
end;

end.
