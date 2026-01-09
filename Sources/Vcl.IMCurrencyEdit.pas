unit Vcl.IMCurrencyEdit;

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
  Vcl.ExtCtrls,
  System.Math,
  Vcl.Dialogs,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TIMCurrencyEdit = class(TCustomEdit)
  private
    FBorderColor: TColor;
    FBorderWidth: Integer;
    FBorderRadius: Integer;
    FErrorMode: Boolean;
    FDecimals: Integer;
    FValue: Double;
    FOnErrorMode: TNotifyEvent;
    FFocused: Boolean;
    FFocusColor: TColor;
    FTimerAnim: TTimer;
    FGlowAlpha: Integer;
    procedure SetBorderColor(const Value: TColor);
    procedure SetBorderWidth(const Value: Integer);
    procedure SetBorderRadius(const Value: Integer);
    procedure SetErrorMode(const Value: Boolean);
    procedure SetDecimals(const Value: Integer);
    procedure SetFocusColor(const Value: TColor);
    procedure UpdateTextFromValue;
    procedure PaintBorder;
    procedure OnAnimationTimer(Sender: TObject);
    procedure UpdateMargins;

    procedure WMNCPaint(var Message: TMessage); message WM_NCPAINT;
    procedure WMPaint(var Message: TWMPaint); message WM_PAINT;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
  protected
    procedure KeyPress(var Key: Char); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure Resize; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property BorderColor: TColor read FBorderColor write SetBorderColor default $00C7C8B9;
    property BorderWidth: Integer read FBorderWidth write SetBorderWidth default 1;
    property BorderRadius: Integer read FBorderRadius write SetBorderRadius default 8;
    property ErrorMode: Boolean read FErrorMode write SetErrorMode default False;
    property Decimals: Integer read FDecimals write SetDecimals default 2;
    property FocusColor: TColor read FFocusColor write SetFocusColor default $00FB923C;
    property Value: Double read FValue;
    property Align; property Anchors; property Color; property Font;
    property ParentColor; property ParentFont; property TabOrder; property Visible;
    property OnChange; property OnEnter; property OnExit;
    property OnErrorMode: TNotifyEvent read FOnErrorMode write FOnErrorMode;
  end;

implementation

constructor TIMCurrencyEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBorderColor := $00C7C8B9;
  FBorderWidth := 1;
  FBorderRadius:= 8;
  FErrorMode   := False;
  FFocusColor  := $00FB923C;
  FFocused     := False;
  FDecimals    := 2;
  FValue       := 0;
  FGlowAlpha   := 0;
  Alignment    := taRightJustify;
  BorderStyle  := bsNone;
  AutoSize     := False;
  Height       := 32;

  FTimerAnim:= TTimer.Create(Self);
  FTimerAnim.Enabled := False;
  FTimerAnim.Interval:= 15; // ~60 FPS para suavidade
  FTimerAnim.OnTimer := OnAnimationTimer;

  UpdateTextFromValue;
end;

destructor TIMCurrencyEdit.Destroy;
begin
  FTimerAnim.Free;
  inherited;
end;

procedure TIMCurrencyEdit.OnAnimationTimer(Sender: TObject);
const
  MAX_ALPHA = 50;
  STEP = 10; // Aumentado levemente para uma transição mais perceptível
begin
  if FFocused then
    begin
      if FGlowAlpha < 60 then
        Inc(FGlowAlpha, 10)
      else
        FTimerAnim.Enabled:= False;
    end
  else
    begin
      if FGlowAlpha > 0 then
        Dec(FGlowAlpha, 10)
      else
        FTimerAnim.Enabled:= False;
    end;

  // Usamos Invalidate e RedrawWindow para garantir limpeza total
  RedrawWindow(Handle, nil, 0, RDW_INVALIDATE or RDW_FRAME or RDW_UPDATENOW or RDW_ERASE or RDW_ERASENOW);
end;

