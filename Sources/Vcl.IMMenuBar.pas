unit Vcl.IMMenuBar;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Vcl.StdCtrls,
  System.Generics.Collections,
  Vcl.Forms,
  Winapi.Messages,
  Winapi.Windows,
  System.UITypes;

type
  TNavbarMenuItem = class;
  TIMMenuBar = class;
  TNavbarSubMenuItem = class;

  TNavbarItemClickEvent = procedure(Sender: TObject; MenuItem: TNavbarMenuItem) of object;
  TNavbarSubItemClickEvent = procedure(Sender: TObject; SubMenuItem: TNavbarSubMenuItem) of object;

  TNavbarSubMenuItem = class(TCollectionItem)
  private
    FCaption: string;
    FTag: Integer;
    FData: Pointer;
    FOnClick: TNavbarSubItemClickEvent;
    FFont: TFont;
    procedure SetFont(const Value: TFont);
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    property Data: Pointer read FData write FData;
  published
    property Caption: string read FCaption write FCaption;
    property Tag: Integer read FTag write FTag;
    property Font: TFont read FFont write SetFont;
    property OnClick: TNavbarSubItemClickEvent read FOnClick write FOnClick;
  end;

  TNavbarSubMenuItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TNavbarSubMenuItem;
    procedure SetItem(Index: Integer; const Value: TNavbarSubMenuItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TNavbarSubMenuItem;
    property Items[Index: Integer]: TNavbarSubMenuItem read GetItem write SetItem; default;
  end;

  TNavbarMenuItem = class(TCollectionItem)
  private
    FCaption: string;
    FSubItems: TNavbarSubMenuItems;
    FTag: Integer;
    FData: Pointer;
    FOnClick: TNotifyEvent;
    procedure SetSubItems(const Value: TNavbarSubMenuItems);
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    property Data: Pointer read FData write FData;
  published
    property Caption: string read FCaption write FCaption;
    property SubItems: TNavbarSubMenuItems read FSubItems write SetSubItems;
    property Tag: Integer read FTag write FTag;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TNavbarMenuItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TNavbarMenuItem;
    procedure SetItem(Index: Integer; const Value: TNavbarMenuItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TNavbarMenuItem;
    property Items[Index: Integer]: TNavbarMenuItem read GetItem write SetItem; default;
  end;

  TIMMenuBar = class(TCustomPanel)
  private
    FItems: TNavbarMenuItems;
    FNavbarColor: TColor;
    FSubmenuColor: TColor;
    FBorderRadius: Integer;
    FOnSubMenuItemClick: TNavbarItemClickEvent;
    FButtons: TList<TPanel>;
    FActiveSubmenu: TPanel;
    FHoverIndex: Integer;
    FCloseTimer: TTimer; // Timer para monitorar a saída do mouse
    FArrowIndicator: Boolean;
    FSubMenuHoverColor: TColor;
    procedure SetItems(const Value: TNavbarMenuItems);
    procedure SetNavbarColor(const Value: TColor);
    procedure SetSubmenuColor(const Value: TColor);
    procedure SetBorderRadius(const Value: Integer);
    procedure BuildNavbar;
    procedure ButtonMouseEnter(Sender: TObject);
    procedure ButtonClick(Sender: TObject);
    procedure SubmenuItemClick(Sender: TObject);
    procedure HideActiveSubmenu;
    procedure OnTimerClose(Sender: TObject);
    procedure SetArrowIndicator(const Value: Boolean);
    procedure SubmenuItemMouseEnter(Sender: TObject);
    procedure SubmenuItemMouseLeave(Sender: TObject);
    procedure SetSubMenuHoverColor(const Value: TColor);
  protected
    procedure Resize; override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Rebuild;
  published
    property Items: TNavbarMenuItems read FItems write SetItems;
    property NavbarColor: TColor read FNavbarColor write SetNavbarColor default $E66030;
    property SubMenuColor: TColor read FSubmenuColor write SetSubmenuColor default $FFEFE6;
    property SubMenuHoverColor: TColor read FSubMenuHoverColor write SetSubMenuHoverColor default $00F5F5F5;
    property BorderRadius: Integer read FBorderRadius write SetBorderRadius default 0;
    property OnSubMenuItemClick: TNavbarItemClickEvent read FOnSubMenuItemClick write FOnSubMenuItemClick;
    property Align;
    property Caption;
    property Font;
    property ParentFont;
    property ArrowIndicator: Boolean read FArrowIndicator write SetArrowIndicator default False;
    property Visible;
  end;

implementation

{ TNavbarSubMenuItems }

function TNavbarSubMenuItems.Add: TNavbarSubMenuItem;
begin
  Result := TNavbarSubMenuItem(inherited Add);
end;

constructor TNavbarSubMenuItems.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TNavbarSubMenuItem);
end;

function TNavbarSubMenuItems.GetItem(Index: Integer): TNavbarSubMenuItem;
begin
  Result := TNavbarSubMenuItem(inherited Items[Index]);
end;

procedure TNavbarSubMenuItems.SetItem(Index: Integer; const Value: TNavbarSubMenuItem);
begin
  inherited Items[Index] := Value;
end;

procedure TNavbarSubMenuItems.Update(Item: TCollectionItem);
begin
  inherited Update(Item);
  if (GetOwner <> nil) and (TNavbarMenuItem(GetOwner).Collection <> nil) then
    TIMMenuBar(TNavbarMenuItems(TNavbarMenuItem(GetOwner).Collection).GetOwner).Rebuild;
end;

{ TNavbarMenuItem }

constructor TNavbarMenuItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FSubItems := TNavbarSubMenuItems.Create(Self);
end;

destructor TNavbarMenuItem.Destroy;
begin
  FSubItems.Free;
  inherited;
end;

procedure TNavbarMenuItem.SetSubItems(const Value: TNavbarSubMenuItems);
begin
  FSubItems.Assign(Value);
end;

{ TNavbarMenuItems }

function TNavbarMenuItems.Add: TNavbarMenuItem;
begin
  Result := TNavbarMenuItem(inherited Add);
end;

constructor TNavbarMenuItems.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TNavbarMenuItem);
end;

