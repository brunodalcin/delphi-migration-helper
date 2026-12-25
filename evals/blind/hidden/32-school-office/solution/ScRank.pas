unit ScRank;

interface

uses ScPupils, ScSubjects, ScMarks;

type
  TRankEntry = record
    Pupil: TPupil;
    Average: Integer;
    Place: Integer;
  end;

  TRanking = array of TRankEntry;

{ Pupils of one class, or of the whole school when Klass is empty. The best comes first;
  pupils with the same average share the place. }
function BuildRanking(const Klass: string; Pupils: TPupilList; Subjects: TSubjectList;
  Marks: TMarkBook): TRanking;
function PlaceOf(const Ranking: TRanking; Pupil: TPupil): Integer;
function MeanOf(const Ranking: TRanking): Integer;

implementation

uses ScTypes, ScAverages, ScSort;

function BuildRanking(const Klass: string; Pupils: TPupilList; Subjects: TSubjectList;
  Marks: TMarkBook): TRanking;
var
  I, Count, Average, KeyOffset: Integer;
begin
  SetLength(Result, Pupils.Count);
  Count := 0;
  for I := 0 to Pupils.Count - 1 do
  begin
    if (Klass <> '') and (Pupils[I].Klass <> Klass) then
      Continue;
    Average := YearAverage(Marks, Pupils[I], Subjects);
    if Average = NoMark then
      Continue;
    Result[Count].Pupil := Pupils[I];
    Result[Count].Average := Average;
    Inc(Count);
  end;
  SetLength(Result, Count);
  if Count = 0 then
    Exit;
  KeyOffset := PAnsiChar(@Result[0].Average) - PAnsiChar(@Result[0]);
  SortRecords(@Result[0], Count, SizeOf(TRankEntry), KeyOffset);
  for I := 0 to Count - 1 do
    if (I > 0) and (Result[I].Average = Result[I - 1].Average) then
      Result[I].Place := Result[I - 1].Place
    else
      Result[I].Place := I + 1;
end;

function PlaceOf(const Ranking: TRanking; Pupil: TPupil): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Ranking) do
    if Ranking[I].Pupil = Pupil then
      Result := Ranking[I].Place;
end;

function MeanOf(const Ranking: TRanking): Integer;
var
  I, Sum: Integer;
begin
  Result := NoMark;
  if Length(Ranking) = 0 then
    Exit;
  Sum := 0;
  for I := 0 to High(Ranking) do
    Inc(Sum, Ranking[I].Average);
  Result := Sum div Length(Ranking);
end;

end.
