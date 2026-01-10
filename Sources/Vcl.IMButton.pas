unit Vcl.IMButton;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.ActiveX,
  System.Math,
  System.UIConsts,
  System.ImageList,
  Vcl.ImgList,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ;

type
  TGlyphPosition = (gpLeft, gpRight);

  TIMButton = class(TCustomControl)
  private
    FBorderRadius: Integer;
    FBackColor: TColor;
    FHoverColor: TColor;
    FBorderColor: TColor;
    FOutlineColor: TColor;
    FOutlineWidth: Integer;
    FOutline: Boolean;
    FGlyph: TPicture;
    FOutlineFont: TFont;
    FGlyphPosition: TGlyphPosition;
    FIsHovered: Boolean;
    FIsPressed: Boolean;
    FScaleFactor: Single;
    FTimer: TTimer;
    FFocusColor: TColor;
    FFocusWidth: Integer;
    FImages: TCustomImageList;
    FImageIndex: Integer;
    FSpacing: Integer;
    procedure SetBorderRadius(const Value: Integer);
    procedure SetBackColor(const Value: TColor);
    procedure SetGlyph(const Value: TPicture);
    procedure SetOutline(const Value: Boolean);
    procedure SetOutlineFont(const Value: TFont);
    procedure SetGlyphPosition(const Value: TGlyphPosition);
    procedure OnTimerTick(Sender: TObject);
    procedure SetImageIndex(const Value: Integer);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetSpacing(const Value: Integer);

    // Mensagens de Mouse e Foco
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure WMLButtonDown(var Message: TWMLButtonDown); message WM_LBUTTONDOWN;
    procedure WMLButtonUp(var Message: TWMLButtonUp); message WM_LBUTTONUP;
    procedure WMKeyDown(var Message: TWMKeyDown); message WM_KEYDOWN;
    procedure WMKeyUp(var Message: TWMKeyUp); message WM_KEYUP;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
  protected
    procedure Paint; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function ColorToGDIColor(AColor: TColor; Alpha: Byte = 255): Cardinal;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property BorderRadius: Integer read FBorderRadius write SetBorderRadius default 8;
    property BackColor: TColor read FBackColor write SetBackColor default $00EA533E;
    property HoverColor: TColor read FHoverColor write FHoverColor default $00F59E0B;
    property BorderColor: TColor read FBorderColor write FBorderColor default clNone;
    property Outline: Boolean read FOutline write SetOutline default False;
    property OutlineColor: TColor read FOutlineColor write FOutlineColor default $00EF7B3B;
    property OutlineWidth: Integer read FOutlineWidth write FOutlineWidth default 2;
    property OutlineFont: TFont read FOutlineFont write SetOutlineFont;
    property Glyph: TPicture read FGlyph write SetGlyph;
    property GlyphPosition: TGlyphPosition read FGlyphPosition write SetGlyphPosition default gpLeft;
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
    property Spacing: Integer read FSpacing write SetSpacing default 4;
    property Caption;
    property Hint;
    property ShowHint;
    property Font;
    property OnClick;
    property Enabled;
    property TabStop default True;
    property TabOrder;
  end;

implementation

{ TIMButton }

constructor TIMButton.Create(AOwner: TComponent);
begin
  inherited;
  Width         := 150;
  Height        := 50;
  FBorderRadius := 8;
  FBackColor    := $00EA533E;
  FHoverColor   := $00F59E0B;
  Font.Color    := $00F0F0F0;
  FOutline      := False;
  FOutlineWidth := 2;
  FScaleFactor  := 1.0;
  FGlyphPosition:= gpLeft;
  FGlyph        := TPicture.Create;
  FOutlineFont  := TFont.Create;
  FSpacing      := 4;
  FImageIndex   := -1;

  FTimer:= TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval:= 15;
  FTimer.OnTimer := OnTimerTick;

  TabStop := True;
  DoubleBuffered:= True;
end;

destructor TIMButton.Destroy;
begin
  FGlyph.Free;
  FOutlineFont.Free;
  inherited;
end;

procedure TIMButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);

  if (Operation = opRemove) and (AComponent = FImages) then
     Images:= nil;
end;

