unit QuickRpt;

{ Stand-in, so that the program builds without QuickReport, which is not free. The report is not tested. }

interface

uses
  Classes, Controls, DB;

type
  TQuickRep = class(TCustomControl)
  private
    FDataSet: TDataSet;
  public
    procedure Preview;
    property DataSet: TDataSet read FDataSet write FDataSet;
  end;

  TQRBand = class(TCustomControl);

implementation

procedure TQuickRep.Preview;
begin
end;

end.
