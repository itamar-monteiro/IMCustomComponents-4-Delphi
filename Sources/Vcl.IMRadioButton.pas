unit Vcl.IMRadioButton;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Graphics,
  Winapi.Messages,
  Winapi.Windows,
  Vcl.ExtCtrls,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TIMRadioButton = class(TCustomControl)
  private
    FChecked: Boolean;
    FAccentColor: TColor;
    FRingColor: TColor;
    FIsHovered: Boolean;
    FAnimationTimer: TTimer;
    FInnerCircleScale: Double;
    FAlphaVal: Integer;
    FIsFocused: Boolean;
    FAutoSize: Boolean;
    procedure SetChecked(const Value: Boolean);
    procedure SetAccentColor(const Value: TColor);
    procedure SetRingColor(const Value: TColor);
    procedure OnTimerTick(Sender: TObject);
    procedure SetAutoSize(const Value: Boolean); reintroduce;
    function GetGDIPlusStyle(AStyle: TFontStyles): Integer;
    // MENSAGENS DE MOUSE, ALTERAÇÃO DE CAPTION, ETC...
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMLButtonDown(var Message: TWMLButtonDown); message WM_LBUTTONDOWN;
    procedure WMKeyDown(var Message: TWMKeyDown); message WM_KEYDOWN;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    procedure CMFontChanged(var Message: TMessage); message CM_FONTCHANGED;
  protected
    procedure Paint; override;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure DoEnter; override;
    procedure DoExit; override;
    function CanAutoSize(var NewWidth, NewHeight: Integer): Boolean; override;
    procedure ConstrainedResize(var MinWidth, MinHeight, MaxWidth, MaxHeight: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    property Checked: Boolean read FChecked write SetChecked default False;
    property AccentColor: TColor read FAccentColor write SetAccentColor default $D87E00;
    property RingColor: TColor read FRingColor write SetRingColor default $FBDBBC;
    property Caption;
    property Font;
    property Enabled;
    property Visible;
    property TabStop default True;
    property TabOrder;
    property OnClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
  end;

implementation

{ TIMRadioButton }

constructor TIMRadioButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered   := True;
  Width            := 150;
  Height           := 30;
  FChecked         := False;
  FAccentColor     := $D87E00;
  FRingColor       := $FBDBBC;
  FInnerCircleScale:= 0.0;
  FAlphaVal        := 0;
  TabStop          := True;
  FIsFocused       := False;
  FAutoSize        := True;

  FAnimationTimer := TTimer.Create(nil);
  FAnimationTimer.Interval:= 15; // ~60 FPS
  FAnimationTimer.Enabled := False;
  FAnimationTimer.OnTimer := OnTimerTick;
end;

destructor TIMRadioButton.Destroy;
begin
  FAnimationTimer.Enabled:= False;
  FAnimationTimer.OnTimer:= nil;
  FAnimationTimer.Free;
  inherited;
end;

procedure TIMRadioButton.DoEnter;
begin
  inherited;
  FIsFocused:= True;
  FAnimationTimer.Enabled:= True; // Dispara animação do Ring ao entrar com Tab
end;

procedure TIMRadioButton.DoExit;
begin
  inherited;
  FIsFocused:= False;
  FAnimationTimer.Enabled:= True; // Remove o Ring ao sair
end;

function TIMRadioButton.GetGDIPlusStyle(AStyle: TFontStyles): Integer;
begin
  Result:= FontStyleRegular;

  if fsBold in AStyle      then Result:= Result or FontStyleBold;
  if fsItalic in AStyle    then Result:= Result or FontStyleItalic;
  if fsUnderline in AStyle then Result:= Result or FontStyleUnderline;
  if fsStrikeOut in AStyle then Result:= Result or FontStyleStrikeout;
end;

procedure TIMRadioButton.OnTimerTick(Sender: TObject);
const
  StepScale = 0.15;
  StepAlpha = 30;
var
  NeedsMoreAnim: Boolean;
begin
  NeedsMoreAnim:= False;

  // Alpha do Ring
  if FIsHovered or FIsFocused then
    begin
      if FAlphaVal < 255 then
      begin
        Inc(FAlphaVal, StepAlpha);
        if FAlphaVal > 255 then
          FAlphaVal:= 255;
        NeedsMoreAnim:= True;
      end;
    end
  else
    begin
      if FAlphaVal > 0 then
      begin
        Dec(FAlphaVal, StepAlpha);
        if FAlphaVal < 0 then
          FAlphaVal:= 0;
        NeedsMoreAnim:= True;
      end;
    end;

  // Escala do Check
  if FChecked then
    begin
      if FInnerCircleScale < 1.0 then
      begin
        FInnerCircleScale:= FInnerCircleScale + StepScale;

        if FInnerCircleScale > 1.0 then
          FInnerCircleScale:= 1.0;

        NeedsMoreAnim:= True;
      end;
    end
  else
    begin
      if FInnerCircleScale > 0 then
      begin
        FInnerCircleScale:= FInnerCircleScale - StepScale;

        if FInnerCircleScale < 0 then
          FInnerCircleScale:= 0;

        NeedsMoreAnim:= True;
      end;
    end;

  Invalidate;

  if not NeedsMoreAnim then
    FAnimationTimer.Enabled:= False;
end;

procedure TIMRadioButton.Paint;
var
  Graphics: TGPGraphics;
  Pen: TGPPen;
  Brush: TGPSolidBrush;
  FFamily: TGPFontFamily;
  GPFont: TGPFont;
  TextBrush: TGPSolidBrush;
  RSize: Single;
  CenterX, CenterY: Single;
  C_Accent, C_Ring, C_Font: Longint;
begin
  Graphics:= TGPGraphics.Create(Canvas.Handle);
  Graphics.SetSmoothingMode(SmoothingModeAntiAlias);

  RSize  := 16;
  CenterX:= 4 + (RSize / 2);
  CenterY:= (Height / 2);

  C_Accent:= ColorToRGB(FAccentColor);
  C_Ring  := ColorToRGB(FRingColor);
  C_Font  := ColorToRGB(Font.Color);

  // Desativa Range Check apenas para este bloco de desenho GDI+
  {$R-}

  // 1. Desenho do RING
  if FAlphaVal > 0 then
  begin
    Pen:= TGPPen.Create(MakeColor(Byte(FAlphaVal), GetRValue(C_Ring), GetGValue(C_Ring), GetBValue(C_Ring)), 2.0);
    Graphics.DrawEllipse(Pen, CenterX - (RSize/2 + 3.5), CenterY - (RSize/2 + 3.5), RSize + 7, RSize + 7);
    Pen.Free;
  end;

  // 2. Círculo Base
  if FChecked then
    Pen:= TGPPen.Create(MakeColor(255, GetRValue(C_Accent), GetGValue(C_Accent), GetBValue(C_Accent)), 1.5)
  else
    Pen:= TGPPen.Create(MakeColor(255, 180, 180, 180), 1.5);

  Graphics.DrawEllipse(Pen, CenterX - (RSize/2), CenterY - (RSize/2), RSize, RSize);
  Pen.Free;

  // 3. Marcador Interno (Bounce)
  if FInnerCircleScale > 0 then
  begin
    Brush:= TGPSolidBrush.Create(MakeColor(255, GetRValue(C_Accent), GetGValue(C_Accent), GetBValue(C_Accent)));
    Graphics.FillEllipse(Brush,
      CenterX - ((RSize/4) * Single(FInnerCircleScale)),
      CenterY - ((RSize/4) * Single(FInnerCircleScale)),
      (RSize/2) * Single(FInnerCircleScale),
      (RSize/2) * Single(FInnerCircleScale));
    Brush.Free;
  end;

  // 4. Texto
  FFamily  := TGPFontFamily.Create(Font.Name);
  GpFont   := TGPFont.Create(FFamily, Font.Size, GetGDIPlusStyle(Font.Style), UnitPoint);
  TextBrush:= TGPSolidBrush.Create(MakeColor(255, GetRValue(C_Font), GetGValue(C_Font), GetBValue(C_Font)));

  Graphics.DrawString(Caption, -1, GPFont, MakePoint(RSize + 12, (Height/2+4) - (Font.Size * 1.2)), TextBrush);

  TextBrush.Free;
  GPFont.Free;
  FFamily.Free;
  Graphics.Free;
end;

procedure TIMRadioButton.SetChecked(const Value: Boolean);
var
  i: Integer;
begin
  if (FChecked <> Value) then
  begin
    FChecked:= Value;
    if FChecked and (Parent <> nil) then
    begin
      for i:= 0 to Parent.ControlCount - 1 do
      begin
        if (Parent.Controls[i] is TIMRadioButton) and (Parent.Controls[i] <> Self) then
          TIMRadioButton(Parent.Controls[i]).Checked := False;
      end;
    end;

    FAnimationTimer.Enabled:= True;

    if Assigned(OnClick) then
      OnClick(Self);
  end;
end;

procedure TIMRadioButton.WMLButtonDown(var Message: TWMLButtonDown);
begin
  if CanFocus then
    SetFocus;

  if not FChecked then
    Checked:= True;
  inherited;
end;

function TIMRadioButton.CanAutoSize(var NewWidth, NewHeight: Integer): Boolean;
var
  TextW, TextH: Integer;
begin
  Result:= True;
  Canvas.Font.Assign(Self.Font);

  TextW:= Canvas.TextWidth(Caption);
  TextH:= Canvas.TextHeight(Caption);

  // Cálculo: Margem(4) + Círculo(16) + Espaçamento(12) + Largura do Texto + Margem Final(8)
  NewWidth:= 4 + 16 + 12 + TextW + 8;

  // Garante uma altura mínima para o círculo (16px + anel) ou o texto
  if TextH < 24 then
    NewHeight:= 24
  else
    NewHeight:= TextH + 4;
end;

procedure TIMRadioButton.CMFontChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TIMRadioButton.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FIsHovered:= True;
  FAnimationTimer.Enabled:= True;
end;

procedure TIMRadioButton.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FIsHovered:= False;
  FAnimationTimer.Enabled:= True;
end;

procedure TIMRadioButton.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TIMRadioButton.ConstrainedResize(var MinWidth, MinHeight, MaxWidth, MaxHeight: Integer);
var
  NewW, NewH: Integer;
begin
  if AutoSize then
  begin
    NewW:= Width;
    NewH:= Height;
    CanAutoSize(NewW, NewH);

    // Ajusta os limites de redimensionamento
    MinWidth := NewW;
    MaxWidth := NewW;
    MinHeight:= NewH;
    MaxHeight:= NewH;
  end;

  inherited ConstrainedResize(MinWidth, MinHeight, MaxWidth, MaxHeight);
end;

procedure TIMRadioButton.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result:= 1;
end;

procedure TIMRadioButton.WMKeyDown(var Message: TWMKeyDown);
begin
  // Tecla Espaço seleciona o componente
  if Message.CharCode = VK_SPACE then
     Checked:= True;
  inherited;
end;

procedure TIMRadioButton.SetAccentColor(const Value: TColor);
begin
  FAccentColor:= Value;
  Invalidate;
end;

procedure TIMRadioButton.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize:= Value;
    Invalidate;
  end;
end;

procedure TIMRadioButton.SetRingColor(const Value: TColor);
begin
  FRingColor:= Value;
  Invalidate;
end;

end.