function TIMButton.ColorToGDIColor(AColor: TColor; Alpha: Byte): Cardinal;
var
  rgb: LongInt;
begin
  rgb   := ColorToRGB(AColor);
  Result:= Winapi.GDIPAPI.MakeColor(Alpha, GetRValue(rgb), GetGValue(rgb), GetBValue(rgb));
end;

procedure TIMButton.Paint;
var
  GPGraphic: TGPGraphics;
  Brush: TGPSolidBrush;
  Pen, FocusPen: TGPPen;
  Path, FocusPath: TGPGraphicsPath;
  Rect, FocusRect: TGPREctF;
  GPImage: TGPImage;
  ImgW, ImgH, TextW, TotalW: Integer;
  PosX, PosY, GlyphX: Single;
  R: TRect;
  DrawBackColor: TColor;
  LStream: TMemoryStream;
  OpacityAlpha: Byte;
  ColorMatrix: TColorMatrix;
  ImageAttributes: TGPImageAttributes;
begin
  // Define a opacidade baseada no estado Enabled
  OpacityAlpha:= IfThen(Enabled, 255, 128); // 128 = 50% de opacidade

  GPGraphic:= TGPGraphics.Create(Canvas.Handle);
  try
    GPGraphic.SetSmoothingMode(SmoothingModeAntiAlias);
    GPGraphic.SetInterpolationMode(InterpolationModeHighQualityBicubic);

    Rect.Width := (Width - 12) * FScaleFactor;
    Rect.Height:= (Height - 12) * FScaleFactor;
    Rect.X     := (Width - Rect.Width) / 2;
    Rect.Y     := (Height - Rect.Height) / 2;

    Path:= TGPGraphicsPath.Create;
    try
      Path.AddArc(Rect.X, Rect.Y, FBorderRadius*2, FBorderRadius*2, 180, 90);
      Path.AddArc(Rect.X + Rect.Width - (FBorderRadius*2), Rect.Y, FBorderRadius*2, FBorderRadius*2, 270, 90);
      Path.AddArc(Rect.X + Rect.Width - (FBorderRadius*2), Rect.Y + Rect.Height - (FBorderRadius*2), FBorderRadius*2, FBorderRadius*2, 0, 90);
      Path.AddArc(Rect.X, Rect.Y + Rect.Height - (FBorderRadius*2), FBorderRadius*2, FBorderRadius*2, 90, 90);
      Path.CloseFigure;

      // Fundo / Outline com opacidade aplicada
      if FOutline and (not FIsHovered) then
        begin
          Pen:= TGPPen.Create(ColorToGDIColor(FOutlineColor, OpacityAlpha), FOutlineWidth);
          GPGraphic.DrawPath(Pen, Path);
          Pen.Free;
          Canvas.Font.Assign(FOutlineFont);
        end
      else
        begin
          DrawBackColor:= IfThen(FIsHovered and Enabled, FHoverColor, FBackColor);
          Brush        := TGPSolidBrush.Create(ColorToGDIColor(DrawBackColor, OpacityAlpha));
          GPGraphic.FillPath(Brush, Path);
          Brush.Free;
          Canvas.Font.Assign(Self.Font);
        end;

      // Focus ring (apenas se Enabled)
      if Focused and Enabled then
      begin
        FFocusWidth:= 2;
        FFocusColor:= FBackColor;
        FocusPath  := TGPGraphicsPath.Create;
        try
          FocusRect:= Rect;
          FocusRect.X     := FocusRect.X - 2;
          FocusRect.Y     := FocusRect.Y - 2;
          FocusRect.Width := FocusRect.Width + 4;
          FocusRect.Height:= FocusRect.Height + 4;

          FocusPath.AddArc(FocusRect.X, FocusRect.Y, FBorderRadius*2, FBorderRadius*2, 180, 90);
          FocusPath.AddArc(FocusRect.X + FocusRect.Width - (FBorderRadius*2), FocusRect.Y, FBorderRadius*2, FBorderRadius*2, 270, 90);
          FocusPath.AddArc(FocusRect.X + FocusRect.Width - (FBorderRadius*2), FocusRect.Y + FocusRect.Height - (FBorderRadius*2), FBorderRadius*2, FBorderRadius*2, 0, 90);
          FocusPath.AddArc(FocusRect.X, FocusRect.Y + FocusRect.Height - (FBorderRadius*2), FBorderRadius*2, FBorderRadius*2, 90, 90);
          FocusPath.CloseFigure;

          FocusPen:= TGPPen.Create(ColorToGDIColor(FFocusColor, 150), FFocusWidth);
          GPGraphic.DrawPath(FocusPen, FocusPath);
          FocusPen.Free;
        finally
          FocusPath.Free;
        end;
      end;

      // Cálculo de imagem
      ImgW   := 0;
      ImgH   := 0;
      GPImage:= nil;

      if (FGlyph.Graphic <> nil) and (not FGlyph.Graphic.Empty) then
      begin
        LStream:= TMemoryStream.Create;
        try
          FGlyph.Graphic.SaveToStream(LStream);
          LStream.Position:= 0;
          GPImage:= TGPImage.Create(TStreamAdapter.Create(LStream) as IStream);
          ImgW   := GPImage.GetWidth;
          ImgH   := GPImage.GetHeight;
        finally
          LStream.Free;
        end;
      end;

      // Se não houver Glyph, usa ImageList
      if (GPImage = nil) and (FImages <> nil) and (FImageIndex >= 0) and (FImageIndex < FImages.Count) then
      begin
        ImgW:= FImages.Width;
        ImgH:= FImages.Height;
      end;

      TextW := Canvas.TextWidth(Caption);
      TotalW:= ImgW + TextW;

      if (ImgW > 0) and (TextW > 0) then
        TotalW:= TotalW + FSpacing;

      PosX:= Rect.X + (Rect.Width - TotalW) / 2;
      PosY:= Rect.Y + (Rect.Height - ImgH) / 2;

      // Renderização de imagens
      if (FImages <> nil) and (FImageIndex >= 0) and (FImageIndex < FImages.Count) then
        begin
          if FGlyphPosition = gpLeft then
            begin
              GlyphX:= PosX;
              PosX  := PosX + FImages.Width + FSpacing;
            end
          else
            begin
              GlyphX:= PosX + TextW + FSpacing;
            end;

          // ImageList já trata automaticamente o estado Enabled
          FImages.Draw(Canvas, Round(GlyphX), Round(PosY), FImageIndex, Enabled);
        end
      else if Assigned(GPImage) then
        begin
          if FGlyphPosition = gpLeft then
            begin
              GlyphX:= PosX;
              PosX  := PosX + ImgW + FSpacing;
            end
          else
            begin
              GlyphX:= PosX + TextW + FSpacing;
            end;

          // Aplica opacidade na imagem Glyph quando desabilitado
          if not Enabled then
            begin
              ImageAttributes := TGPImageAttributes.Create;
              try
                // Configura a matriz de cores para 50% de opacidade
                FillChar(ColorMatrix, SizeOf(ColorMatrix), 0);
                ColorMatrix[0, 0] := 1.0;
                ColorMatrix[1, 1] := 1.0;
                ColorMatrix[2, 2] := 1.0;
                ColorMatrix[3, 3] := 0.5; // 50% de opacidade
                ColorMatrix[4, 4] := 1.0;

                ImageAttributes.SetColorMatrix(ColorMatrix, ColorMatrixFlagsDefault, ColorAdjustTypeBitmap);
                GPGraphic.DrawImage(GPImage, MakeRect(GlyphX, PosY, ImgW, ImgH), 0, 0, ImgW, ImgH, UnitPixel, ImageAttributes);
              finally
                ImageAttributes.Free;
              end;
            end
          else
            GPGraphic.DrawImage(GPImage, GlyphX, PosY, ImgW, ImgH);

          GPImage.Free;
        end;

      // Desenha o texto com opacidade aplicada
      R.Left   := Round(PosX);
      R.Top    := Round(Rect.Y);
      R.Right  := Round(R.Left + TextW + 5);
      R.Bottom := Round(Rect.Y + Rect.Height);
      Canvas.Brush.Style:= bsClear;

      // Aplica opacidade no texto através da cor da fonte
      if not Enabled then
      begin
        // Mistura a cor da fonte com o fundo para simular 50% de opacidade
        Canvas.Font.Color := RGB(
          (GetRValue(ColorToRGB(Canvas.Font.Color)) + GetRValue(ColorToRGB(Color))) div 2,
          (GetGValue(ColorToRGB(Canvas.Font.Color)) + GetGValue(ColorToRGB(Color))) div 2,
          (GetBValue(ColorToRGB(Canvas.Font.Color)) + GetBValue(ColorToRGB(Color))) div 2
        );
      end;

      DrawText(Canvas.Handle, PChar(Caption), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
    finally
      Path.Free;
    end;
  finally
    GPGraphic.Free;
  end;
end;

procedure TIMButton.SetBackColor(const Value: TColor);
begin
  if FBackColor <> Value then
  begin
    FBackColor:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.SetBorderRadius(const Value: Integer);
begin
  if FBorderRadius <> Value then
  begin
    FBorderRadius:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.SetGlyph(const Value: TPicture);
begin
  FGlyph.Assign(Value);
  Invalidate;
end;

procedure TIMButton.SetGlyphPosition(const Value: TGlyphPosition);
begin
  if FGlyphPosition <> Value then
  begin
    FGlyphPosition:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.SetImageIndex(const Value: Integer);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.SetImages(const Value: TCustomImageList);
begin
  if FImages <> Value then
  begin
    FImages:= Value;
    if FImages <> nil then
      FImages.FreeNotification(Self);
    Invalidate;
  end;
end;

procedure TIMButton.SetOutline(const Value: Boolean);
begin
  if FOutline <> Value then
  begin
    FOutline:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.SetOutlineFont(const Value: TFont);
begin
  FOutlineFont.Assign(Value);
  Invalidate;
end;

procedure TIMButton.SetSpacing(const Value: Integer);
begin
  if FSpacing <> Value then
  begin
    FSpacing:= Value;
    Invalidate;
  end;
end;

procedure TIMButton.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  Invalidate;
end;

procedure TIMButton.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  Invalidate;
end;

procedure TIMButton.WMKeyDown(var Message: TWMKeyDown);
begin
  if Enabled and ((Message.CharCode = VK_SPACE) or (Message.CharCode = VK_RETURN)) then
  begin
    FIsPressed := True;
    FScaleFactor := 0.98;
    Invalidate;
  end;
  inherited;
end;

procedure TIMButton.WMKeyUp(var Message: TWMKeyUp);
begin
  if FIsPressed and Enabled then
  begin
    FIsPressed  := False;
    FScaleFactor:= 1.0;
    Invalidate;
    Click;
  end;
  inherited;
end;

procedure TIMButton.WMLButtonDown(var Message: TWMLButtonDown);
begin
  if Enabled then
  begin
    if CanFocus then
      SetFocus;

    FIsPressed  := True;
    FScaleFactor:= 0.98;
    Invalidate;
  end;
  inherited;
end;

procedure TIMButton.WMLButtonUp(var Message: TWMLButtonUp);
begin
  if Enabled then
  begin
    FIsPressed  := False;
    FScaleFactor:= IfThen(FIsHovered, 1.05, 1.0);
    Invalidate;
  end;
  inherited;
end;

procedure TIMButton.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  FIsHovered  := False;
  FIsPressed  := False;
  FScaleFactor:= 1.0;
  Invalidate;
end;

procedure TIMButton.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  if Enabled then
  begin
    FIsHovered    := True;
    FTimer.Enabled:= True;
  end;
end;

procedure TIMButton.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FIsHovered    := False;
  FTimer.Enabled:= True;
end;

procedure TIMButton.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TIMButton.OnTimerTick(Sender: TObject);
begin
  if not Enabled then
  begin
    FTimer.Enabled := False;
    Exit;
  end;

  if FIsHovered then
    begin
      if FScaleFactor < 1.05 then
        FScaleFactor:= FScaleFactor + 0.012
      else
        begin
          FScaleFactor  := 1.05;
          FTimer.Enabled:= False;
        end;
    end
  else
    begin
      if FScaleFactor > 1.0 then
        FScaleFactor:= FScaleFactor - 0.012
      else
        begin
          FScaleFactor:= 1.0;
          FTimer.Enabled:= False;
        end;
    end;

  Invalidate;
end;

end.
