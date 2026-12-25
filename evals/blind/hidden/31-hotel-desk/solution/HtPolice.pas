unit HtPolice;

interface

uses HtStays;

{ The daily list of foreign guests. The layout is in docs/registration-file.md }
procedure WriteRegistration(const FileName, HotelCode: string; Day: TDateTime; Stays: TStayBook);

implementation

uses SysUtils, Classes, HtTypes, HtText;

const
  LineSize = 96;
  HomeCountry = 'DEU';

type
  TRegistration = class
  private
    FStream: TStream;
    FCount: Integer;
    procedure WriteLine(const Text: string);
  public
    constructor Create(Stream: TStream);
    procedure Header(const HotelCode: string; Day: TDateTime);
    procedure Guest(Stay: TStay);
    procedure Trailer;
  end;

function DateField(Day: TDateTime): string;
begin
  Result := FormatDateTime('yyyymmdd', Day);
end;

constructor TRegistration.Create(Stream: TStream);
begin
  inherited Create;
  FStream := Stream;
end;

procedure TRegistration.WriteLine(const Text: string);
var
  Line: AnsiString;
begin
  Line := AnsiString(PadRight(Text, LineSize) + #13#10);
  FStream.WriteBuffer(PAnsiChar(Line)^, Length(Line));
end;

procedure TRegistration.Header(const HotelCode: string; Day: TDateTime);
begin
  WriteLine('H' + PadRight(HotelCode, 10) + DateField(Day));
end;

procedure TRegistration.Guest(Stay: TStay);
begin
  Inc(FCount);
  WriteLine('G' + PadZero(FCount, 5) + PadRight(Stay.Guest.Name, 40) + Stay.Guest.Country +
    PadRight(Stay.Guest.Passport, 15) + DateField(Stay.Guest.Birth) + DateField(Stay.Arrival) +
    DateField(Stay.Departure) + PadZero(Stay.Room.Number, 4) + PadZero(Stay.Adults, 2));
end;

procedure TRegistration.Trailer;
begin
  WriteLine('T' + PadZero(FCount, 5));
end;

procedure WriteRegistration(const FileName, HotelCode: string; Day: TDateTime; Stays: TStayBook);
var
  F: TFileStream;
  List: TRegistration;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    List := TRegistration.Create(F);
    try
      List.Header(HotelCode, Day);
      for I := 0 to Stays.Count - 1 do
        if (Stays[I].State = ssInHouse) and (Stays[I].Arrival = Trunc(Day)) and
          (Stays[I].Guest.Country <> HomeCountry) then
          List.Guest(Stays[I]);
      List.Trailer;
    finally
      List.Free;
    end;
  finally
    F.Free;
  end;
end;

end.