function TNavbarMenuItems.GetItem(Index: Integer): TNavbarMenuItem;
begin
  Result := TNavbarMenuItem(inherited Items[Index]);
end;

procedure TNavbarMenuItems.SetItem(Index: Integer; const Value: TNavbarMenuItem);
begin
  inherited Items[Index] := Value;
end;

procedure TNavbarMenuItems.Update(Item: TCollectionItem);
begin
  inherited Update(Item);
  // Toda vez que um item da coleção mudar, reconstrói a barra
  if (GetOwner <> nil) and (GetOwner is TIMMenuBar) then
    TIMMenuBar(GetOwner).Rebuild;
end;

{ TNavbar }

constructor TIMMenuBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems        := TNavbarMenuItems.Create(Self);
  FButtons      := TList<TPanel>.Create;
  FNavbarColor  := $E66030;
  FSubmenuColor := $FFEFE6;
  FSubMenuHoverColor:= $00F5F5F5;
  FBorderRadius := 0;
  FActiveSubmenu:= nil;
  FHoverIndex   := -1;
  FArrowIndicator    := False;
  Self.Align    := AlTop;
  ControlStyle  := ControlStyle - [csSetCaption]; // Impede o Delphi de forçar o Caption original
  ShowCaption   := False;
  FullRepaint   := True;
  DoubleBuffered:= True;

  // Configuração do Timer de monitoramento
  FCloseTimer:= TTimer.Create(Self);
  FCloseTimer.Enabled := False;
  FCloseTimer.Interval:= 500;
  FCloseTimer.OnTimer := OnTimerClose;

  Height    := 50;
  BevelOuter:= bvNone;
  Color     := FNavbarColor;
  ParentBackground:= False;

  Font.Name := 'Segoe UI';
  Font.Size := 11;
  Font.Color:= clWhite;
end;

destructor TIMMenuBar.Destroy;
begin
  FCloseTimer.Enabled := False;
  FButtons.Free;
  FItems.Free;
  inherited;
end;

procedure TIMMenuBar.BuildNavbar;
var
  I, XPos: Integer;
  Btn: TPanel;
  Lbl: TLabel;
  Rgn: HRGN;
  DisplayCaption: string;
  MaxWidth, CurWidth: Integer;
