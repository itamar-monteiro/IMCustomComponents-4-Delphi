unit Vcl.IMEdit;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.Graphics, Winapi.Messages, Winapi.Windows, Vcl.Forms,
  Winapi.GDIPOBJ, Winapi.GDIPAPI;

type
  TIMEdit = class(TCustomControl)
  private
    FEdit: TEdit;
    FLabel: TBoundLabel;
    FBorderColor: TColor;
    FFocusedBorderColor: TColor;
    FBGColor: TColor;
    FFocusedBGColor: TColor;
    FBorderRadius: Integer;
    FCurrentBorderColor: TColor;
    FTimerAnim: TTimer;
    FStep: Integer;
    FIsFocused: Boolean;
    FErrorMode: Boolean;
    FErrorColor: TColor;
    FNumbersOnly: Boolean;
    FTabStop: Boolean;
    FMaxLength: Integer;
    FPasswordChar: Char;
    FReadOnly: Boolean;
    FTextHint: string;
    FCharCase: TEditCharCase;
    FAlignment: TAlignment;
    procedure SetErrorMode(const Value: Boolean);
    procedure SetBorderColor(const Value: TColor);
    procedure SetBGColor(const Value: TColor);
    procedure OnAnimationTimer(Sender: TObject);
    function BlendColor(Col1, Col2: TColor; Steps: Byte): TColor;
    procedure UpdateEditPosition;
    procedure EditEnter(Sender: TObject);
    procedure EditExit(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure SetNumbersOnly(const Value: Boolean);
    procedure setMaxLength(const Value: Integer);
    procedure SetPasswordChar(const Value: Char);
    procedure SetReadOnly(const Value: Boolean);
    procedure SetTabStop(const Value: Boolean);
    procedure SetTextHint(const Value: string);
    procedure SetCharCase(const Value: TEditCharCase);
    procedure SetAlignment(const Value: TAlignment);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property EditControl: TEdit read FEdit;
  published
    property Text;
    property AutoSize;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
    property BorderColor: TColor read FBorderColor write SetBorderColor default $D1D5DB;
    property BorderRadius: Integer read FBorderRadius write FBorderRadius default 8;
    property FocusedBorderColor: TColor read FFocusedBorderColor write FFocusedBorderColor default $3B82F6;
    property BackgroundColor: TColor read FBGColor write SetBGColor default clWhite;
    property FocusedBackgroundColor: TColor read FFocusedBGColor write FFocusedBGColor default clWhite;
    property Font;
    property ParentFont;
    property Enabled;
    property ErrorMode: Boolean read FErrorMode write SetErrorMode default False;
    property ErrorColor: TColor read FErrorColor write FErrorColor default $4242EF; // Tailwind Red-500
    property NumbersOnly: Boolean read FNumbersOnly write SetNumbersOnly default False;
    property TextHint: string read FTextHint write SetTextHint;
    property TabStop: Boolean read FTabStop write SetTabStop default True;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    property PasswordChar: Char read FPasswordChar write SetPasswordChar default #0;
    property MaxLength: Integer read FMaxLength write setMaxLength default 0;
    property CharCase: TEditCharCase read FCharCase write SetCharCase default TEditCharCase.ecNormal;
  end;

implementation

constructor TIMEdit.Create(AOwner: TComponent);
begin
  inherited;
  Width := 135;
  Height:= 35;
  AutoSize:= False;
  FBorderColor       := $D1D5DB;
  FFocusedBorderColor:= $F6823B;
  FBGColor           := clWhite;
  FFocusedBGColor    := clWhite;
  FCurrentBorderColor:= FBorderColor;
  FErrorColor        := $4242EF;
  FBorderRadius      := 8;
  Color              := clWhite;
  FNumbersOnly       := False;
  FTextHint          := '';
  FTabStop           := True;
  FReadOnly          := False;
  FPasswordChar      := #0;
  FMaxLength         := 0;
  FCharCase          := TEditCharCase.ecNormal;
  FAlignment         := TAlignment.taLeftJustify;

  // Criando o Edit interno (Onde o usuário digita)
  FEdit            := TEdit.Create(Self);
  FEdit.Parent     := Self;
  FEdit.BorderStyle:= bsNone;
  FEdit.Color      := clWhite;
  FEdit.NumbersOnly:= FNumbersOnly;
  FEdit.TextHint   := FTextHint;
  FEdit.TabStop    := FTabStop;
  FEdit.ReadOnly   := FReadOnly;
  FEdit.PasswordChar:= FPasswordChar;
  FEdit.MaxLength  := FMaxLength;
  FEdit.CharCase   := FCharCase;
  Fedit.Alignment  := FAlignment;
  FEdit.OnEnter    := EditEnter;
  FEdit.OnExit     := EditExit;
  FEdit.OnChange   := EditChange;

  // Timer de Animação
  FTimerAnim         := TTimer.Create(nil);
  FTimerAnim.Enabled := False;
  FTimerAnim.Interval:= 15;
  FTimerAnim.OnTimer := OnAnimationTimer;

  UpdateEditPosition;
end;

destructor TIMEdit.Destroy;
begin
  FTimerAnim.Free;
  inherited;
end;

procedure TIMEdit.UpdateEditPosition;
begin
  FEdit.Left := 10;
  FEdit.Width:= Width - 20;
  FEdit.Top  := (Height - FEdit.Height+5) div 2;
end;

procedure TIMEdit.Paint;
var
  Graphics: TGPGraphics;
  Pen: TGPPen;
  Brush: TGPSolidBrush;
  Path: TGPGraphicsPath;
  R: Integer;
begin
  Graphics := TGPGraphics.Create(Canvas.Handle);
  Graphics.SetSmoothingMode(SmoothingModeAntiAlias);

  R := FBorderRadius;
  Path := TGPGraphicsPath.Create;

  // Desenho da borda arredondada
  Path.AddArc(0, 0, R, R, 180, 90);
  Path.AddArc(Width - R - 1, 0, R, R, 270, 90);
  Path.AddArc(Width - R - 1, Height - R - 1, R, R, 0, 90);
  Path.AddArc(0, Height - R - 1, R, R, 90, 90);
  Path.CloseFigure;

  // Preenchimento do fundo
  Brush:= TGPSolidBrush.Create(ColorRefToARGB(ColorToRGB(Color)));
  Graphics.FillPath(Brush, Path);

  // Desenho da borda com a cor da animação
  Pen:= TGPPen.Create(ColorRefToARGB(ColorToRGB(FCurrentBorderColor)), 1.5);
  Graphics.DrawPath(Pen, Path);

  Path.Free;
  Brush.Free;
  Pen.Free;
  Graphics.Free;
end;

procedure TIMEdit.EditEnter(Sender: TObject);
begin
  FStep := 0;
  FTimerAnim.Enabled := True;
  Color := FFocusedBGColor;
  FEdit.Color := FFocusedBGColor;
end;

procedure TIMEdit.EditExit(Sender: TObject);
begin
  FStep := 0;
  FTimerAnim.Enabled := True;
  Color := FBGColor;
  FEdit.Color := FBGColor;
end;

procedure TIMEdit.EditChange(Sender: TObject);
begin
  Self.Text := FEdit.Text;
end;

procedure TIMEdit.CMTextChanged(var Message: TMessage);
begin
  FEdit.Text := Self.Text;
end;

procedure TIMEdit.Resize;
begin
  inherited;
  UpdateEditPosition;
end;

function TIMEdit.BlendColor(Col1, Col2: TColor; Steps: Byte): TColor;
var R1, G1, B1, R2, G2, B2: Byte;
begin
  Col1 := ColorToRGB(Col1); Col2 := ColorToRGB(Col2);
  R1 := GetRValue(Col1); G1 := GetGValue(Col1); B1 := GetBValue(Col1);
  R2 := GetRValue(Col2); G2 := GetGValue(Col2); B2 := GetBValue(Col2);
  Result:= RGB(R1 + (R2 - R1) * Steps div 10, G1 + (G2 - G1) * Steps div 10, B1 + (B2 - B1) * Steps div 10);
end;

procedure TIMEdit.OnAnimationTimer(Sender: TObject);
begin
  Inc(FStep);
  if FEdit.Focused then
    FCurrentBorderColor:= BlendColor(FBorderColor, FFocusedBorderColor, FStep)
  else
    FCurrentBorderColor:= BlendColor(FFocusedBorderColor, FBorderColor, FStep);

  if FStep >= 10 then
    FTimerAnim.Enabled:= False;
  Invalidate;
end;

procedure TIMEdit.SetBorderColor(const Value: TColor);
begin
  FBorderColor:= Value;
  FCurrentBorderColor:= Value;
  Invalidate;
end;

procedure TIMEdit.SetCharCase(const Value: TEditCharCase);
begin
  if FCharCase <> Value then
  begin
    FCharCase:= Value;
    FEdit.CharCase:= FCharCase;
    Invalidate;
  end;
end;

procedure TIMEdit.SetErrorMode(const Value: Boolean);
begin
  if FErrorMode <> Value then
  begin
    FErrorMode:= Value;
    if FErrorMode then
      FCurrentBorderColor:= FErrorColor
    else
      FCurrentBorderColor:= FBorderColor;
    Invalidate;
  end;
end;

procedure TIMEdit.setMaxLength(const Value: Integer);
begin
  if FMaxLength <> Value then
  begin
    FMaxLength:= Value;
    FEdit.MaxLength:= FMaxLength;
    Invalidate;
  end;
end;

procedure TIMEdit.SetNumbersOnly(const Value: Boolean);
begin
  if FNumbersOnly <> Value then
  begin
    FNumbersOnly:= Value;
    FEdit.NumbersOnly:= FNumbersOnly;
    Invalidate;
  end;
end;

procedure TIMEdit.SetPasswordChar(const Value: Char);
begin
  if FPasswordChar <> Value then
  begin
    FPasswordChar:= Value;
    FEdit.PasswordChar:= FPasswordChar;
    Invalidate;
  end;
end;

procedure TIMEdit.SetReadOnly(const Value: Boolean);
begin
  if FReadOnly <> Value then
  begin
    FReadOnly:= Value;
    FEdit.ReadOnly:= FReadOnly;
    Invalidate;
  end;
end;

procedure TIMEdit.SetTabStop(const Value: Boolean);
begin
  if FTabStop <> Value then
  begin
    FTabStop := Value;
    FEdit.TabStop:= Value;
  end;
end;

procedure TIMEdit.SetTextHint(const Value: string);
begin
  if FTextHint <> Value then
  begin
    FTextHint:= Value;
    FEdit.TextHint:= FTextHint;
    Invalidate;
  end;
end;

procedure TIMEdit.SetAlignment(const Value: TAlignment);
begin
  if FAlignment <> Value then
  begin
    FAlignment:= Value;
    FEdit.Alignment:= FAlignment;
    Fedit.Invalidate;
  end;
end;

procedure TIMEdit.SetBGColor(const Value: TColor);
begin
  FBGColor   := Value;
  Color      := Value;
  FEdit.Color:= Value;
end;

procedure TIMEdit.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  FEdit.Enabled:= Enabled;
  Invalidate;
end;

end.
