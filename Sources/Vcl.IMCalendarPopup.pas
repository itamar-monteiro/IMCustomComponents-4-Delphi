unit Vcl.IMCalendarPopup;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Grids, Vcl.Buttons, Vcl.ExtCtrls,
  Vcl.StdCtrls, System.DateUtils, Winapi.GDIPAPI, Winapi.GDIPOBJ;

type
  TOnSelectDate = procedure(Sender: TObject; ADate: TDateTime) of object;

  TIMCalendarPopup = class(TForm)
  private
    FGrid: TDrawGrid;
    FHeader: TPanel;
    FMonthLabel: TLabel;
    FCurrentDate: TDateTime;
    FSelectedDate: TDateTime;
    FOnSelectDate: TOnSelectDate;
    procedure DrawGridCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure GridClick(Sender: TObject);
    procedure ChangeMonth(Delta: Integer);
    procedure PrevMonthClick(Sender: TObject);
    procedure NextMonthClick(Sender: TObject);
    procedure SetupUI;
    procedure FormDeactivate(Sender: TObject); // Centralizamos a criação visual aqui
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    // Sobrescrevemos o construtor para criar o form SEM recurso DFM
    constructor CreateNew(AOwner: TComponent; Dummy: Integer = 0); override;
    property SelectedDate: TDateTime read FSelectedDate write FSelectedDate;
    property OnSelectDate: TOnSelectDate read FOnSelectDate write FOnSelectDate;
    procedure SetInitialDate(ADate: TDateTime);
  end;

implementation

{ TIMCalendarPopup }

constructor TIMCalendarPopup.CreateNew(AOwner: TComponent; Dummy: Integer);
begin
  inherited CreateNew(AOwner, Dummy);
  SetupUI;
end;

procedure TIMCalendarPopup.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style or WS_POPUP or WS_BORDER;
  Params.ExStyle := Params.ExStyle or WS_EX_TOOLWINDOW; // Evita ícone na barra de tarefas
end;

procedure TIMCalendarPopup.SetupUI;
begin
  Caption := 'Calendar';
  Color := clWhite;
  Width := 280;
  Height := 280;

  // Header Verde
  FHeader := TPanel.Create(Self);
  FHeader.Parent := Self;
  FHeader.Align := alTop;
  FHeader.Height := 40;
  FHeader.BevelOuter := bvNone;
  FHeader.Color := $63BB5D;
  FHeader.ParentBackground := False;

  FMonthLabel := TLabel.Create(Self);
  FMonthLabel.Parent := FHeader;
  FMonthLabel.Align := alClient;
  FMonthLabel.Alignment := taCenter;
  FMonthLabel.Layout := tlCenter;
  FMonthLabel.Font.Color := clWhite;
  FMonthLabel.Font.Style := [fsBold];
  FMonthLabel.Font.Name := 'Segoe UI';

  with TSpeedButton.Create(Self) do begin
    Parent := FHeader; Align := alLeft; Width := 40; Flat := True;
    Caption := '<'; Font.Color := clWhite; OnClick := PrevMonthClick;
  end;

  with TSpeedButton.Create(Self) do begin
    Parent := FHeader; Align := alRight; Width := 40; Flat := True;
    Caption := '>'; Font.Color := clWhite; OnClick := NextMonthClick;
  end;

  FGrid := TDrawGrid.Create(Self);
  FGrid.Parent := Self;
  FGrid.Align := alClient;
  FGrid.BorderStyle := bsNone;
  FGrid.ColCount := 7;
  FGrid.RowCount := 6;
  FGrid.DefaultColWidth := 38;
  FGrid.DefaultRowHeight := 34;
  FGrid.FixedCols := 0;
  FGrid.FixedRows := 0;
  FGrid.GridLineWidth := 0;
  FGrid.ScrollBars := ssNone;
  FGrid.OnDrawCell := DrawGridCell;
  FGrid.OnClick := GridClick;
end;

// ... (Mantenha o restante das procedures DrawGridCell, GridClick, etc., como estavam)

procedure TIMCalendarPopup.SetInitialDate(ADate: TDateTime);
begin
  if ADate = 0 then ADate := Date;
  FSelectedDate := ADate;
  FCurrentDate := StartOfAMonth(YearOf(ADate), MonthOf(ADate));
  FMonthLabel.Caption := FormatDateTime('MMMM YYYY', FCurrentDate);
end;

procedure TIMCalendarPopup.DrawGridCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
var
  FirstDayOfMonth, DayNum: Integer;
  G: TGPGraphics;
  B: TGPSolidBrush;
  S: string;
begin
  FirstDayOfMonth := DayOfWeek(FCurrentDate) - 1;
  DayNum := (ARow * 7 + ACol) - FirstDayOfMonth + 1;

  if (DayNum > 0) and (DayNum <= DaysInMonth(FCurrentDate)) then
  begin
    S := IntToStr(DayNum);
    if (YearOf(FSelectedDate) = YearOf(FCurrentDate)) and
       (MonthOf(FSelectedDate) = MonthOf(FCurrentDate)) and
       (DayOf(FSelectedDate) = DayNum) then
    begin
       G := TGPGraphics.Create(FGrid.Canvas.Handle);
       G.SetSmoothingMode(SmoothingModeAntiAlias);
       B := TGPSolidBrush.Create(MakeColor(255, 93, 187, 99));
       G.FillEllipse(B, Rect.Left + 4, Rect.Top + 4, Rect.Width - 8, Rect.Height - 8);
       B.Free; G.Free;
       FGrid.Canvas.Font.Color := clWhite;
    end else
       FGrid.Canvas.Font.Color := $00444444;

    DrawText(FGrid.Canvas.Handle, PChar(S), -1, Rect, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

procedure TIMCalendarPopup.GridClick(Sender: TObject);
var
  FirstDayOfMonth, DayNum: Integer;
begin
  FirstDayOfMonth := DayOfWeek(FCurrentDate) - 1;
  DayNum := (FGrid.Row * 7 + FGrid.Col) - FirstDayOfMonth + 1;
  if (DayNum > 0) and (DayNum <= DaysInMonth(FCurrentDate)) then
  begin
    FSelectedDate := EncodeDate(YearOf(FCurrentDate), MonthOf(FCurrentDate), DayNum);
    if Assigned(FOnSelectDate) then FOnSelectDate(Self, FSelectedDate);
    Close;
  end;
end;

procedure TIMCalendarPopup.ChangeMonth(Delta: Integer);
begin
  FCurrentDate := IncMonth(FCurrentDate, Delta);
  FMonthLabel.Caption := FormatDateTime('MMMM YYYY', FCurrentDate);
  FGrid.Invalidate;
end;

procedure TIMCalendarPopup.PrevMonthClick(Sender: TObject); begin ChangeMonth(-1); end;
procedure TIMCalendarPopup.NextMonthClick(Sender: TObject); begin ChangeMonth(1); end;
procedure TIMCalendarPopup.FormDeactivate(Sender: TObject); begin Close; end;

end.
