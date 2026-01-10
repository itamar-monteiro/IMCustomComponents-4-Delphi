unit Vcl.IMTooltip;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ExtCtrls,
  System.Math,
  Winapi.Windows,
  Winapi.Messages,
  Vcl.Graphics,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TTooltipPosition = (tpTop, tpBottom, tpLeft, tpRight);
  TControlAccessor = class(TControl);

  TIMTooltip = class(TComponent)
  private
    FHintWindow: TForm;
    FBackgroundColor: TColor;
    FTextColor: TColor;
    FDisplayTime: Integer;
    FTargetControl: TControl;
    FActiveControl: TControl;
    FTimerClose: TTimer;
    FAnimationTimer: TTimer;
    FFont: TFont;
    FPosition: TTooltipPosition;
    FAlpha: Byte;
    FCurrentPos: TPoint;
    FTargetPos: TPoint;
    FText: string;
    procedure SetFont(const Value: TFont);
    procedure OnTargetMouseEnter(Sender: TObject);
    procedure OnTargetMouseLeave(Sender: TObject);
    procedure PaintTooltip(Sender: TObject);
    procedure AnimateStep(Sender: TObject);
    procedure CloseTimerEvent(Sender: TObject);
    procedure RenderStyledText(Graphics: TGPGraphics; const Text: string; Rect: TGPRectF;
    GDFontFamily: TGPFontFamily; FontSize: Single; Brush: TGPBrush);
    function CalculateHTMLSize(const Text: string; GDFontFamily: TGPFontFamily; FontSize: Single): TSize;
    procedure SetPosition(const Value: TTooltipPosition);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Bind(AControl: TControl; const AText: string);
    procedure BindHint(AControl: TControl; const AText: string);
  published
    property TargetControl: TControl read FTargetControl write FTargetControl;
    property BackgroundColor: TColor read FBackgroundColor write FBackgroundColor default $2D2D2D;
    property TextColor: TColor read FTextColor write FTextColor default clWhite;
    property Font: TFont read FFont write SetFont;
    property Position: TTooltipPosition read FPosition write SetPosition default tpTop;
    property DisplayTime: Integer read FDisplayTime write FDisplayTime default 3000;
  end;

implementation

{ TIMTooltip }

constructor TIMTooltip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBackgroundColor:= $2D2D2D;
  FTextColor      := clWhite;
  FDisplayTime    := 3000;
  FPosition       := tpTop;
  FFont           := TFont.Create;
  FFont.Name      := 'Segoe UI';
  FFont.Size      := 9;

  FHintWindow            := TForm.CreateNew(nil);
  FHintWindow.BorderStyle:= bsNone;
  FHintWindow.FormStyle  := fsStayOnTop;
  FHintWindow.AlphaBlend := True;
  FHintWindow.Color      := clFuchsia;
  FHintWindow.TransparentColor     := True;
  FHintWindow.TransparentColorValue:= clFuchsia;
  FHintWindow.OnPaint:= PaintTooltip;

  FTimerClose:= TTimer.Create(Self);
  FTimerClose.Enabled:= False;
  FTimerClose.OnTimer:= CloseTimerEvent;

  FAnimationTimer:= TTimer.Create(Self);
  FAnimationTimer.Interval:= 30;
  FAnimationTimer.OnTimer := AnimateStep;
end;

destructor TIMTooltip.Destroy;
begin
  FFont.Free;
  FHintWindow.Free;
  inherited Destroy;
end;

procedure TIMTooltip.SetFont(const Value: TFont);
begin
  FFont.Assign(Value);
end;

procedure TIMTooltip.SetPosition(const Value: TTooltipPosition);
begin
  if FPosition <> Value then
  begin
    FPosition:= Value;
    // Se o tooltip estiver visível, podemos forçar um reposicionamento ou apenas fechar
    if Assigned(FHintWindow) and FHintWindow.Visible then
      FHintWindow.Hide;
  end;
