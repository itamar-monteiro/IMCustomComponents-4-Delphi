unit Vcl.IMCardPanel;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.ExtCtrls,
  Vcl.Graphics,
  Winapi.GDIPOBJ,
  Winapi.GDIPAPI,
  Winapi.Windows;

type
  // Classe para agrupar as propriedades de raio das bordas
  TBorderRadius = class(TPersistent)
  private
    FTopLeft, FTopRight,
    FBottomLeft, FBottomRight: Integer;
    FOnChange: TNotifyEvent;
    procedure SetValue(Index: Integer; Value: Integer);
  published
    procedure Assign(Source: TPersistent); override;
    property TopLeft: Integer index 0 read FTopLeft write SetValue default 1;
    property TopRight: Integer index 1 read FTopRight write SetValue default 1;
    property BottomLeft: Integer index 2 read FBottomLeft write SetValue default 1;
    property BottomRight: Integer index 3 read FBottomRight write SetValue default 1;
  end;

  TIMCardPanel = class(TCustomPanel)
  private
    FBorderRadius: TBorderRadius;
    FBorderColor: TColor;
    FBorderWidth: Integer;
    FShowShadow: Boolean;
    FShadowWidth: Integer;
    FShadowColor: TColor;
    procedure SetBorderColor(const Value: TColor);
    procedure SetBorderWidth(const Value: Integer);
    procedure OnBorderRadiusChange(Sender: TObject);
    procedure SetShowShadow(const Value: Boolean);
    procedure SetShadowWidth(const Value: Integer);
    procedure SetShadowColor(const Value: TColor);
  protected
    procedure Paint; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property BorderRadius: TBorderRadius read FBorderRadius write FBorderRadius;
    property BorderColor: TColor read FBorderColor write SetBorderColor default $00606060;
    property BorderWidth: Integer read FBorderWidth write SetBorderWidth default 1;
    // Redeclarando as propriedades comuns do Panel
    property Align;
    property Anchors;
    property Color;
    property Caption;
    property Font;
    property ParentColor;
    property ShowCaption;
    property ShowShadow: Boolean read FShowShadow write SetShowShadow default True;
    property ShadowWidth: Integer read FShadowWidth write SetShadowWidth default 5;
    property ShadowColor: TColor read FShadowColor write SetShadowColor default clGray;
    property Visible;
  end;

implementation

{ TBorderRadius }

procedure TBorderRadius.SetValue(Index: Integer; Value: Integer);
begin
  case Index of
    0: FTopLeft    := Value;
    1: FTopRight   := Value;
    2: FBottomLeft := Value;
    3: FBottomRight:= Value;
  end;

  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TBorderRadius.Assign(Source: TPersistent);
begin
  if Source is TBorderRadius then
    begin
      FTopLeft    := TBorderRadius(Source).TopLeft;
      FTopRight   := TBorderRadius(Source).TopRight;
      FBottomLeft := TBorderRadius(Source).BottomLeft;
      FBottomRight:= TBorderRadius(Source).BottomRight;

      if Assigned(FOnChange) then
        FOnChange(Self);
    end
  else
    inherited;
end;

constructor TIMCardPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBorderRadius:= TBorderRadius.Create;
  FBorderRadius.FOnChange:= OnBorderRadiusChange;
  FBorderRadius.TopLeft    := 1;
  FBorderRadius.TopRight   := 1;
  FBorderRadius.BottomLeft := 1;
  FBorderRadius.BottomRight:= 1;

  FShowShadow := True;
  FShadowWidth:= 5;
  FShadowColor:= clGray;

  FBorderColor:= $00606060;
  FBorderWidth:= 1;
  ControlStyle:= ControlStyle + [csOpaque]; // Melhora o flickering

  DoubleBuffered:= True;
  Width := 300;
  Height:= 150;
end;

destructor TIMCardPanel.Destroy;
begin
  FBorderRadius.Free;
  inherited;
end;

procedure TIMCardPanel.OnBorderRadiusChange(Sender: TObject);
begin
  Invalidate; // Redesenha o componente quando o raio muda
end;

