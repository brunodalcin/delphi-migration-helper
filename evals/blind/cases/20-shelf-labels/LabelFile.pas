unit LabelFile;

interface

uses SysUtils, Classes, LabelTypes;

type
  TLabelFile = class
  private
    FStream: TFileStream;
    FCheck: Word;
    FTexts: Integer;
    procedure WriteData(Data: Pointer; Size: Integer);
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;
    procedure StartLabel(Copies: Integer);
    procedure AddText(const Item: TPlacedText);
    procedure Finish;
  end;

implementation

const
  LabelMark = $4C;
  TextMark = $54;
  EndMark = $45;

constructor TLabelFile.Create(const FileName: string);
begin
  inherited Create;
  FStream := TFileStream.Create(FileName, fmCreate);
end;

destructor TLabelFile.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

procedure TLabelFile.WriteData(Data: Pointer; Size: Integer);
var
  P: PByteArray;
  I: Integer;
begin
  P := Data;
  for I := 0 to Size - 1 do
    FCheck := (FCheck * 3 + P^[I]) and $FFFF;
  FStream.WriteBuffer(Data^, Size);
end;

procedure TLabelFile.StartLabel(Copies: Integer);
var
  Mark, Count: Byte;
begin
  if (Copies < 1) or (Copies > 255) then
    raise ELabelError.CreateFmt('Invalid number of copies: %d', [Copies]);
  Mark := LabelMark;
  Count := Copies;
  WriteData(@Mark, 1);
  WriteData(@Count, 1);
end;

procedure TLabelFile.AddText(const Item: TPlacedText);
var
  Mark: Byte;
begin
  Mark := TextMark;
  with FStream do
  begin
    WriteBuffer(Mark, 1);
    WriteData(@Item, SizeOf(Item) - SizeOf(Item.Text));
    WriteData(@Item.Text, Length(Item.Text) + 1);
  end;
  Inc(FTexts);
end;

procedure TLabelFile.Finish;
var
  Mark: Byte;
begin
  Mark := EndMark;
  with FStream do
  begin
    WriteBuffer(Mark, 1);
    WriteBuffer(FTexts, SizeOf(FTexts));
    WriteBuffer(FCheck, SizeOf(FCheck));
  end;
end;

end.
