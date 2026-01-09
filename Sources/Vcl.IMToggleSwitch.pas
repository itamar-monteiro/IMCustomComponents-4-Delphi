unit Vcl.IMToggleSwitch;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Winapi.Windows,
  System.UITypes,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TIMToggleSwitch = class(TCustomControl)
  private
    FColorOn: TColor;
    FColorOff: TColor;
    FColorThumb: TColor;
    FChecked: Boolean;
    FLabelOn: string;
    FLabelOff: string;
    FOnChange: TNotifyEvent;
    FTimer: TTimer;
    FThumbPos: Single;
    FTargetPos: Single;
    FPercent: Single; // Progresso da animação (0 a 1)
    procedure SetChecked(const Value: Boolean);
    procedure SetColorOff(const Value: TColor);
    procedure SetColorOn(const Value: TColor);
    procedure SetLabelOff(const Value: string);
    procedure SetLabelOn(const Value: string);
    procedure OnTimer(Sender: TObject);
    function GetMaxPos: Single;
    function ColorToARGB(ALColor: TColor; AAlpha: Byte = 255): DWORD;
    function InterpolateColor(StartColor, EndColor: TColor; Fraction: Single): TColor;
    function GetGDIPlusStyle(AStyle: TFontStyles): Integer;
  protected
    procedure Paint; override;
    procedure Click; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Checked: Boolean read FChecked write SetChecked default False;
    property ColorOn: TColor read FColorOn write SetColorOn default $004CD964;
    property ColorOff: TColor read FColorOff write SetColorOff default $00D1D1D1;
    property ColorThumb: TColor read FColorThumb write FColorThumb default clWhite;
    property LabelOn: string read FLabelOn write SetLabelOn;
    property LabelOff: string read FLabelOff write SetLabelOff;
    property Width default 50;
    property Height default 25;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnClick;
    property Enabled;
    property Visible;
    property Font;
  end;

implementation

{ TIMCustomToggleSwitch }

constructor TIMToggleSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DoubleBuffered:= True;
  Width      := 50;
  Height     := 25;
  FColorOn   := $004CD964;
  FColorOff  := $00D1D1D1;
  FColorThumb:= clWhite;
  FChecked   := False;
  FThumbPos  := 2;
  FPercent   := 0;
  Cursor     := crHandPoint;

  FTimer:= TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval:= 25;
  FTimer.OnTimer := OnTimer;
end;

destructor TIMToggleSwitch.Destroy;
begin
  FTimer.Free;
  inherited;
end;

function TIMToggleSwitch.ColorToARGB(ALColor: TColor; AAlpha: Byte): DWORD;
var
  T: TColor;
begin
  T:= ColorToRGB(ALColor);
  Result:= (AAlpha shl 24) or (GetRValue(T) shl 16) or (GetGValue(T) shl 8) or GetBValue(T);
end;

function TIMToggleSwitch.InterpolateColor(StartColor, EndColor: TColor; Fraction: Single): TColor;
var
  r1, g1, b1, r2, g2, b2: Byte;
begin
  StartColor:= ColorToRGB(StartColor);
  EndColor  := ColorToRGB(EndColor);
  r1        := GetRValue(StartColor);
  g1        := GetGValue(StartColor);
  b1        := GetBValue(StartColor);
  r2        := GetRValue(EndColor);
  g2        := GetGValue(EndColor);
  b2        := GetBValue(EndColor);

  Result:= RGB(Round(r1 + (r2 - r1) * Fraction), Round(g1 + (g2 - g1) * Fraction), Round(b1 + (b2 - b1) * Fraction));
end;

function TIMToggleSwitch.GetGDIPlusStyle(AStyle: TFontStyles): Integer;
begin
  Result:= FontStyleRegular;

  if fsBold in AStyle      then Result:= Result or FontStyleBold;
  if fsItalic in AStyle    then Result:= Result or FontStyleItalic;
  if fsUnderline in AStyle then Result:= Result or FontStyleUnderline;
  if fsStrikeOut in AStyle then Result:= Result or FontStyleStrikeout;
end;

function TIMToggleSwitch.GetMaxPos: Single;
begin
  Result:= Width - (Height - 4) - 2;
end;

procedure TIMToggleSwitch.OnTimer(Sender: TObject);
const
  SENSITIVITY = 0.22; // Reduzido levemente para um "deslize" mais suave
