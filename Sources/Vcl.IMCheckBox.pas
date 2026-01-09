unit Vcl.IMCheckBox;

interface

uses
  System.Classes,
  System.SysUtils,
  System.Math,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TIMCheckBox = class(TCustomControl)
  private
    FChecked: Boolean;
    FColorChecked: TColor;
    FColorUnchecked: TColor;
    FColorBorder: TColor;
    FColorTick: TColor;
    FAnimTimer: TTimer;
    FTransitionPos: Double;
    FAnimationSpeed: Double;
    FBorderRadius: Single;
    //FOnChange: TNotifyEvent;
    procedure SetChecked(const Value: Boolean);
    procedure OnAnimationTimer(Sender: TObject);
    function InterpolateColor(StartColor, EndColor: TColor; Fraction: Double): ARGB;
    function GetRoundedPath(Rect: TGPRectF; Radius: Single): TGPGraphicsPath;
    // Handlers para Foco
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure WMKeyDown(var Message: TWMKeyDown); message WM_KEYDOWN;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    procedure Paint; override;
    procedure Click; override;
    //procedure DoChange; virtual; // Método para disparar o evento
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Checked: Boolean read FChecked write SetChecked default False;
    property ColorChecked: TColor read FColorChecked write FColorChecked default $00F55F49;
    property ColorUnchecked: TColor read FColorUnchecked write FColorUnchecked default clWhite;
    property ColorBorder: TColor read FColorBorder write FColorBorder default $00D1D5DB;
    property ColorTick: TColor read FColorTick write FColorTick default clWhite;
    property AnimationSpeed: Double read FAnimationSpeed write FAnimationSpeed; // Recomendado: 0.1 a 0.2
    property BorderRadius: Single read FBorderRadius write FBorderRadius;
    property Width default 22;
    property Height default 22;
    property TabStop default True;
    property TabOrder;
    property OnClick;
    //property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

{ TIMCustomCheckBox }

constructor TIMCheckBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width         := 22;
  Height        := 22;
  DoubleBuffered:= True;
  TabStop       := True;

  FChecked       := False;
  FTransitionPos := 0.0;
  FAnimationSpeed:= 0.12; // Ajustado para suavizar o pulso
  FBorderRadius  := 4.0;  // Valor para o arredondamento Tailwind-like

  FColorChecked  := $00F55F49; //$00FF7A00;
  FColorUnchecked:= clWhite;
  FColorBorder   := $00D1D5DB;
  FColorTick     := clWhite;

  FAnimTimer:= TTimer.Create(Self);
  FAnimTimer.Enabled := False;
  FAnimTimer.Interval:= 25;
  FAnimTimer.OnTimer := OnAnimationTimer;
end;

destructor TIMCheckBox.Destroy;
begin
  FAnimTimer.Free;
  inherited;
end;

//procedure TIMCustomCheckBox.DoChange;
//begin
//  if Assigned(FOnChange) then
//    FOnChange(Self);
//end;

function TIMCheckBox.GetRoundedPath(Rect: TGPRectF; Radius: Single): TGPGraphicsPath;
begin
  Result:= TGPGraphicsPath.Create;

  if Radius <= 0 then
  begin
    Result.AddRectangle(Rect);
    Exit;
  end;

  Result.AddArc(Rect.X, Rect.Y, Radius * 2, Radius * 2, 180, 90);
  Result.AddArc(Rect.X + Rect.Width - (Radius * 2), Rect.Y, Radius * 2, Radius * 2, 270, 90);
  Result.AddArc(Rect.X + Rect.Width - (Radius * 2), Rect.Y + Rect.Height - (Radius * 2), Radius * 2, Radius * 2, 0, 90);
  Result.AddArc(Rect.X, Rect.Y + Rect.Height - (Radius * 2), Radius * 2, Radius * 2, 90, 90);
  Result.CloseFigure;
end;

function TIMCheckBox.InterpolateColor(StartColor, EndColor: TColor; Fraction: Double): ARGB;
var
  S, E: Cardinal;
  R, G, B: Byte;
  Clamped: Double;
begin
  Clamped:= Max(0, Min(1, Fraction));

  S:= ColorToRGB(StartColor);
  E:= ColorToRGB(EndColor);

  R:= Round(GetRValue(S) + (GetRValue(E) - GetRValue(S)) * Clamped);
  G:= Round(GetGValue(S) + (GetGValue(E) - GetGValue(S)) * Clamped);
  B:= Round(GetBValue(S) + (GetBValue(E) - GetBValue(S)) * Clamped);

  Result:= MakeColor(255, R, G, B);
end;