end;

procedure TIMTooltip.RenderStyledText(Graphics: TGPGraphics; const Text: string; Rect: TGPRectF; GDFontFamily: TGPFontFamily;
FontSize: Single; Brush: TGPBrush);
var
  i: Integer;
  Tag, CurrentSegment: string;
  CurrentStyle: Integer;
  DrawRect: TGPRectF;
  GDFont: TGPFont;
  Size: TGPRectF;
begin
  CurrentStyle  := FontStyleRegular;
  CurrentSegment:= '';
  DrawRect      := Rect;
  i:= 1;

  while i <= Length(Text) do
  begin
    if (Text[i] = '<') then
      begin
        // Desenha o que acumulou até agora antes da tag
        if CurrentSegment <> '' then
        begin
          GDFont:= TGPFont.Create(GDFontFamily, FontSize, CurrentStyle, UnitPoint);
          Graphics.MeasureString(CurrentSegment, -1, GDFont, MakeRect(0.0, 0.0, 1000.0, 1000.0), nil, Size);
          Graphics.DrawString(CurrentSegment, -1, GDFont, DrawRect, nil, Brush);
          DrawRect.X:= DrawRect.X + Size.Width - (FontSize/3); // Avança cursor X
          GDFont.Free;
          CurrentSegment:= '';
        end;

        // Processa a Tag
        Tag:= '';
        Inc(i);
        while (i <= Length(Text)) and (Text[i] <> '>') do
        begin
          Tag:= Tag + LowerCase(Text[i]);
          Inc(i);
        end;

        // Tags HTML
        if Tag = 'b' then
          CurrentStyle:= CurrentStyle or FontStyleBold
        else if Tag = '/b' then
          CurrentStyle:= CurrentStyle and not FontStyleBold
        else if Tag = 'i' then
          CurrentStyle:= CurrentStyle or FontStyleItalic
        else if Tag = '/i' then
          CurrentStyle:= CurrentStyle and not FontStyleItalic
        else if Tag = 'u' then
          CurrentStyle:= CurrentStyle or FontStyleUnderline
        else if Tag = '/u' then
          CurrentStyle:= CurrentStyle and not FontStyleUnderline
        else if Tag = 'br' then
        begin
          DrawRect.X := Rect.X;
          DrawRect.Y := DrawRect.Y + FontSize + 5;
        end;
      end
    else
      CurrentSegment:= CurrentSegment + Text[i];

    Inc(i);
  end;

  // Desenha o último segmento
  if CurrentSegment <> '' then
  begin
    GDFont:= TGPFont.Create(GDFontFamily, FontSize, CurrentStyle, UnitPoint);
    Graphics.DrawString(CurrentSegment, -1, GDFont, DrawRect, nil, Brush);
    GDFont.Free;
  end;
end;

function TIMTooltip.CalculateHTMLSize(const Text: string; GDFontFamily: TGPFontFamily; FontSize: Single): TSize;
var
  Graphics: TGPGraphics;
  i, CurrentStyle: Integer;
  Tag, CurrentSegment: string;
  GDFont: TGPFont;
  Size: TGPRectF;
  TotalW, TotalH, MaxW: Single;