begin
  if Abs(FThumbPos - FTargetPos) > 0.05 then
    begin
      FThumbPos:= FThumbPos + (FTargetPos - FThumbPos) * SENSITIVITY;

      // Calcula o percentual de deslocamento para a cor
      FPercent:= (FThumbPos - 2) / (GetMaxPos - 2);

      if FPercent < 0 then
        FPercent:= 0;

      if FPercent > 1 then
        FPercent:= 1;

      Invalidate;
    end
  else
    begin
      FThumbPos:= FTargetPos;
      if FChecked then
        FPercent:= 1
      else
        FPercent:= 0;

      FTimer.Enabled:= False;
      Invalidate;
    end;
end;

procedure TIMToggleSwitch.Paint;
var
  Graphics: TGPGraphics;
  Brush: TGPSolidBrush;
  Path: TGPGraphicsPath;
  CurrentBG: TColor;
  H, ThumbSize: Single;
  FontFamily: TGPFontFamily;
  GdipFont: TGPFont;
  LabelText: string;
  StringFormat: TGPStringFormat;
  TextRect: TGPRectF;
begin
  inherited;
  H       := Height;
  Graphics:= TGPGraphics.Create(Canvas.Handle);

  try
    Graphics.SetSmoothingMode(SmoothingModeAntiAlias);

    // 1. Fundo com transição de cor suave
    CurrentBG:= InterpolateColor(FColorOff, FColorOn, FPercent);
    Brush    := TGPSolidBrush.Create(ColorToARGB(CurrentBG));
    try
      Path:= TGPGraphicsPath.Create;
      Path.AddArc(0, 0, H, H, 90, 180);
      Path.AddArc(Width - H, 0, H, H, 270, 180);
      Path.CloseFigure;
      Graphics.FillPath(Brush, Path);
      Path.Free;
    finally
      Brush.Free;
    end;

    // 2. Exibição dos Labels
    LabelText:= '';
    if FChecked then
      LabelText:= FLabelOn
    else
      LabelText:= FLabelOff;

    if LabelText <> '' then
    begin
      Brush       := TGPSolidBrush.Create(ColorToARGB(Self.Font.Color));
      FontFamily  := TGPFontFamily.Create(Self.Font.Name);
      GdipFont    := TGPFont.Create(FontFamily, Self.Font.Size, GetGDIPlusStyle(Self.Font.Style), UnitPoint);
      StringFormat:= TGPStringFormat.Create;
      try
        StringFormat.SetAlignment(StringAlignmentCenter);
        StringFormat.SetLineAlignment(StringAlignmentCenter);

        // Define a área de texto excluindo a área ocupada pelo círculo
        ThumbSize:= H - 4;
        if FChecked then
          TextRect:= MakeRect(0.0, 0.0, Width - ThumbSize, H)
        else
          TextRect:= MakeRect(ThumbSize+2, 0.0, Width - ThumbSize, H);

        Graphics.DrawString(LabelText, -1, GdipFont, TextRect, StringFormat, Brush);
      finally
        StringFormat.Free;
        GdipFont.Free;
        FontFamily.free;
        Brush.Free;
      end;
    end;

    // 3. Thumb (Círculo)
    Brush:= TGPSolidBrush.Create(ColorToARGB(FColorThumb));
    try
      ThumbSize:= H - 4;
      Graphics.FillEllipse(Brush, MakeRect(FThumbPos, 2.0, ThumbSize, ThumbSize));
    finally
      Brush.Free;
    end;
  finally
    Graphics.Free;
  end;
end;

procedure TIMToggleSwitch.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked:= Value;

    if FChecked then
      FTargetPos:= GetMaxPos
    else
      FTargetPos:= 2;

    FTimer.Enabled:= True;

    if Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TIMToggleSwitch.Click;
begin
  Checked:= not Checked;
  inherited Click;
end;

procedure TIMToggleSwitch.Resize;
begin
  inherited;
  if FChecked then
    begin
      FThumbPos:= GetMaxPos;
      FPercent := 1;
    end
  else
    begin
      FThumbPos:= 2;
      FPercent := 0;
    end;

  Invalidate;
end;

procedure TIMToggleSwitch.SetColorOff(const Value: TColor);
begin
  FColorOff:= Value;
  Invalidate;
end;

procedure TIMToggleSwitch.SetColorOn(const Value: TColor);
begin
  FColorOn:= Value;
  Invalidate;
end;

procedure TIMToggleSwitch.SetLabelOff(const Value: string);
begin
  FLabelOff:= Value;
  Invalidate;
end;

procedure TIMToggleSwitch.SetLabelOn(const Value: string);
begin
  FLabelOn:= Value;
  Invalidate;
end;

end.
