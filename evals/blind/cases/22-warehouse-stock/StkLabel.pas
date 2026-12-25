unit StkLabel;

interface

uses Classes, StkTypes;

type
  { Commands for the label printer: 40 mm by 25 mm, two labels side by side }
  TLabelJob = class
  private
    FLines: TStringList;
    procedure Text(X, Y, Font: Integer; const Value: string);
    procedure Bars(X, Y: Integer; const Code: string);
    procedure OneLabel(X: Integer; Item: TStockItem);
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddItem(Item: TStockItem; Copies: Integer);
    procedure SaveToFile(const FileName: string);
    property Lines: TStringList read FLines;
  end;

implementation

uses SysUtils, Barcode, Measures;

const
  SecondLabel = 336;
  TitleSize = 20;

constructor TLabelJob.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TLabelJob.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TLabelJob.Text(X, Y, Font: Integer; const Value: string);
begin
  FLines.Add(Format('A%d,%d,0,%d,1,1,N,"%s"',
    [X, Y, Font, StringReplace(Value, '"', '\"', [rfReplaceAll])]));
end;

procedure TLabelJob.Bars(X, Y: Integer; const Code: string);
var
  Modules: string;
  I, Start: Integer;
begin
  if IsEan13(Code) then
  begin
    { The printer has no EAN of its own: one line for each group of black modules. }
    Modules := Ean13Modules(Code) + '0';
    Start := 0;
    for I := 1 to Length(Modules) do
      if Modules[I] = '1' then
      begin
        if Start = 0 then
          Start := I;
      end
      else if Start > 0 then
      begin
        FLines.Add(Format('LO%d,%d,%d,60', [X + (Start - 1) * 2, Y, (I - Start) * 2]));
        Start := 0;
      end;
  end
  else
    FLines.Add(Format('X%d,%d,"%s"', [X, Y, Code128Widths(Code)]));
end;

{ The first line of the label holds TitleSize characters. The rest goes to the second. }
procedure TLabelJob.OneLabel(X: Integer; Item: TStockItem);
var
  Title: array[0..TitleSize] of Char;
  Rest: string;
begin
  StrLCopy(Title, PChar(Item.Description), SizeOf(Title) - 1);
  Rest := Copy(Item.Description, TitleSize + 1, TitleSize);
  Text(X, 10, 3, Title);
  if Rest <> '' then
    Text(X, 34, 2, Rest);
  Text(X, 58, 1, 'UNIT ' + UnitName(Item.Measure));
  Bars(X, 74, Item.Code);
  Text(X, 140, 2, Item.Code);
end;

procedure TLabelJob.AddItem(Item: TStockItem; Copies: Integer);
begin
  while Copies > 0 do
  begin
    FLines.Add('N');
    OneLabel(16, Item);
    if Copies > 1 then
      OneLabel(16 + SecondLabel, Item);
    FLines.Add('P1');
    Dec(Copies, 2);
  end;
end;

procedure TLabelJob.SaveToFile(const FileName: string);
begin
  FLines.SaveToFile(FileName);
end;

end.