begin
  Graphics    := TGPGraphics.Create(FHintWindow.Canvas.Handle);
  CurrentStyle:= FontStyleRegular;
  TotalW      := 0;
  TotalH      := FontSize + 10;
  MaxW        := 0;
  CurrentSegment:= '';
  i:= 1;

  try
    while i <= Length(Text) do
    begin
      if Text[i] = '<' then
        begin
          if CurrentSegment <> '' then
          begin
            GDFont:= TGPFont.Create(GDFontFamily, FontSize, CurrentStyle, UnitPoint);
            Graphics.MeasureString(CurrentSegment, -1, GDFont, MakeRect(0.0, 0.0, 1000.0, 1000.0), nil, Size);
            TotalW:= TotalW + Size.Width - (FontSize/3);
            GDFont.Free;
            CurrentSegment := '';
          end;

          Tag:= ''; Inc(i);

          while (i <= Length(Text)) and (Text[i] <> '>') do
          begin
            Tag:= Tag + LowerCase(Text[i]); Inc(i);
          end;

          if Tag = 'b' then
            CurrentStyle:= CurrentStyle or FontStyleBold
          else if Tag = '/b' then
            CurrentStyle:= CurrentStyle and not FontStyleBold
          else if Tag = 'br' then
            begin
              MaxW  := Max(MaxW, TotalW);
              TotalW:= 0;
              TotalH:= TotalH + FontSize + 5;
            end;
        end
      else
        CurrentSegment:= CurrentSegment + Text[i];

      Inc(i);
    end;

    if CurrentSegment <> '' then
    begin
      GDFont:= TGPFont.Create(GDFontFamily, FontSize, CurrentStyle, UnitPoint);
      Graphics.MeasureString(CurrentSegment, -1, GDFont, MakeRect(0.0, 0.0, 1000.0, 1000.0), nil, Size);

      TotalW:= TotalW + Size.Width;
      GDFont.Free;
    end;

    MaxW     := Max(MaxW, TotalW);
    Result.cx:= Round(MaxW);
    Result.cy:= Round(TotalH);
  finally
    Graphics.Free;
  end;
end;

procedure TIMTooltip.PaintTooltip(Sender: TObject);
var
  Graphics: TGPGraphics;
  Brush: TGPSolidBrush;
  GDFontFamily: TGPFontFamily;
  TextBrush: TGPSolidBrush;
  Path: TGPGraphicsPath;
  R: TGPRectF;
  ASize: Single;
begin
  ASize   := 10.0;
  Graphics:= TGPGraphics.Create(FHintWindow.Canvas.Handle);
  try
    Graphics.SetSmoothingMode(SmoothingModeAntiAlias);
    Graphics.SetTextRenderingHint(TextRenderingHintClearTypeGridFit);
    Graphics.Clear(ColorRefToARGB(ColorToRGB(clFuchsia)));

    R := MakeRect(0.0, 0.0, FHintWindow.Width, FHintWindow.Height);

    case FPosition of
      tpTop: R.Height := R.Height - ASize;

      tpBottom:
      begin
        R.Y := ASize;
        R.Height :=
        R.Height - ASize;
      end;

      tpLeft: R.Width := R.Width - ASize;

      tpRight:
      begin
        R.X    := ASize;
        R.Width:= R.Width - ASize;
      end;
    end;

    Path:= TGPGraphicsPath.Create;
    Path.AddArc(R.X, R.Y, 10, 10, 180, 90);

    if FPosition = tpBottom then
    begin
      Path.AddLine(R.X + (R.Width / 2) - ASize, R.Y, R.X + (R.Width / 2), 0);
      Path.AddLine(R.X + (R.Width / 2), 0, R.X + (R.Width / 2) + ASize, R.Y);
    end;

    Path.AddArc(R.X + R.Width - 10, R.Y, 10, 10, 270, 90);

    if FPosition = tpLeft then
    begin
      Path.AddLine(R.X + R.Width, R.Y + (R.Height / 2) - ASize, R.X + R.Width + ASize, R.Y + (R.Height / 2));
      Path.AddLine(R.X + R.Width + ASize, R.Y + (R.Height / 2), R.X + R.Width, R.Y + (R.Height / 2) + ASize);
    end;

    Path.AddArc(R.X + R.Width - 10, R.Y + R.Height - 10, 10, 10, 0, 90);

    if FPosition = tpTop then
    begin
      Path.AddLine(R.X + (R.Width / 2) + ASize, R.Y + R.Height, R.X + (R.Width / 2), R.Y + R.Height + ASize);
      Path.AddLine(R.X + (R.Width / 2), R.Y + R.Height + ASize, R.X + (R.Width / 2) - ASize, R.Y + R.Height);
    end;

    Path.AddArc(R.X, R.Y + R.Height - 10, 10, 10, 90, 90);

    if FPosition = tpRight then
    begin
      Path.AddLine(R.X, R.Y + (R.Height / 2) + ASize, 0, R.Y + (R.Height / 2));
      Path.AddLine(0, R.Y + (R.Height / 2), R.X, R.Y + (R.Height / 2) - ASize);
    end;

    Path.CloseFigure;

    Brush:= TGPSolidBrush.Create(ColorRefToARGB(ColorToRGB(FBackgroundColor)));
    Graphics.FillPath(Brush, Path);

    GDFontFamily:= TGPFontFamily.Create(FFont.Name);
    TextBrush   := TGPSolidBrush.Create(ColorRefToARGB(ColorToRGB(FTextColor)));

    R.X    := R.X + 10;
    R.Y    := R.Y + 6;
    R.Width:= R.Width - 20;

    RenderStyledText(Graphics, FText, R, GDFontFamily, FFont.Size, TextBrush);

    Path.Free;
    Brush.Free;
    TextBrush.Free;
    GDFontFamily.Free;
  finally
    Graphics.Free;
  end;
