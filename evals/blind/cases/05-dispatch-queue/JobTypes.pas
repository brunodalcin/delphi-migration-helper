unit JobTypes;

interface

uses SysUtils;

type
  EQueueError = class(Exception);

  TJob = class
  private
    FId: Integer;
    FPriority: Integer;
    FTitle: string;
    FOrder: Integer;
  public
    constructor Create(AId, APriority: Integer; const ATitle: string; AOrder: Integer);
    function Before(Other: TJob): Boolean;
    property Id: Integer read FId;
    property Priority: Integer read FPriority;
    property Title: string read FTitle;
    property Order: Integer read FOrder;
  end;

implementation

constructor TJob.Create(AId, APriority: Integer; const ATitle: string; AOrder: Integer);
begin
  inherited Create;
  if (APriority < 0) or (APriority > 9) then
    raise EQueueError.CreateFmt('Priority %d is not from 0 to 9', [APriority]);
  FId := AId;
  FPriority := APriority;
  FTitle := ATitle;
  FOrder := AOrder;
end;

function TJob.Before(Other: TJob): Boolean;
begin
  if FPriority <> Other.FPriority then
    Result := FPriority > Other.FPriority
  else
    Result := FOrder < Other.FOrder;
end;

end.