begin
  Self.Caption:= '';

  while ControlCount > 0 do
    Controls[0].Free;

  FButtons.Clear;

  XPos:= 0;

  for I:= 0 to FItems.Count - 1 do
  begin
    MaxWidth  := 130;
    Btn       := TPanel.Create(Self);
    Btn.Parent:= Self;
    Btn.SetSubComponent(True);
    Btn.BevelOuter:= bvNone;
    Btn.Color     := FNavbarColor;
    Btn.ParentBackground:= False;
    Btn.Tag   := I;
    Btn.Cursor:= crHandPoint;
    Btn.OnMouseEnter:= ButtonMouseEnter;
    Btn.OnClick     := ButtonClick;
    DisplayCaption  := FItems[I].Caption;

    if FItems[I].SubItems.Count > 0 then
      if FArrowIndicator then
        DisplayCaption:= DisplayCaption + ' ' + #$25BC // código hexadecimal da seta para baixo
      else
        DisplayCaption:= FItems[I].Caption;

    CurWidth:= Canvas.TextWidth(FItems[i].Caption) + 40;

    if CurWidth > MaxWidth then
      MaxWidth:= CurWidth + 40;

    Btn.SetBounds(XPos, 0, MaxWidth, Height);

    Lbl := TLabel.Create(Btn);
    Lbl.Parent := Btn;
    Lbl.SetSubComponent(True);
    Lbl.Caption:= DisplayCaption;
    Lbl.Font.Assign(Font);
    Lbl.Transparent:= True;
    Lbl.Cursor     := crHandPoint;
    Lbl.Align      := alClient;
    Lbl.Alignment  := taCenter;
    Lbl.Layout     := tlCenter;
    Lbl.Tag        := I;
    Lbl.OnMouseEnter:= ButtonMouseEnter;
    Lbl.OnClick    := ButtonClick;
    FButtons.Add(Btn);
    Inc(XPos, Btn.Width);
  end;

  if (FBorderRadius > 0) and HandleAllocated then
    begin
      Rgn:= CreateRoundRectRgn(0, 0, Width + 1, Height + 1, FBorderRadius, FBorderRadius);
      SetWindowRgn(Handle, Rgn, True);
    end;
end;

procedure TIMMenuBar.ButtonMouseEnter(Sender: TObject);
var
  Btn: TPanel;
  Index, I, MaxWidth, CurWidth: Integer;
  Submenu: TPanel;
  ItemPanel: TPanel;
  ItemLabel: TLabel;
  Rgn: HRGN;
  CurrentSubItem: TNavbarSubMenuItem;
