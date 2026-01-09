unit Vcl.IMDatePicker;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.Graphics,
  Winapi.Messages,
  Winapi.Windows,
  Vcl.Forms,
  Vcl.Buttons,
  Vcl.ComCtrls,
  Winapi.CommCtrl,
  Vcl.Mask,
  Vcl.ExtCtrls,
  Vcl.Imaging.pngimage,
  Png2Array,
  Vcl.Dialogs;

type
  TIMDatePicker = class(TCustomControl)
  private
    FEdit: TMaskEdit;
    FImage: TImage;
    FBorderColor: TColor;
    FBorderRadius: Integer;
    FHeaderColor: TColor;
    FPopupForm: TForm;
    procedure SetBorderColor(const Value: TColor);
    procedure SetBorderRadius(const Value: Integer);
    procedure UpdateControlLayout;
    procedure OpenCalendarClick(Sender: TObject);
    procedure CalendarClick(Sender: TObject);
    function GetText: string;
    procedure SetText(const Value: string);
    procedure EditOnExit(Sender: TObject);
    procedure OnPopupDeactivate(Sender: TObject);
    procedure OnPopupClose(Sender: TObject; var Action: TCloseAction);
    procedure CalendarClickInternal(Sender: TObject);
    procedure LoadIconFromEmbeddedPng;
    function LoadIconFromResource: Boolean;
    procedure LoadIcon;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property BorderColor: TColor read FBorderColor write SetBorderColor default clGray;
    property BorderRadius: Integer read FBorderRadius write SetBorderRadius default 6;
    property HeaderColor: TColor read FHeaderColor write FHeaderColor default clHighlight;
    property Color;
    property Font;
    property Enabled;
    property Visible;
    property Text: string read GetText write SetText;
  end;

implementation

{ TIMDatePicker }

constructor TIMDatePicker.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width        := 150;
  Height       := 28;
  FBorderColor := clGray;
  FBorderRadius:= 6;
  FHeaderColor := $00FF8000;
  Color        := clWindow;

  FEdit            := TMaskEdit.Create(Self);
  FEdit.Parent     := Self;
  FEdit.BorderStyle:= bsNone;
  FEdit.EditMask   := '!99/99/9999;1; ';
  FEdit.Text       := DateToStr(Now);
  FEdit.OnExit     := EditOnExit;

  // 2. Configurando a Imagem (Ícone)
  FImage        := TImage.Create(Self);
  FImage.Parent := Self;
  FImage.Center := True;
  FImage.Proportional:= True;
  FImage.Cursor := crHandPoint;
  FImage.OnClick:= OpenCalendarClick;

  //LoadIconFromResource;
  LoadIcon;

  UpdateControlLayout;
end;

procedure TIMDatePicker.EditOnExit(Sender: TObject);
begin
  try
    if Trim(StringReplace(FEdit.Text, '/', '', [rfReplaceAll])) <> '' then
       StrToDate(FEdit.Text);
  except
    MessageDlg('Data inválida!', mtError, [mbOK], 0);
    FEdit.SetFocus;
  end;
end;

function TIMDatePicker.GetText: string;
begin
  Result:= FEdit.Text;
end;

procedure TIMDatePicker.LoadIcon;
begin
  // 1) DESIGN-TIME → tenta resource
  if csDesigning in ComponentState then
  begin
    if LoadIconFromResource then
      Exit;
  end;

  // 2) RUNTIME → usa PNG embutido
  LoadIconFromEmbeddedPng;
end;

procedure TIMDatePicker.LoadIconFromEmbeddedPng;
var
  MS: TMemoryStream;
  PNG: TPngImage;
begin
  MS:= TMemoryStream.Create;
  try
    MS.WriteBuffer(CALENDAR_PNG, SizeOf(CALENDAR_PNG));
    MS.Position := 0;

    PNG := TPngImage.Create;
    try
      PNG.LoadFromStream(MS);
      FImage.Picture.Assign(PNG);
    finally
      PNG.Free;
    end;
  finally
    MS.Free;
  end;
end;

function TIMDatePicker.LoadIconFromResource: Boolean;
var
  PNG: TPngImage; // Requer Vcl.Imaging.pngimage na seção uses
  ResInstance: HINST;
begin
  Result:= False;
  ResInstance:= FindResourceHInstance(HInstance);

  PNG:= TPngImage.Create;
  try
    PNG.LoadFromResourceName(ResInstance, 'CALENDAR_ICON');
    FImage.Picture.Assign(PNG);
    Result:= True;
  except
    Result:= False;
  end;
  PNG.Free;
end;

procedure TIMDatePicker.OnPopupClose(Sender: TObject; var Action: TCloseAction);
begin
  Action    := caFree;
  FPopupForm:= nil;