procedure TIMCardPanel.SetBorderColor(const Value: TColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor:= Value;
    Invalidate;
  end;
end;

procedure TIMCardPanel.SetBorderWidth(const Value: Integer);
begin
  if FBorderWidth <> Value then
  begin
    FBorderWidth:= Value;
    Invalidate;
  end;
end;

procedure TIMCardPanel.SetShadowColor(const Value: TColor);
begin
  if FShadowColor <> Value then
  begin
    FShadowColor:= Value;
    Invalidate;
  end;
end;

procedure TIMCardPanel.SetShadowWidth(const Value: Integer);
begin
  if FShadowWidth <> Value then
  begin
    FShadowWidth:= Value;
    Invalidate;
  end;
end;

procedure TIMCardPanel.SetShowShadow(const Value: Boolean);
begin
  if FShowShadow <> Value then
  begin
    FShowShadow:= Value;
    Invalidate;
  end;
end;

procedure TIMCardPanel.Resize;
begin
  inherited;
  Invalidate;
end;

procedure TIMCardPanel.Paint;
var
  Graphics: TGPGraphics;
  Pen: TGPPen;
  Brush, ShadowBrush: TGPSolidBrush;
  Path: TGPGraphicsPath;
  W, H, Off, Margin: Integer;
  RGB_C, RGB_B, RGB_S: LongInt;
  I: Integer;
  R: TRect;
begin
  W := Width;
  H := Height;
  Off := FBorderWidth div 2;

  // Define a margem para a sombra aparecer
  if FShowShadow then
    Margin:= FShadowWidth
  else
    Margin:= 0;

  RGB_C:= ColorToRGB(Self.Color);
  RGB_B:= ColorToRGB(FBorderColor);
  RGB_S:= ColorToRGB(FShadowColor);

  Graphics:= TGPGraphics.Create(Canvas.Handle);
  try
    Graphics.SetSmoothingMode(SmoothingModeAntiAlias);

    // 1. DESENHAR A SOMBRA (Atrás e deslocada para a direita/baixo)
    if FShowShadow and (FShadowWidth > 0) then
    begin
      for I:= FShadowWidth downto 1 do
      begin
        Path:= TGPGraphicsPath.Create;
        try
          // A sombra começa onde o card começa, mas termina na borda total do componente
          // Desloca ligeiramente para dar o efeito de profundidade
          Path.AddArc(I, I, FBorderRadius.TopLeft * 2, FBorderRadius.TopLeft * 2, 180, 90);
          Path.AddArc(W - (FBorderRadius.TopRight * 2) - 1, I, FBorderRadius.TopRight * 2, FBorderRadius.TopRight * 2, 270, 90);
          Path.AddArc(W - (FBorderRadius.BottomRight * 2) - 1, H - (FBorderRadius.BottomRight * 2) - 1, FBorderRadius.BottomRight * 2, FBorderRadius.BottomRight * 2, 0, 90);
          Path.AddArc(I, H - (FBorderRadius.BottomLeft * 2) - 1, FBorderRadius.BottomLeft * 2, FBorderRadius.BottomLeft * 2, 90, 90);
          Path.CloseFigure;

          ShadowBrush:= TGPSolidBrush.Create(Winapi.GDIPAPI.MakeColor(50 div I, GetRValue(RGB_S), GetGValue(RGB_S), GetBValue(RGB_S)));
          try
            Graphics.FillPath(ShadowBrush, Path);
          finally
            ShadowBrush.Free;
          end;
        finally
          Path.Free;
        end;
      end;
    end;


    // 2. DESENHAR O CORPO DO CARD (Fundo e Borda)
    // O corpo do card NÃO ocupa o componente inteiro quando há sombra
    Path := TGPGraphicsPath.Create;
    try
      Path.AddArc(Off, Off, FBorderRadius.TopLeft * 2, FBorderRadius.TopLeft * 2, 180, 90);
      Path.AddArc(W - (FBorderRadius.TopRight * 2) - Margin - 1, Off, FBorderRadius.TopRight * 2, FBorderRadius.TopRight * 2, 270, 90);
      Path.AddArc(W - (FBorderRadius.BottomRight * 2) - Margin - 1, H - (FBorderRadius.BottomRight * 2) - Margin - 1, FBorderRadius.BottomRight * 2, FBorderRadius.BottomRight * 2, 0, 90);
      Path.AddArc(Off, H - (FBorderRadius.BottomLeft * 2) - Margin - 1, FBorderRadius.BottomLeft * 2, FBorderRadius.BottomLeft * 2, 90, 90);
      Path.CloseFigure;

      Brush:= TGPSolidBrush.Create(Winapi.GDIPAPI.MakeColor(255, GetRValue(RGB_C), GetGValue(RGB_C), GetBValue(RGB_C)));
      try
        Graphics.FillPath(Brush, Path);
      finally
        Brush.Free;
      end;

      if FBorderWidth > 0 then
      begin
        Pen:= TGPPen.Create(Winapi.GDIPAPI.MakeColor(255, GetRValue(RGB_B), GetGValue(RGB_B), GetBValue(RGB_B)), FBorderWidth);
        try
          Graphics.DrawPath(Pen, Path);
        finally
          Pen.Free;
        end;
      end;
    finally
      Path.Free;
    end;

    // Texto Centralizado (levando em conta a área visível do card)
    if ShowCaption and (Caption <> '') then
    begin
      Canvas.Brush.Style:= bsClear;
      Canvas.Font       := Self.Font;

      R:= GetClientRect;
      Dec(R.Right, Margin);
      Dec(R.Bottom, Margin);
      DrawText(Canvas.Handle, PChar(Caption), -1, R, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    end;
  finally
    Graphics.Free;
  end;
end;

end.