begin
  if Sender is TLabel then
    Index:= TLabel(Sender).Tag
  else if Sender is TPanel then
    Index:= TPanel(Sender).Tag
  else Exit;

  if (Index < 0) or (Index >= FButtons.Count) then
    Exit;

  // Reseta cor do botão anterior
  if (FHoverIndex >= 0) and (FHoverIndex < FButtons.Count) then
    FButtons[FHoverIndex].Color := FNavbarColor;

  FHoverIndex:= Index;
  Btn:= FButtons[Index];
  Btn.Color:= ColorToRGB(FNavbarColor) - $101010;

  // Se trocar de menu principal, fecha o anterior
  if Assigned(FActiveSubmenu) and (FActiveSubmenu.Tag <> Index) then
    HideActiveSubmenu;

  if Assigned(FActiveSubmenu) then Exit;

  if FItems[Index].SubItems.Count > 0 then
  begin
    Submenu:= TPanel.Create(Self);
    Submenu.Parent    := Self.Parent;
    Submenu.Left      := Btn.Left + Self.Left;
    Submenu.Top       := Self.Top + Self.Height;
    Submenu.BevelOuter:= bvNone;
    Submenu.Color     := FSubmenuColor;
    Submenu.Tag       := Index;
    Submenu.ParentBackground:= False;
    Submenu.BringToFront;
    MaxWidth:= 150;

    for I:= 0 to FItems[Index].SubItems.Count - 1 do
    begin
      CurrentSubItem:= FItems[Index].SubItems[I];
      Canvas.Font.Assign(CurrentSubItem.Font);
      CurWidth:= Canvas.TextWidth(FItems[Index].SubItems[I].Caption) + 40;

      if CurWidth > MaxWidth then
        MaxWidth:= CurWidth;
    end;

    Submenu.Width := MaxWidth;
    Submenu.Height:= FItems[Index].SubItems.Count * 35;

    for I := FItems[Index].SubItems.Count - 1 downto 0 do  // Os SubItems estavam aparecendo em ordem inversa, comentado a linha
    //for I := 0 to FItems[Index].SubItems.Count - 1 do
    begin
      CurrentSubItem:= FItems[Index].SubItems[I];
      ItemPanel := TPanel.Create(Submenu);
      ItemPanel.Parent    := Submenu;
      ItemPanel.Align     := alTop;
      ItemPanel.Height    := 35;
      ItemPanel.BevelOuter:= bvNone;
      ItemPanel.Color     := FSubmenuColor;
      ItemPanel.ParentBackground:= False;
      ItemPanel.Cursor := crHandPoint;
      ItemPanel.Tag    := I;
      ItemPanel.OnClick     := SubmenuItemClick;
      ItemPanel.OnMouseEnter:= SubmenuItemMouseEnter;
      ItemPanel.OnMouseLeave:= SubmenuItemMouseLeave;

      ItemLabel:= TLabel.Create(ItemPanel);
      ItemLabel.Parent := ItemPanel;
      ItemLabel.Caption:= FItems[Index].SubItems[I].Caption;
      ItemLabel.Font.Assign(CurrentSubItem.Font);
      ItemLabel.Font.Color := CurrentSubItem.font.Color;
      ItemLabel.Font.Style := CurrentSubItem.Font.Style;
      ItemLabel.Transparent:= True;
      ItemLabel.Align      := alClient;
      ItemLabel.Layout     := tlCenter;
      ItemLabel.AlignWithMargins:= True;
      ItemLabel.Margins.Left:= 15;
      ItemLabel.Tag:= I;
      ItemLabel.OnMouseEnter:= SubmenuItemMouseEnter;
      ItemLabel.OnMouseLeave:= SubmenuItemMouseLeave;
      ItemLabel.OnClick     := SubmenuItemClick;
    end;

    if (FBorderRadius > 0) and Submenu.HandleAllocated then
    begin
      Rgn:= CreateRoundRectRgn(0, 0, Submenu.Width + 1, Submenu.Height + 1, FBorderRadius, FBorderRadius);
      SetWindowRgn(Submenu.Handle, Rgn, True);
    end;

    FActiveSubmenu:= Submenu;
    FCloseTimer.Enabled:= True; // Inicia monitoramento
  end;
end;

procedure TIMMenuBar.OnTimerClose(Sender: TObject);
var
  P: TPoint;
  RectSub, RectNav: TRect;
begin
  P:= Mouse.CursorPos;

  // Define os retângulos de detecção em coordenadas de tela
  RectNav:= Self.ClientRect;
  RectNav.TopLeft    := Self.ClientToScreen(RectNav.TopLeft);
  RectNav.BottomRight:= Self.ClientToScreen(RectNav.BottomRight);

  if Assigned(FActiveSubmenu) then
  begin
    RectSub:= FActiveSubmenu.ClientRect;
    RectSub.TopLeft    := FActiveSubmenu.ClientToScreen(RectSub.TopLeft);
    RectSub.BottomRight:= FActiveSubmenu.ClientToScreen(RectSub.BottomRight);

    // Se saiu de ambos, fecha
    if not PtInRect(RectSub, P) and not PtInRect(RectNav, P) then
    begin
      HideActiveSubmenu;
      if (FHoverIndex >= 0) and (FHoverIndex < FButtons.Count) then
        FButtons[FHoverIndex].Color := FNavbarColor;

      FHoverIndex:= -1;
      FCloseTimer.Enabled:= False;
    end;
  end
  else if not PtInRect(RectNav, P) then
  begin
    if (FHoverIndex >= 0) and (FHoverIndex < FButtons.Count) then
      FButtons[FHoverIndex].Color:= FNavbarColor;

    FHoverIndex:= -1;
    FCloseTimer.Enabled:= False;
  end;
end;

procedure TIMMenuBar.HideActiveSubmenu;
begin
  if Assigned(FActiveSubmenu) then
  begin
    FActiveSubmenu.Visible:= False; // Esconde antes para evitar artefatos
    FActiveSubmenu.Free;
    FActiveSubmenu:= nil;
  end;
end;

procedure TIMMenuBar.Loaded;
begin
  inherited Loaded;
  Rebuild; // Reconstrói após carregar os dados do formulário
end;

procedure TIMMenuBar.SubmenuItemClick(Sender: TObject);
var
  ItemIndex, ParentIndex: Integer;