end;

procedure TIMTooltip.AnimateStep(Sender: TObject);
begin
  if FAlpha < 255 then
  begin
    FAlpha:= Min(255, FAlpha + 50);
    FHintWindow.AlphaBlendValue:= FAlpha;
  end;

  if (FCurrentPos.X <> FTargetPos.X) or (FCurrentPos.Y <> FTargetPos.Y) then
  begin
    FCurrentPos.X:= FCurrentPos.X + (FTargetPos.X - FCurrentPos.X) div 2;
    FCurrentPos.Y:= FCurrentPos.Y + (FTargetPos.Y - FCurrentPos.Y) div 2;

    if Abs(FCurrentPos.X - FTargetPos.X) < 2 then
      FCurrentPos.X:= FTargetPos.X;

    if Abs(FCurrentPos.Y - FTargetPos.Y) < 2 then
      FCurrentPos.Y:= FTargetPos.Y;

    FHintWindow.SetBounds(FCurrentPos.X, FCurrentPos.Y, FHintWindow.Width, FHintWindow.Height);
  end;

  if (FAlpha = 255) and (FCurrentPos.X = FTargetPos.X) and (FCurrentPos.Y = FTargetPos.Y) then
     FAnimationTimer.Enabled:= False;
end;

procedure TIMTooltip.OnTargetMouseEnter(Sender: TObject);
var
  P: TPoint;
  Size: TSize;
  GDFontFamily: TGPFontFamily;
  ASpace: Integer;
  MonitorRect: TRect;
