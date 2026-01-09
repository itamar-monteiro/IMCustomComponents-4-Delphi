unit Vcl.IMComboBox;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  System.Types,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TIMComboBox = class(TCustomComboBox)
  private
    FBorderColor: TColor;
    FFocusColor: TColor;
    FBackgroundColor: TColor;
    FBorderRadius: Integer;
    FHasShadow: Boolean;
    FErrorMode: Boolean;
    FHoverBackgroundColor: TColor;
    FHoverFontColor: TColor;
    FIsFocused: Boolean;
    FHoverFontBold: Boolean;
    function ColorToARGB(ALeftColor: TColor; Alpha: Byte = 255): Cardinal;
    procedure SetBorderColor(Value: TColor);
    procedure SetFocusColor(Value: TColor);
    procedure SetBackgroundColor(Value: TColor);
    procedure SetBorderRadius(Value: Integer);
    procedure SetErrorMode(Value: Boolean);
    // Captura mensagens críticas para evitar flicker e bordas nativas
    procedure WMNCPaint(var Message: TMessage); message WM_NCPAINT;
    procedure WMPaint(var Message: TWMPaint); message WM_PAINT;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure ComboWndProc(var Message: TMessage; ComboWnd: HWnd; ComboProc: Pointer); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property BorderColor: TColor read FBorderColor write SetBorderColor default $00D1D5DB;
    property FocusColor: TColor read FFocusColor write SetFocusColor default $00FB923C;
    property BackgroundColor: TColor read FBackgroundColor write SetBackgroundColor default clWhite;
    property BorderRadius: Integer read FBorderRadius write SetBorderRadius default 6;
    property HasShadow: Boolean read FHasShadow write FHasShadow default True;
    property ErrorMode: Boolean read FErrorMode write SetErrorMode default False;
    property HoverBackgroundColor: TColor read FHoverBackgroundColor write FHoverBackgroundColor default $00F3F4F6;
    property HoverFontColor: TColor read FHoverFontColor write FHoverFontColor default clBlack;
    property HoverFontBold: Boolean read FHoverFontBold write FHoverFontBold default False;
    property Items; property Style; property Text; property Font; property Enabled;
    property OnChange; property OnClick; property OnEnter; property OnExit; property TabOrder;
    property ItemHeight;
  end;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Modern UI', [TIMComboBox]);
end;

{ TIMCustomComboBox }

function TIMComboBox.ColorToARGB(ALeftColor: TColor; Alpha: Byte): Cardinal;
var
  C: TColor;
begin
  C:= ColorToRGB(ALeftColor);
  Result:= (Alpha shl 24) or (GetRValue(C) shl 16) or (GetGValue(C) shl 8) or GetBValue(C);
end;

constructor TIMComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Style           := csOwnerDrawFixed;
  FBorderColor    := $00D1D5DB;
  FFocusColor     := $00FB923C;
  FBackgroundColor:= clWhite;
  FBorderRadius   := 8;
  FErrorMode      := False;
  FHoverBackgroundColor:= $00F3F4F6;
  FHoverFontColor := clBlack;
  Height          := 35;
  DoubleBuffered  := True;
  FHoverFontBold  := False;
end;

procedure TIMComboBox.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  // Remove totalmente as bordas nativas do Windows
  Params.Style  := Params.Style and not WS_BORDER;
  Params.ExStyle:= Params.ExStyle and not WS_EX_CLIENTEDGE;
end;

procedure TIMComboBox.ComboWndProc(var Message: TMessage; ComboWnd: HWnd; ComboProc: Pointer);
begin
  inherited;
  // Repinta ao selecionar item para garantir que o texto apareça
  if (Message.Msg = WM_LBUTTONUP) or (Message.Msg = WM_KEYDOWN) then
    Invalidate;
end;

procedure TIMComboBox.WMNCPaint(var Message: TMessage);
begin
  // Não faz nada aqui para impedir o Windows de desenhar a borda quadrada
end;

procedure TIMComboBox.WMPaint(var Message: TWMPaint);
var
  DC: HDC;
  PS: TPaintStruct;
  GPGraphics: TGPGraphics;
  Pen: TGPPen;
  Brush: TGPSolidBrush;
  Path: TGPGraphicsPath;
  R: TGPRect;
  CurrentBorderColor: TColor;
  TxtRect: TRect;