begin
  if Sender is TLabel then
    ItemIndex:= TLabel(Sender).Tag
  else
    ItemIndex:= TPanel(Sender).Tag;

  ParentIndex:= FHoverIndex;

  if (ParentIndex >= 0) and (ParentIndex < FItems.Count) and
     (ItemIndex >= 0) and
     (ItemIndex < FItems[ParentIndex].SubItems.Count) then
  begin
    if Assigned(FItems[ParentIndex].SubItems[ItemIndex].OnClick) then
      FItems[ParentIndex].SubItems[ItemIndex].OnClick(Self, FItems[ParentIndex].SubItems[ItemIndex]);

    if Assigned(FOnSubMenuItemClick) then
      FOnSubMenuItemClick(Self, FItems[ParentIndex]);

    HideActiveSubmenu;
  end;
end;

procedure TIMMenuBar.SubmenuItemMouseEnter(Sender: TObject);
var
  TargetPanel: TPanel;
begin
  // Identifica o painel, mesmo que o mouse entre pelo Label
  if Sender is TPanel then
    TargetPanel:= TPanel(Sender)
  else if Sender is TLabel then
    TargetPanel:= TPanel(TLabel(Sender).Parent)
  else
    Exit;

  // Aplica a cor de destaque (Hover)
  // Calculamos um tom levemente diferente de FSubmenuColor
  //TargetPanel.Color:= ColorToRGB(FSubmenuColor) - $0A0A0A;
  TargetPanel.Color:= FSubMenuHoverColor;
end;

procedure TIMMenuBar.SubmenuItemMouseLeave(Sender: TObject);
var
  TargetPanel: TPanel;
begin
  if Sender is TPanel then
    TargetPanel:= TPanel(Sender)
  else if Sender is TLabel then
    TargetPanel:= TPanel(TLabel(Sender).Parent)
  else
    Exit;

  TargetPanel.Color:= FSubmenuColor;
end;

procedure TIMMenuBar.ButtonClick(Sender: TObject);
var
  Index: Integer;
begin
  if Sender is TPanel then
    Index:= TPanel(Sender).Tag
  else if Sender is TLabel then
    Index:= TPanel(TLabel(Sender).Parent).Tag
  else Exit;

  if (Index >= 0) and (Index < FItems.Count) then
  begin
    if Assigned(FItems[Index].OnClick) then
      FItems[Index].OnClick(FItems[Index]);

    HideActiveSubmenu;
  end;
end;

procedure TIMMenuBar.Rebuild;
begin
  if csLoading in ComponentState then Exit; // Evita rodar enquanto o form carrega

  BuildNavbar;

  // Força o componente a se redesenhar completamente
  if HandleAllocated then
  begin
    Invalidate; // Marca para repintar
    Update;     // Força a repintura imediata (WinAPI)
  end;
end;

procedure TIMMenuBar.Resize;
begin
  inherited;
  if FButtons.Count > 0 then
    BuildNavbar;
end;

procedure TIMMenuBar.SetItems(const Value: TNavbarMenuItems);
begin
  FItems.Assign(Value);
  Rebuild;
end;

procedure TIMMenuBar.SetNavbarColor(const Value: TColor);
begin
  FNavbarColor:= Value;
  Color       := Value;
  Rebuild;
end;

procedure TIMMenuBar.SetArrowIndicator(const Value: Boolean);
begin
  if FArrowIndicator <> Value then
    FArrowIndicator:= Value;

  BuildNavBar;
end;

procedure TIMMenuBar.SetSubmenuColor(const Value: TColor);
begin
  FSubmenuColor:= Value;
end;

procedure TIMMenuBar.SetSubMenuHoverColor(const Value: TColor);
begin
  if FSubMenuHoverColor <> Value then
    FSubMenuHoverColor:= Value;
end;

procedure TIMMenuBar.SetBorderRadius(const Value: Integer);
begin
  if FBorderRadius <> Value then
    FBorderRadius:= Value;
  BuildNavBar;
end;

{ TNavbarSubMenuItem }

constructor TNavbarSubMenuItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FFont      := TFont.Create;
  FFont.Name := 'Segoe UI';
  FFont.Size := 12;
  FFont.Color:= clBlack;
end;

destructor TNavbarSubMenuItem.Destroy;
begin
  FFont.Free;
  inherited;
end;

procedure TNavbarSubMenuItem.SetFont(const Value: TFont);
begin
  FFont.Assign(Value);
end;

end.