procedure TIMCheckBox.OnAnimationTimer(Sender: TObject);
begin
  if FChecked then
    begin
      FTransitionPos:= FTransitionPos + FAnimationSpeed;
      if FTransitionPos >= 1.0 then
      begin
        FTransitionPos:= 1.0;
        FAnimTimer.Enabled:= False;
      end;
    end
  else
    begin
      FTransitionPos:= FTransitionPos - FAnimationSpeed;
      if FTransitionPos <= 0.0 then
      begin
        FTransitionPos:= 0.0;
        FAnimTimer.Enabled:= False;
      end;
    end;
  Invalidate;
end;

procedure TIMCheckBox.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked:= Value;
    FAnimTimer.Enabled:= True; // Inicia a animação
    //DoChange; // Dispara o evento OnChange
  end;
end;

procedure TIMCheckBox.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  // Informa ao Windows que este controle quer processar teclas (como a Barra de Espaço)
  Message.Result:= DLGC_WANTCHARS or DLGC_WANTARROWS;
end;

procedure TIMCheckBox.WMKeyDown(var Message: TWMKeyDown);
begin
  if Message.CharCode = VK_SPACE then
    begin
      Click;
      Message.Result:= 0;
    end
  else
    inherited;
end;

procedure TIMCheckBox.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  Invalidate; // Redesenha para remover o anel de foco
end;

procedure TIMCheckBox.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  Invalidate; // Redesenha para mostrar o anel de foco
end;

procedure TIMCheckBox.Click;
begin
  if CanFocus then
    SetFocus;

  Checked:= not Checked;
  inherited Click;
end;

procedure TIMCheckBox.Paint;
var
  graphics: TGPGraphics;
  pen: TGPPen;
  brush: TGPSolidBrush;
  Rect: TGPRectF;
  Points: array[0..2] of TGPPointF;
  CurrentBG: ARGB;
  TickAlpha: Byte;
  Path: TGPGraphicsPath;
  PulseScale: Double;
begin
  pen     := nil;
  brush   := nil;
  graphics:= TGPGraphics.Create(Canvas.Handle);

  try
    graphics.SetSmoothingMode(SmoothingModeAntiAlias);

    // Efeito de Pulso (Bounce): O checkbox cresce levemente entre 0.8 e 1.0 da animação
    PulseScale:= 0;
    if (FTransitionPos > 0.7) then
      PulseScale:= Sin((FTransitionPos - 0.7) * (1/0.3) * Pi) * 1.5;

    Rect:= MakeRect(1.5 - PulseScale, 1.5 - PulseScale, (Width - 3.0) + (PulseScale * 2), (Height - 3.0) + (PulseScale * 2));

    // Desenho do Anel de Foco (Estilo Tailwind Ring)
    if Focused then
    begin
      Path:= GetRoundedPath(MakeRect(0.5, 0.5, Width - 1.0, Height - 1.0), FBorderRadius + 1);
      pen := TGPPen.Create(MakeColor(100, 59, 130, 246), 2); // Azul translúcido
      graphics.DrawPath(pen, Path);
      pen.Free;
      Path.Free;
    end;

    Path:= GetRoundedPath(Rect, FBorderRadius);
    try
      // 1. Interpolação da Cor de Fundo
      CurrentBG:= InterpolateColor(FColorUnchecked, FColorChecked, FTransitionPos);
      brush    := TGPSolidBrush.Create(CurrentBG);
      graphics.FillPath(brush, Path);

      // 2. Desenha a Borda
      pen:= TGPPen.Create(InterpolateColor(FColorBorder, FColorChecked, FTransitionPos), 1.2);
      graphics.DrawPath(pen, Path);
    finally
      Path.Free;
    end;

    // 3. Desenha o "Checkmark"
    if FTransitionPos > 0.1 then
    begin
      TickAlpha:= Round(Min(255, Max(0, 255 * FTransitionPos)));
      pen.SetColor(MakeColor(TickAlpha, GetRValue(FColorTick), GetGValue(FColorTick), GetBValue(FColorTick)));
      pen.SetWidth(2);

      Points[0]:= MakePoint(Rect.X + Rect.Width * 0.25, Rect.Y + Rect.Height * 0.5);
      Points[1]:= MakePoint(Rect.X + Rect.Width * 0.45, Rect.Y + Rect.Height * 0.7);
      Points[2]:= MakePoint(Rect.X + Rect.Width * 0.75, Rect.Y + Rect.Height * 0.3);

      graphics.DrawLines(pen, PGPPointF(@Points), 3);
    end;

  finally
    brush.Free;
    pen.Free;
    graphics.Free;
  end;
end;

end.
