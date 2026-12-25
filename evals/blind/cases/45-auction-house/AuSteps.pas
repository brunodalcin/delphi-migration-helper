unit AuSteps;

interface

{ The next amount that the auctioneer asks for }
function NextBid(Amount: Integer): Integer;
function StepAt(Amount: Integer): Integer;
{ The highest amount of the ladder that is not above Amount }
function OnLadder(Amount: Integer): Integer;
function FirstBid(Estimate, Reserve: Integer): Integer;

implementation

type
  TStep = record
    From: Integer;
    Step: Integer;
  end;

const
  Steps: array[0..6] of TStep = (
    (From: 0; Step: 5),
    (From: 100; Step: 10),
    (From: 500; Step: 25),
    (From: 1000; Step: 100),
    (From: 5000; Step: 250),
    (From: 10000; Step: 1000),
    (From: 100000; Step: 5000));

function StepAt(Amount: Integer): Integer;
var
  I: Integer;
begin
  Result := Steps[0].Step;
  for I := 0 to High(Steps) do
    if Amount >= Steps[I].From then
      Result := Steps[I].Step;
end;

function OnLadder(Amount: Integer): Integer;
begin
  Result := Amount - Amount mod StepAt(Amount);
end;

function NextBid(Amount: Integer): Integer;
begin
  Result := OnLadder(Amount) + StepAt(Amount);
end;

{ Starts at half of the estimate, and never above the reserve }
function FirstBid(Estimate, Reserve: Integer): Integer;
begin
  Result := Estimate div 2;
  if (Reserve > 0) and (Result > Reserve) then
    Result := Reserve;
  Result := OnLadder(Result);
  if Result = 0 then
    Result := StepAt(0);
end;

end.
