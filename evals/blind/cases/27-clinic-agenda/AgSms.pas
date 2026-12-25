unit AgSms;

interface

uses AgBook;

{ Commands for the modem that sends the messages: one appointment of the day in each line,
  with the phone, the coding and the text. A text with characters that phones only show in
  UCS2 goes in hexadecimal, four digits for each character. }
function MessagesOfDay(Book: TAppointmentBook; const Model: string; Day: TDateTime): string;

implementation

uses Windows, SysUtils, AgTypes, AgRemind;

const
  PlainLimit = 160;
  WideLimit = 70;

function NeedsWide(const Text: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to Length(Text) do
    if Ord(Text[I]) > 126 then
      Exit;
  Result := False;
end;

function WideHex(const Text: string): string;
var
  Wide: WideString;
  Count, I: Integer;
begin
  Count := MultiByteToWideChar(CP_ACP, 0, PChar(Text), Length(Text), nil, 0);
  SetLength(Wide, Count);
  MultiByteToWideChar(CP_ACP, 0, PChar(Text), Length(Text), PWideChar(Wide), Count);
  Result := '';
  for I := 1 to Count do
    Result := Result + IntToHex(Ord(Wide[I]), 4);
end;

{ Only the digits, with the code of the country }
function PhoneDigits(const Phone: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Phone) do
    if (Phone[I] >= '0') and (Phone[I] <= '9') then
      Result := Result + Phone[I];
  while Copy(Result, 1, 1) = '0' do
    Delete(Result, 1, 1);
  if (Result <> '') and (Copy(Phone, 1, 1) <> '+') then
    Result := '55' + Result;
end;

function MessagesOfDay(Book: TAppointmentBook; const Model: string; Day: TDateTime): string;
var
  I: Integer;
  Text, Phone: string;
begin
  Result := '';
  for I := 0 to Book.Count - 1 do
    if (Trunc(Book[I].Start) = Trunc(Day)) and (Book[I].Status = stBooked) then
    begin
      Phone := PhoneDigits(Book[I].Phone);
      if Length(Phone) < 12 then
        Continue;
      Text := MergeModel(Model, Book[I]);
      if NeedsWide(Text) then
        Result := Result + '+' + Phone + ';UCS2;' + WideHex(Copy(Text, 1, WideLimit)) + #13#10
      else
        Result := Result + '+' + Phone + ';GSM;' + Copy(Text, 1, PlainLimit) + #13#10;
    end;
end;

end.