end;

procedure TIMDatePicker.OnPopupDeactivate(Sender: TObject);
begin
  TForm(Sender).Close;
end;

procedure TIMDatePicker.OpenCalendarClick(Sender: TObject);
var
  Calendar: TMonthCalendar;
  P: TPoint;
begin
  if not Enabled then Exit;

  if Assigned(FPopupForm) then
  begin
    FPopupForm.SetFocus;
    Exit;
  end;

  FPopupForm:= TForm.Create(nil);
  FPopupForm.BorderStyle:= bsNone;
  FPopupForm.KeyPreview := True;
  FPopupForm.FormStyle  := fsStayOnTop;
  // Faz o form fechar ao perder o foco (clicar fora)
  FPopupForm.OnDeactivate:= OnPopupDeactivate;
  FPopupForm.OnClose     := OnPopupClose;

  Calendar       := TMonthCalendar.Create(FPopupForm);
  Calendar.Parent:= FPopupForm;
  Calendar.Align := alClient;
  Calendar.Date  := StrToDateDef(FEdit.Text, Date);

  // Configuração de cores
  // força criação do handle
  Calendar.HandleNeeded;

  // agora funciona
  MonthCal_SetColor(Calendar.Handle, MCSC_TITLEBK, FHeaderColor);
  MonthCal_SetColor(Calendar.Handle, MCSC_TITLETEXT, clWhite);

  // Lógica para simular o TDateTimePicker:
  // Só fecha se o usuário clicar em um dia. Se clicar nas setas, o form continua ativo.
  Calendar.OnClick:= CalendarClickInternal;

  FPopupForm.Width := 225;
  FPopupForm.Height:= 160;

  P:= Self.ClientToScreen(Point(0, Self.Height));
  FPopupForm.Left:= P.X;
  FPopupForm.Top := P.Y;

  FPopupForm.Show;
end;

procedure TIMDatePicker.CalendarClick(Sender: TObject);
begin
  if Sender is TMonthCalendar then
  begin
    FEdit.Text:= DateToStr(TMonthCalendar(Sender).Date);

    if TMonthCalendar(Sender).Owner is TForm then
      TForm(TMonthCalendar(Sender).Owner).ModalResult := mrOk;
  end;
end;

procedure TIMDatePicker.UpdateControlLayout;
begin
  if Assigned(FEdit) then
  begin
    FEdit.Left := (FBorderRadius div 2) + 4;
    FEdit.Width:= Width - 35;
    FEdit.Top  := (Height - FEdit.Height) div 2;
  end;

  if Assigned(FImage) then
  begin
    FImage.Left  := Width - 26;
    FImage.Top   := 4;
    FImage.Width := 20;
    FImage.Height:= Height - 8;
  end;
end;

procedure TIMDatePicker.Paint;
var
  R: TRect;
begin
  inherited;
  R := ClientRect;
  Canvas.Brush.Color:= Color;
  Canvas.Brush.Style:= bsSolid;
  Canvas.FillRect(R);

  Canvas.Pen.Color:= FBorderColor;

  if not Enabled then
    Canvas.Pen.Color:= clLtGray;

  Canvas.Pen.Width:= 1;
  Canvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, FBorderRadius, FBorderRadius);
end;

procedure TIMDatePicker.SetBorderColor(const Value: TColor);
begin
  FBorderColor:= Value;
  Invalidate;
end;

procedure TIMDatePicker.SetBorderRadius(const Value: Integer);
begin
  FBorderRadius:= Value;
  UpdateControlLayout;
  Invalidate;
end;

procedure TIMDatePicker.SetText(const Value: string);
begin
  FEdit.Text:= Value;
end;

procedure TIMDatePicker.Resize;
begin
  inherited;
  UpdateControlLayout;
end;

procedure TIMDatePicker.CalendarClickInternal(Sender: TObject);
var
  HitInfo: TMCHitTestInfo;
  Pt: TPoint;
  Calendar: TMonthCalendar;
begin
  Calendar:= TMonthCalendar(Sender);
  FillChar(HitInfo, SizeOf(HitInfo), 0);
  HitInfo.cbSize:= SizeOf(HitInfo);

  GetCursorPos(Pt);
  Pt:= Calendar.ScreenToClient(Pt);
  HitInfo.pt:= Pt;

  SendMessage(Calendar.Handle, MCM_HITTEST, 0, LPARAM(@HitInfo));

  if (HitInfo.uHit = MCHT_CALENDARDATE) then
  begin
    FEdit.Text := DateToStr(Calendar.Date);
    FPopupForm.Close;
  end;
end;

procedure TIMDatePicker.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  FEdit.Enabled := Enabled;
  FImage.Enabled:= Enabled;
  Invalidate;
end;

end.