begin
  FActiveControl:= TControl(Sender);
  FText         := FActiveControl.Hint;

  if FText = '' then Exit;

  ASpace      := 10;
  GDFontFamily:= TGPFontFamily.Create(FFont.Name);
  try
    Size:= CalculateHTMLSize(FText, GDFontFamily, FFont.Size);
  finally
    GDFontFamily.Free;
  end;

  // Define dimensões da janela do Tooltip
  if FPosition in [tpTop, tpBottom] then
    begin
      FHintWindow.Width := Size.cx + 25;
      FHintWindow.Height:= Size.cy + 15 + ASpace;
    end
  else
    begin
      FHintWindow.Width := Size.cx + 25 + ASpace;
      FHintWindow.Height:= Size.cy + 15;
    end;

  // Coordenada global do controle
  P:= FActiveControl.ClientToScreen(Point(0, 0));

  // Cálculo da posição alvo inicial baseado na propriedade Position
  case FPosition of
    tpBottom:
    begin
      FTargetPos.X := P.X + (FActiveControl.Width div 2) - (FHintWindow.Width div 2);
      FTargetPos.Y := P.Y + FActiveControl.Height + 2;
    end;
    tpTop:
    begin
      FTargetPos.X := P.X + (FActiveControl.Width div 2) - (FHintWindow.Width div 2);
      FTargetPos.Y := P.Y - FHintWindow.Height - 2;
    end;
    tpLeft:
    begin
      FTargetPos.X := P.X - FHintWindow.Width - 2;
      FTargetPos.Y := P.Y + (FActiveControl.Height div 2) - (FHintWindow.Height div 2);
    end;
    tpRight:
    begin
      FTargetPos.X := P.X + FActiveControl.Width + 2;
      FTargetPos.Y := P.Y + (FActiveControl.Height div 2) - (FHintWindow.Height div 2);
    end;
  end;

  // Prevenção de Corte (Monitor Aware)
  MonitorRect:= Screen.MonitorFromPoint(P).WorkAreaRect;

  // Ajuste Horizontal
  if FTargetPos.X < MonitorRect.Left then
    FTargetPos.X := MonitorRect.Left + 5
  else if (FTargetPos.X + FHintWindow.Width) > MonitorRect.Right then
    FTargetPos.X:= MonitorRect.Right - FHintWindow.Width - 5;

  // Ajuste Vertical
  if FTargetPos.Y < MonitorRect.Top then
    FTargetPos.Y:= MonitorRect.Top + 5
  else if (FTargetPos.Y + FHintWindow.Height) > MonitorRect.Bottom then
    FTargetPos.Y:= MonitorRect.Bottom - FHintWindow.Height - 5;
  // ----------------------------------------------------

  FCurrentPos:= FTargetPos;

  // Define o ponto de partida da animação (offset)
  case FPosition of
    tpBottom: FCurrentPos.Y := FTargetPos.Y + 15;
    tpTop:    FCurrentPos.Y := FTargetPos.Y - 15;
    tpLeft:   FCurrentPos.X := FTargetPos.X - 15;
    tpRight:  FCurrentPos.X := FTargetPos.X + 15;
  end;

  FAlpha := 0;
  FHintWindow.SetBounds(FCurrentPos.X, FCurrentPos.Y, FHintWindow.Width, FHintWindow.Height);
  FHintWindow.AlphaBlendValue := 0;

  // Garante que o formulário seja exibido sem roubar o foco
  ShowWindow(FHintWindow.Handle, SW_SHOWNOACTIVATE);
  FHintWindow.Visible:= True;

  FAnimationTimer.Enabled:= True;
  FTimerClose.Interval   := FDisplayTime;
  FTimerClose.Enabled    := True;
end;

procedure TIMTooltip.OnTargetMouseLeave(Sender: TObject);
begin
  FAnimationTimer.Enabled:= False;
  FTimerClose.Enabled    := False;
  FHintWindow.Hide;
end;

procedure TIMTooltip.CloseTimerEvent(Sender: TObject);
begin
  FTimerClose.Enabled:= False;
  FHintWindow.Hide;
end;

procedure TIMTooltip.Bind(AControl: TControl; const AText: string);
begin
  if Assigned(AControl) then
  begin
    AControl.Hint    := AText;
    AControl.ShowHint:= False;
    TControlAccessor(AControl).OnMouseEnter:= OnTargetMouseEnter;
    TControlAccessor(AControl).OnMouseLeave:= OnTargetMouseLeave;
    AControl.FreeNotification(Self);
  end;
end;

procedure TIMTooltip.BindHint(AControl: TControl; const AText: string);
begin
  Bind(AControl, AText);
end;

procedure TIMTooltip.Loaded;
begin
  inherited;
  if Assigned(FTargetControl) then
    Bind(FTargetControl, FTargetControl.Hint);
end;

procedure TIMTooltip.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) then
  begin
    if AComponent = FTargetControl then FTargetControl:= nil;
    if AComponent = FActiveControl then FActiveControl:= nil;
  end;
end;

end.