procedure TIMCurrencyEdit.PaintBorder;
var
  DC: HDC;
  Graphics: TGPGraphics;
  Pen: TGPPen;
  Path: TGPGraphicsPath;
  R: TRect;
  ColorHex, GlowColor: Cardinal;
begin
  DC := GetWindowDC(Handle);
  try
    Graphics := TGPGraphics.Create(DC);
    // CONFIGURAÇÕES PARA MÁXIMA SUAVIDADE
    Graphics.SetSmoothingMode(SmoothingModeAntiAlias);
    Graphics.SetInterpolationMode(InterpolationModeHighQualityBicubic);

    GetWindowRect(Handle, R);
    OffsetRect(R, -R.Left, -R.Top);

    // Determina a cor base
    if FErrorMode then
      ColorHex:= $FFEF4444
    else if FFocused or (FGlowAlpha > 0) then
      ColorHex:= ColorRefToARGB(ColorToRGB(FFocusColor))
    else
      ColorHex:= ColorRefToARGB(ColorToRGB(FBorderColor));

    // 1. DESENHO DO GLOW (Brilho Externo Suave)
    if (FGlowAlpha > 0) and not FErrorMode then
    begin
      GlowColor:= (Cardinal(FGlowAlpha div 2) shl 24) or (ColorHex and $00FFFFFF);
      Pen      := TGPPen.Create(GlowColor, FBorderWidth + 2);
      Path     := TGPGraphicsPath.Create;

      // Desenhamos um caminho ligeiramente interno para o glow não "vazar"
      Path.AddArc(1, 1, FBorderRadius * 2.5, FBorderRadius * 2.5, 180, 90);
      Path.AddArc(R.Width-(FBorderRadius * 2.5)-2, 1, FBorderRadius * 2.5, FBorderRadius * 2.5, 270, 90);
      Path.AddArc(R.Width-(FBorderRadius * 2.5)-2, R.Height-(FBorderRadius * 2.5)-2, FBorderRadius * 2.5, FBorderRadius * 2.5, 0, 90);
      Path.AddArc(1, R.Height-(FBorderRadius * 2.5)-2, FBorderRadius * 2.5, FBorderRadius * 2.5, 90, 90);
      Path.CloseFigure;
      Graphics.DrawPath(Pen, Path);
      Path.Free; Pen.Free;
    end;

    // 2. DESENHO DA BORDA PRINCIPAL (Sólida e Suave)
    ColorHex:= $FF000000 or (ColorHex and $00FFFFFF);
    Pen     := TGPPen.Create(ColorHex, FBorderWidth);
    Path    := TGPGraphicsPath.Create;

    // O segredo do serrilhado: usar 0.5f de margem para o GDI+ alinhar o pixel
    Path.AddArc(0.5, 0.5, FBorderRadius * 2.5, FBorderRadius * 2.5, 180, 90);
    Path.AddArc(R.Width-(FBorderRadius * 2.5)-1.5, 0.5, FBorderRadius * 2.5, FBorderRadius * 2.5, 270, 90);
    Path.AddArc(R.Width-(FBorderRadius * 2.5)-1.5, R.Height-(FBorderRadius * 2.5)-1.5, FBorderRadius * 2.5, FBorderRadius * 2.5, 0, 90);
    Path.AddArc(0.5, R.Height-(FBorderRadius * 2.5)-1.5, FBorderRadius * 2.5, FBorderRadius * 2.5, 90, 90);
    Path.CloseFigure;

    Graphics.DrawPath(Pen, Path);

    Path.Free;
    Pen.Free;
    Graphics.Free;
  finally
    ReleaseDC(Handle, DC);
  end;
end;

procedure TIMCurrencyEdit.Resize;
begin
  UpdateMargins; // Aplica o padding assim que o Handle é criado
  inherited;
end;

procedure TIMCurrencyEdit.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  FFocused:= True;
  FTimerAnim.Enabled:= True;
end;

procedure TIMCurrencyEdit.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  FFocused:= False;
  FTimerAnim.Enabled:= True;
end;