begin
  DC:= BeginPaint(Handle, PS);
  try
    GPGraphics:= TGPGraphics.Create(DC);
    try
      GPGraphics.SetSmoothingMode(SmoothingModeAntiAlias);
      GPGraphics.SetTextRenderingHint(TextRenderingHintAntiAlias);

      R:= MakeRect(0, 0, Width - 1, Height - 1);

      // Criar Caminho Arredondado
      Path:= TGPGraphicsPath.Create;
      Path.AddArc(0, 0, FBorderRadius * 2, FBorderRadius * 2, 180, 90);
      Path.AddArc(Width - (FBorderRadius * 2) - 1, 0, FBorderRadius * 2, FBorderRadius * 2, 270, 90);
      Path.AddArc(Width - (FBorderRadius * 2) - 1, Height - (FBorderRadius * 2) - 1, FBorderRadius * 2, FBorderRadius * 2, 0, 90);
      Path.AddArc(0, Height - (FBorderRadius * 2) - 1, FBorderRadius * 2, FBorderRadius * 2, 90, 90);
      Path.CloseFigure;

      // Desenhar Fundo
      Brush:= TGPSolidBrush.Create(ColorToARGB(FBackgroundColor));
      GPGraphics.FillPath(Brush, Path);
      Brush.Free;

      // Definir Cor da Borda
      if FErrorMode then
        CurrentBorderColor:= clRed
      else if FIsFocused then
        CurrentBorderColor:= FFocusColor
      else
        CurrentBorderColor:= FBorderColor;

      Pen:= TGPPen.Create(ColorToARGB(CurrentBorderColor), 1);

      if FIsFocused then
        Pen.SetWidth(1);

      GPGraphics.DrawPath(Pen, Path);

      // Desenhar Seta (Chevron)
      //Pen.SetColor(ColorToARGB($006B7280)); // Gray 500
      Pen.SetColor(ColorToARGB(FFocusColor));
      Pen.SetWidth(2.3);
      GPGraphics.DrawLine(Pen, Width - 24, (Height div 2) - 3, Width - 18, (Height div 2) + 3);
      GPGraphics.DrawLine(Pen, Width - 18, (Height div 2) + 3, Width - 12, (Height div 2) - 3);

      // Desenhar o Texto Selecionado
      Canvas.Handle:= DC;
      Canvas.Font.Assign(Self.Font);
      Canvas.Brush.Style:= bsClear;
      TxtRect:= Rect(10, 0, Width - 30, Height);
      DrawText(DC, PChar(Text), -1, TxtRect, DT_SINGLELINE or DT_VCENTER or DT_LEFT);

      Path.Free;
      Pen.Free;
    finally
      GPGraphics.Free;
    end;
  finally
    EndPaint(Handle, PS);
  end;
end;

procedure TIMComboBox.DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState);
begin
  // Itens do Dropdown
  if odSelected in State then
    Canvas.Brush.Color:= FHoverBackgroundColor
  else
    Canvas.Brush.Color:= FBackgroundColor;

  Canvas.FillRect(Rect);
  Canvas.Font.Assign(Self.Font);

  if odSelected in State then
    begin
      Canvas.Font.Color:= FHoverFontColor;
      if FHoverFontBold then
        Canvas.Font.Style:= [fsBold];
    end
  else
    Canvas.Font.Color:= Font.Color;

  Canvas.TextOut(Rect.Left + 8, Rect.Top + (Rect.Height - Canvas.TextHeight('Ap')) div 2, Items[Index]);
end;

{ Getters/Setters e Trata Focus }
procedure TIMComboBox.SetBackgroundColor(Value: TColor);
begin
  FBackgroundColor:= Value;
  Invalidate;
end;

procedure TIMComboBox.SetBorderColor(Value: TColor);
begin
  FBorderColor:= Value;
  Invalidate;
end;

procedure TIMComboBox.SetBorderRadius(Value: Integer);
begin
  FBorderRadius:= Value;
  Invalidate;
end;

procedure TIMComboBox.SetErrorMode(Value: Boolean);
begin
  FErrorMode:= Value;
  Invalidate;
end;

procedure TIMComboBox.SetFocusColor(Value: TColor);
begin
  FFocusColor:= Value;
  Invalidate;
end;

procedure TIMComboBox.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  FIsFocused:= True;
  Invalidate;
end;

procedure TIMComboBox.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  FIsFocused:= False;
  Invalidate;
end;
procedure TIMComboBox.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TIMComboBox.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

end.