procedure TIMCurrencyEdit.WMPaint(var Message: TWMPaint);
begin
  inherited;
  PaintBorder;
  PostMessage(Handle, WM_NCPAINT, 0, 0);
end;

procedure TIMCurrencyEdit.WMNCPaint(var Message: TMessage);
begin
  PaintBorder;
end;

procedure TIMCurrencyEdit.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style:= Params.Style or ES_RIGHT or ES_MULTILINE or ES_AUTOVSCROLL;
end;

procedure TIMCurrencyEdit.CreateWnd;
begin
  inherited;
  UpdateMargins;
end;

procedure TIMCurrencyEdit.UpdateMargins;
var
  R: TRect;
begin
  // Define o retângulo onde o texto pode ser desenhado
  // Deixamos um espaço para o BorderRadius e o BorderWidth
  R := ClientRect;
  R.Left  := FBorderRadius + 4;
  R.Top   := (Height div 2) - (Abs(Font.Height) div 2) - 4; // Centralização Vertical
  R.Right := ClientWidth - 6;
  R.Bottom:= ClientHeight;

  SendMessage(Handle, EM_SETRECT, 0, LPARAM(@R));
end;

procedure TIMCurrencyEdit.UpdateTextFromValue;
begin
  Text:= FormatFloat('#,##0.' + StringOfChar('0', FDecimals), FValue);
end;

procedure TIMCurrencyEdit.KeyPress(var Key: Char);
var
  TempStr: string;
begin
  if CharInSet(Key, ['0'..'9']) then
    begin
      TempStr:= StringReplace(Text, FormatSettings.ThousandSeparator, '', [rfReplaceAll]);
      TempStr:= StringReplace(TempStr, FormatSettings.DecimalSeparator, '', [rfReplaceAll]);
      TempStr:= TempStr + Key;

      if FDecimals > 0 then
        FValue:= StrToFloatDef(TempStr, 0) / System.Math.Power(10, FDecimals)
      else
        FValue:= StrToFloatDef(TempStr, 0);

      UpdateTextFromValue;
      Key:= #0;
    end
  else if Key = #8 then // Backspace
    begin
      TempStr:= StringReplace(Text, FormatSettings.ThousandSeparator, '', [rfReplaceAll]);
      TempStr:= StringReplace(TempStr, FormatSettings.DecimalSeparator, '', [rfReplaceAll]);
      Delete(TempStr, Length(TempStr), 1);

      if TempStr = '' then
        FValue:= 0
      else if FDecimals > 0 then
        FValue:= StrToFloatDef(TempStr, 0) / System.Math.Power(10, FDecimals)
      else
        FValue:= StrToFloatDef(TempStr, 0);

      UpdateTextFromValue;
      Key:= #0;
    end
  else if not CharInSet(Key, [#13, #27]) then
    Key:= #0;

  inherited KeyPress(Key);
end;

procedure TIMCurrencyEdit.DoExit;
begin
  inherited;
  UpdateTextFromValue;
end;

procedure TIMCurrencyEdit.SetBorderColor(const Value: TColor);
begin
  FBorderColor:= Value;
  Invalidate;
end;

procedure TIMCurrencyEdit.SetBorderRadius(const Value: Integer);
begin
  FBorderRadius:= Value;
  Invalidate;
end;

procedure TIMCurrencyEdit.SetBorderWidth(const Value: Integer);
begin
  FBorderWidth:= Value;
  Invalidate;
end;

procedure TIMCurrencyEdit.SetDecimals(const Value: Integer);
begin
  FDecimals:= Value;
  UpdateTextFromValue;
end;

procedure TIMCurrencyEdit.SetFocusColor(const Value: TColor);
begin
  FFocusColor:= Value;
  if FFocused then
    Invalidate;
end;

procedure TIMCurrencyEdit.SetErrorMode(const Value: Boolean);
begin
  if FErrorMode <> Value then
  begin
    FErrorMode:= Value;
    if FErrorMode and Assigned(FOnErrorMode) then
      FOnErrorMode(Self);
    Invalidate;
  end;
end;

end.
