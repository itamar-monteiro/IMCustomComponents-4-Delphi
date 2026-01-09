unit Vcl.IMDBGrid;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Grids,
  Vcl.DBGrids,
  Vcl.Graphics,
  Winapi.Windows,
  Data.DB,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.Dialogs,
  Winapi.Messages;

type
  TSortOrder = (soNone, soAscending, soDescending);

  TInternalGrid = class(TDBGrid)
  private
    FHotRowIndex: Integer;
    FRowHeight: Integer;
    FTitleHeight: Integer;
    FSortColumn: Integer;
    FSortOrder: TSortOrder;
    procedure WMMouseMove(var Msg: TWMMouseMove); message WM_MOUSEMOVE;
    procedure WMMouseLeave(var Msg: TMessage); message WM_MOUSELEAVE;
    procedure SetRowHeight(const Value: Integer);
    procedure SetTitleHeight(const Value: Integer);
  protected
    procedure DrawColumnCell(const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState); override;
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
    procedure LayoutChanged; override;
    procedure TitleClick(Column: TColumn); override;
  public
    constructor Create(AOwner: TComponent); override;
    property RowHeight: Integer read FRowHeight write SetRowHeight;
    property TitleHeight: Integer read FTitleHeight write SetTitleHeight;
    property SortColumn: Integer read FSortColumn write FSortColumn;
    property SortOrder: TSortOrder read FSortOrder write FSortOrder;
    procedure CellClick(Column: TColumn); override;
    procedure ColEnter; override;
    procedure ColExit; override;
    procedure DblClick; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  end;

  { Classe de Link para monitorar o DataSet }
  TGridDataLink = class(TDataLink)
  private
    FOnUpdate: TNotifyEvent;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
  public
    property OnUpdate: TNotifyEvent read FOnUpdate write FOnUpdate;
  end;

  TIMDBGrid = class(TCustomControl)
  private
    FHeaderPanel: TPanel;
    FGrid: TInternalGrid;
    FTitleLabel: TLabel;
    FSubTitleLabel: TLabel;
    FSearchEdit: TEdit;
    FSearchContainer: TPanel;
    FShapeBusca: TShape;
    FHeaderVisible: Boolean;
    FDataLink: TGridDataLink;
    FOnTitleClick: TDBGridClickEvent;
    FOnSearchChange: TNotifyEvent;
    FLupa: TPaintBox;
    FHeaderHeight: Integer;
    FHeaderColor: TColor;
    FIconColor: TColor;
    FBorderColor: TColor;
    FSearchBackColor: TColor;
    FFont: TFont;
    FHeaderFont: TFont;
    FHeaderCaption: string;
    FSubTitleFont: TFont;
    FBadgeColumn: Integer;
    FBadgeColor: TColor;
    FBadgeFont: TFont;
    FStripedColor: TColor;
    FSelectedColor: TColor;
    FOnDrawColumnCell: TDrawColumnCellEvent;
    FOnColEnter: TNotifyEvent;
    FOnColExit: TNotifyEvent;
    FOnKeyDown: TKeyEvent;
    FOnDblClick: TNotifyEvent;
    FOnCellClick: TDBGridClickEvent;
    FOnMouseDown: TMouseEvent;
    FOnClick: TNotifyEvent;
    procedure SetShowHeader(const Value: Boolean);
    procedure SetDataSource(const Value: TDataSource);
    function GetDataSource: TDataSource;
    procedure UpdateRegistryCount(Sender: TObject);
    procedure DoSearchChange(Sender: TObject);
    function GetRowHeight: Integer;
    function GetTitleHeight: Integer;
    procedure SetRowHeight(const Value: Integer);
    procedure SetTitleHeight(const Value: Integer);
    procedure UpdateSearchFieldsPosition;
    procedure DrawLupa(Sender: TObject);
    procedure SetHeaderHeight(const Value: Integer);
    procedure SetHeaderColor(const Value: TColor);
    procedure SetSearchBackColor(const Value: TColor);
    procedure SetSearchBorderColor(const Value: TColor);
    procedure SetSearchIconColor(const Value: TColor);
    procedure SetHeaderCaption(const Value: string);
    procedure SetHeaderFont(const Value: TFont);
    procedure HeaderFontChanged(Sender: TObject);
    procedure SetSubTitleFont(const Value: TFont);
    procedure SubTitleFontChanged(Sender: TObject);
    procedure SetBadgeColumn(const Value: Integer);
    procedure SetBadgeColor(const Value: TColor);
    procedure SetBadgeFont(const Value: TFont);
    procedure BadgeFontChanged(Sender: TObject);
    procedure SetStripedColor(const Value: TColor);
    procedure SetSelectedColor(const Value: TColor);
    procedure GridClick(Sender: TObject);
    procedure GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    function GetOptions: TDBGridOptions;
    procedure SetOptions(const Value: TDBGridOptions);
    function GetColumns: TDBGridColumns;
    procedure SetColumns(const Value: TDBGridColumns);
    function GetSortColumn: Integer;
    function GetSortOrder: TSortOrder;
    procedure SetSortColumn(const Value: Integer);
    procedure SetSortOrder(const Value: TSortOrder);
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    //property Grid: TInternalGrid read FGrid write FGrid;
  published
    property Anchors;
    property Align;
    property BadgeColumn: Integer read FBadgeColumn write SetBadgeColumn default 0;
    property BadgeColor: TColor read FBadgeColor write SetBadgeColor default $00FCE9D1;
    property BadgeFont: TFont read FBadgeFont write SetBadgeFont;
    property Columns: TDBGridColumns read GetColumns write SetColumns stored False;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property HeaderCaption: string read FHeaderCaption write SetHeaderCaption;
    property HeaderFont: TFont read FHeaderFont write SetHeaderFont;
    property HeaderColor: TColor read FHeaderColor write SetHeaderColor default $00EC6D37;
    property HeaderVisible: Boolean read FHeaderVisible write SetShowHeader default True;
    property HeaderHeight: Integer read FHeaderHeight write SetHeaderHeight default 80;
    property RowHeight: Integer read GetRowHeight write SetRowHeight default 45;
    property TitleHeight: Integer read GetTitleHeight write SetTitleHeight default 35;
    property OnTitleClick: TDBGridClickEvent read FOnTitleClick write FOnTitleClick;
    property OnSearchChange: TNotifyEvent read FOnSearchChange write FOnSearchChange;
    property SearchEdit: TEdit read FSearchEdit;
    property SearchBackColor: TColor read FSearchBackColor write SetSearchBackColor default $00F9F2EE;
    property SearchBorderColor: TColor read FBorderColor write SetSearchBorderColor default $00E1E1E1;
    property SearchIconColor: TColor read FIconColor write SetSearchIconColor default $00333333;
    property SearchFont: TFont read FFont write FFont;
    property SelectedColor: TColor read FSelectedColor write SetSelectedColor default $00FCE9D1;
    property SubTitleFont: TFont read FSubTitleFont write SetSubTitleFont;
    property StripedColor: TColor read FStripedColor write SetStripedColor default $00F0F0F0;
    property SortColumn: Integer read GetSortColumn write SetSortColumn;
    property SortOrder: TSortOrder read GetSortOrder write SetSortOrder;
    property Visible;
    property Options: TDBGridOptions read GetOptions write SetOptions default
      [dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgConfirmDelete, dgCancelOnExit, dgRowSelect];
    property OnDrawColumnCell: TDrawColumnCellEvent read FOnDrawColumnCell write FOnDrawColumnCell;
    property OnCellClick: TDBGridClickEvent read FOnCellClick write FOnCellClick;
    property OnColEnter: TNotifyEvent read FOnColEnter write FOnColEnter;
    property OnColExit: TNotifyEvent read FOnColExit write FOnColExit;
    property OnDblClick: TNotifyEvent read FOnDblClick write FOnDblClick;
    property OnKeyDown: TKeyEvent read FOnKeyDown write FOnKeyDown;
    property OnMouseDown: TMouseEvent read FOnMouseDown write FOnMouseDown;
  end;

implementation

{ TGridDataLink }

procedure TGridDataLink.ActiveChanged;
begin
  if Assigned(FOnUpdate) then
    FOnUpdate(Self);
end;

procedure TGridDataLink.DataSetChanged;
begin
  if Assigned(FOnUpdate) then
    FOnUpdate(Self);
end;

{ TInternalGrid }

procedure TInternalGrid.CellClick(Column: TColumn);
begin
  inherited;
  if (Owner is TIMDBGrid) and Assigned(TIMDBGrid(Owner).OnCellClick) then
    TIMDBGrid(Owner).OnCellClick(Column);
end;

procedure TInternalGrid.ColEnter;
begin
  inherited;
  if (Owner is TIMDBGrid) and Assigned(TIMDBGrid(Owner).OnColEnter) then
    TIMDBGrid(Owner).OnColEnter(Self);
end;

procedure TInternalGrid.ColExit;
begin
  inherited;
  if (Owner is TIMDBGrid) and Assigned(TIMDBGrid(Owner).OnColExit) then
    TIMDBGrid(Owner).OnColExit(Self);
end;

constructor TInternalGrid.Create(AOwner: TComponent);
begin
  inherited;
  SetSubComponent(True); // Indica que ele faz parte do componente pai
  Name:= 'InternalGrid';
  FHotRowIndex       := -1;
  FRowHeight         := 35;
  FTitleHeight       := 40;
  Self.BorderStyle:= bsNone;
  Self.Options       := [dgTitles, dgColumnResize, dgTabs, dgRowSelect, dgConfirmDelete, dgCancelOnExit];
  Self.TitleFont.Name:= 'Segoe UI';
  Self.Font.Name     := 'Segoe UI';
end;

procedure TInternalGrid.DblClick;
begin
  inherited;
  if (Owner is TIMDBGrid) and Assigned(TIMDBGrid(Owner).OnDblClick) then
    TIMDBGrid(Owner).OnDblClick(Self);
end;

procedure TInternalGrid.DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState);
var
  TextFlags: Cardinal;
  Col: TColumn;
  P: array[0..2] of TPoint; // Para desenhar o triângulo (seta)
  ArrowX, ArrowY: Integer;
  ArrowW, ArrowH, MeioX: Integer;
begin
  if (ARow = 0) and (dgTitles in Options) and (ACol >= 0) and (ACol < Columns.Count) then
    begin
      Col:= Columns[ACol];
      Canvas.Brush.Color:= clWhite;
      Canvas.FillRect(ARect);

      Canvas.Font.Assign(Col.Title.Font);

      // LER O ALINHAMENTO DA COLUNA
      TextFlags:= DT_SINGLELINE or DT_VCENTER;
      case Col.Title.Alignment of
        taLeftJustify:  TextFlags:= TextFlags or DT_LEFT;
        taRightJustify: TextFlags:= TextFlags or DT_RIGHT;
        taCenter:       TextFlags:= TextFlags or DT_CENTER;
      end;

      InflateRect(ARect, -8, 0);
      DrawText(Canvas.Handle, PChar(Col.Title.Caption), -1, ARect, TextFlags);

      // --- DESENHO DA SETA ESTILIZADA (LINHA + PONTA) ---
      if (ACol = FSortColumn) and (FSortOrder <> soNone) then
      begin
        Canvas.Pen.Color  := $00EE823B;
        Canvas.Pen.Width  := 2;        // Espessura da haste da seta
        Canvas.Brush.Color:= $00EE823B;
        Canvas.Brush.Style:= bsSolid;

        ArrowW:= 12; // Largura total da ponta
        ArrowH:= 14; // Altura total do ícone

        // Posicionamento
        ArrowX:= ARect.Right - ArrowW - 4;
        ArrowY:= ARect.Top + (ARect.Height div 2) - (ArrowH div 2);
        MeioX := ArrowX + (ArrowW div 2);

        if FSortOrder = soAscending then
          begin
            // --- SETA PARA CIMA ---
            Canvas.MoveTo(MeioX, ArrowY + ArrowH);
            Canvas.LineTo(MeioX, ArrowY + 3);
            P[0] := Point(MeioX, ArrowY);               // Ponta superior
            P[1] := Point(ArrowX, ArrowY + 5);          // Canto inferior esquerdo da ponta
            P[2] := Point(ArrowX + ArrowW, ArrowY + 5); // Canto inferior direito da ponta
            Canvas.Polygon(P);
          end
        else
          begin
            // --- SETA PARA BAIXO ---
            Canvas.MoveTo(MeioX, ArrowY);
            Canvas.LineTo(MeioX, ArrowY + ArrowH - 3);
            P[0] := Point(MeioX, ArrowY + ArrowH);               // Ponta inferior
            P[1] := Point(ArrowX, ArrowY + ArrowH - 5);          // Canto superior esquerdo da ponta
            P[2] := Point(ArrowX + ArrowW, ArrowY + ArrowH - 5); // Canto superior direito da ponta
            Canvas.Polygon(P);
          end;

        // Reseta a espessura da caneta para não afetar outros desenhos
        Canvas.Pen.Width:= 1;
      end;

      Canvas.Pen.Color:= $00F0F0F0;
      Canvas.MoveTo(ARect.Left - 8, ARect.Bottom - 1);
      Canvas.LineTo(ARect.Right + 8, ARect.Bottom - 1);
    end
  else
    inherited DrawCell(ACol, ARow, ARect, AState);
end;

procedure TInternalGrid.LayoutChanged;
begin
  inherited;
  DefaultRowHeight:= FRowHeight;
  if RowCount > 0 then
    RowHeights[0]:= FTitleHeight;
end;

procedure TInternalGrid.SetRowHeight(const Value: Integer);
begin
  if FRowHeight <> Value then
  begin
    FRowHeight:= Value;
    LayoutChanged;
  end;
end;

procedure TInternalGrid.SetTitleHeight(const Value: Integer);
begin
  if FTitleHeight <> Value then
  begin
    FTitleHeight:= Value;
    LayoutChanged;
  end;
end;

procedure TInternalGrid.TitleClick(Column: TColumn);
begin
  inherited;
  if Assigned(Owner) and (Owner is TIMDBGrid) then
    if Assigned(TIMDBGrid(Owner).OnTitleClick) then
      TIMDBGrid(Owner).OnTitleClick(Column);
end;

procedure TInternalGrid.WMMouseMove(var Msg: TWMMouseMove);
var
  GC: TGridCoord;
  TE: TTrackMouseEvent;
begin
  inherited;
  GC:= MouseCoord(Msg.XPos, Msg.YPos);

  if (GC.Y <> FHotRowIndex) then
  begin
    FHotRowIndex:= GC.Y;
    Invalidate;
    TE.cbSize   := SizeOf(TE);
    TE.dwFlags  := TME_LEAVE;
    TE.hwndTrack:= Handle;
    TrackMouseEvent(TE);
  end;
end;

procedure TInternalGrid.WMMouseLeave(var Msg: TMessage);
begin
  inherited;
  FHotRowIndex:= -1;
  Invalidate;
end;

procedure TInternalGrid.DrawColumnCell(const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
var
  R: TRect;
  Txt: string;
  TextFlags: Cardinal;
  BadgeWidth, BadgeX: Integer;
  Padding: Integer;
  ParentGrid: TIMDBGrid;
  IsEven: Boolean;
begin
  R:= Rect;
  ParentGrid:= nil;

  if Owner is TIMDBGrid then
    ParentGrid:= TIMDBGrid(Owner);

  if gdSelected in State then // Cor de seleção
    begin
      Canvas.Brush.Color:= ParentGrid.SelectedColor; //$00F2F2F2
      Canvas.Font.Style := [fsBold];
    end
  else if (FHotRowIndex = MouseCoord(Rect.Left + 1, Rect.Top + 1).Y) then
    Canvas.Brush.Color:= $00F5F5F5 // Cor de hover
  else
    begin
      if Assigned(DataSource) and Assigned(DataSource.DataSet) then
        IsEven:= DataSource.DataSet.RecNo mod 2 = 0
      else
        IsEven:= False;

      if IsEven and Assigned(ParentGrid) then
        Canvas.Brush.Color:= ParentGrid.StripedColor
      else
        Canvas.Brush.Color:= clWhite;

      Canvas.Font.Style:= [];
    end;

  Canvas.FillRect(R);

  if Assigned(Column.Field) then
    Txt:= Column.Field.AsString
  else
    Txt:= '';

  // Alinhamento dos dados
  TextFlags:= DT_SINGLELINE or DT_VCENTER;
    case Column.Alignment of
      taLeftJustify:  TextFlags:= TextFlags or DT_LEFT;
      taRightJustify: TextFlags:= TextFlags or DT_RIGHT;
      taCenter:       TextFlags:= TextFlags or DT_CENTER;
    end;

  //if Column.Index = 0 then
  if Assigned(ParentGrid) and (Column.Index = ParentGrid.BadgeColumn) then
    begin
      Canvas.Font.Assign(ParentGrid.BadgeFont);
      Padding   := 20;
      BadgeWidth:= Canvas.TextWidth(Txt) + Padding;

      if BadgeWidth < 45 then
        BadgeWidth:= 45;

      Canvas.Brush.Color:= ParentGrid.BadgeColor;
      Canvas.Pen.Style  := psClear;
      BadgeX            := R.Left + (R.Width - BadgeWidth) div 2;
      Canvas.RoundRect(BadgeX, R.Top + 8, BadgeX + BadgeWidth, R.Bottom - 8, 12, 12);
      DrawText(Canvas.Handle, PChar(Txt), -1, R, DT_SINGLELINE or DT_VCENTER or DT_CENTER);
    end
  else
    begin
      Canvas.Font.Color:= $00444444;
      R.Left:= R.Left + 8;
      DrawText(Canvas.Handle, PChar(Txt), -1, R, DT_SINGLELINE or DT_VCENTER or DT_LEFT);
    end;

  if Assigned(ParentGrid) and Assigned(ParentGrid.OnDrawColumnCell) then
     ParentGrid.OnDrawColumnCell(Self, Rect, DataCol, Column, State);

  Canvas.Pen.Color:= $00F0F0F0;
  Canvas.Pen.Style:= psSolid;
  Canvas.MoveTo(Rect.Left, Rect.Bottom - 1);
  Canvas.LineTo(Rect.Right, Rect.Bottom - 1);
end;

procedure TInternalGrid.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Owner is TIMDBGrid) and Assigned(TIMDBGrid(Owner).OnKeyDown) then
    TIMDBGrid(Owner).OnKeyDown(Self, Key, Shift);
end;

{ TIMCustomDBGrid }

procedure TIMDBGrid.BadgeFontChanged(Sender: TObject);
begin
  FGrid.Invalidate;
end;

constructor TIMDBGrid.Create(AOwner: TComponent);
//var
//  LTop: Integer;
begin
  inherited;
  Width           := 600;
  Height          := 400;
  FHeaderVisible  := True;
  FHeaderHeight   := 80;
  FHeaderColor    := $00EC6D37; //$00ED7A58;
  FIconColor      := $00333333;
  FBorderColor    := $00E1E1E1;
  FSearchBackColor:= $00F9F2EE;
  FBadgeColumn    := 0;
  FFont           := TFont.Create;
  FHeaderFont     := TFont.Create;
  FHeaderFont.OnChange:= HeaderFontChanged;
  FHeaderFont.size:= 14;
  FHeaderFont.Color:= clWhite;
  FHeaderFont.Style:= [fsBold];
  FHeaderCaption  := 'Listagem';

  FBadgeColor        := $00FCE9D1;
  FBadgeFont         := TFont.Create;
  FBadgeFont.Name    := 'Segoe UI';
  FBadgeFont.Size    := 9;
  FBadgeFont.Style   := [fsBold];
  FBadgeFont.Color   := $009B5212;
  FBadgeFont.OnChange:= BadgeFontChanged;

  FStripedColor:= $00F0F0F0;

  FSelectedColor:= $00FCE9D1;

  FSubTitleFont:= TFont.Create;
  FSubTitleFont.OnChange:= SubTitleFontChanged;
  FSubTitleFont.Color   := $00FDE8D7;
  FSubTitleFont.Size    := 9;
  FSubTitleFont.Style   := [];

  FDataLink:= TGridDataLink.Create;
  FDataLink.OnUpdate:= UpdateRegistryCount;

  FHeaderPanel:= TPanel.Create(Self);
  FHeaderPanel.Parent          := Self;
  FHeaderPanel.Align           := alTop;
  FHeaderPanel.Height          := FHeaderHeight;
  FHeaderPanel.BevelOuter      := bvNone;
  FHeaderPanel.Color           := FHeaderColor;
  FHeaderPanel.ParentBackground:= False;

  FTitleLabel:= TLabel.Create(FHeaderPanel);
  FTitleLabel.Parent    := FHeaderPanel;
  FTitleLabel.Caption   := FHeaderCaption;
  FTitleLabel.SetBounds(20, 20, 250, 25);
  //LTop:= FTitleLabel.Top + FTitleLabel.Height - 10;

  FSubTitleLabel:= TLabel.Create(FHeaderPanel);
  FSubTitleLabel.Parent := FHeaderPanel;
  FSubTitleLabel.Caption:= '0 registros';
  FSubTitleLabel.SetBounds(20, 60, 150, 20);

  FSearchContainer:= TPanel.Create(FHeaderPanel);
  FSearchContainer.Parent     := FHeaderPanel;
  FSearchContainer.BevelOuter := bvNone;
  FSearchContainer.ParentColor:= True;
  FSearchContainer.SetBounds(Width - 250, 30, 230, 34);

  FShapeBusca:= TShape.Create(FSearchContainer);
  FShapeBusca.Parent     := FSearchContainer;
  FShapeBusca.Align      := alClient;
  FShapeBusca.Shape      := stRoundRect;
  FShapeBusca.StyleElements:= [];
  FShapeBusca.Brush.Color:= FSearchBackColor; //$00D9792B;
  FShapeBusca.Pen.Color  := FBorderColor; //$00D9792B;

  FLupa:= TPaintBox.Create(FSearchContainer);
  FLupa.Parent := FSearchContainer;
  FLupa.StyleElements:= [];
  FLupa.OnPaint:= DrawLupa;

  FSearchEdit:= TEdit.Create(FSearchContainer);
  FSearchEdit.Font.Assign(FFont);
  FSearchEdit.Parent     := FSearchContainer;
  FSearchEdit.StyleElements:= [seFont];
  FSearchEdit.BorderStyle:= bsNone;
  FSearchEdit.ParentColor:= False;
  FSearchEdit.Color      := FSearchBackColor;
  FSearchEdit.Text       := '';
  FSearchEdit.TextHint   := 'Pesquisar';
  FSearchEdit.OnChange   := DoSearchChange;
  FSearchEdit.SetBounds(10, 10, 210, 20);

  FGrid:= TInternalGrid.Create(Self);
  FGrid.Parent     := Self;
  FGrid.Align      := alClient;
  FGrid.OnClick    := GridClick;
  FGrid.OnMouseDown:= GridMouseDown;

  UpdateSearchFieldsPosition;
end;

destructor TIMDBGrid.Destroy;
begin
  if Assigned(FFont) then
    FFont.free;

  if Assigned(FHeaderFont) then
    FHeaderFont.free;

  if Assigned(FSubTitleFont) then
    FSubTitleFont.free;

  FBadgeFont.Free;
  FDataLink.Free;
  inherited;
end;

procedure TIMDBGrid.UpdateRegistryCount(Sender: TObject);
begin
  if Assigned(FDataLink.DataSet) and FDataLink.DataSet.Active then
    FSubTitleLabel.Caption:= Format('%d registro(s)', [FDataLink.DataSet.RecordCount])
  else
    FSubTitleLabel.Caption:= '0 registros';
end;

procedure TIMDBGrid.UpdateSearchFieldsPosition;
var
  CenterV: Integer;
begin
  if not Assigned(FHeaderPanel) then Exit;

  CenterV:= FHeaderHeight div 2;

  FTitleLabel.Left:= 25;
  FTitleLabel.Top := CenterV - FTitleLabel.Height;
  FTitleLabel.Font.Assign(FHeaderFont);

  FSubTitleLabel.Left:= 25;
  FSubTitleLabel.Top := FTitleLabel.Top + FTitleLabel.Height + 3;
  FSubTitleLabel.Font.Assign(FSubTitleFont);

  // Centraliza verticalmente o container de busca com base na altura atual do Header
  FSearchContainer.Left:= Width - FSearchContainer.Width - 20;
  FSearchContainer.Top := CenterV - (FSearchContainer.Height div 2);

  FLupa.SetBounds(10, (FSearchContainer.Height div 2) -10, 20, 20);
  FSearchEdit.SetBounds(35, (FSearchContainer.Height div 2) -10, 185, 20);
end;

procedure TIMDBGrid.DoSearchChange(Sender: TObject);
begin
  if Assigned(FOnSearchChange) then
    FOnSearchChange(Self);
end;

procedure TIMDBGrid.DrawLupa(Sender: TObject);
begin
  with TPaintBox(Sender).Canvas do
  begin
    Pen.Color:= FIconColor;
    Pen.Width:= 2;
    Brush.Style:= bsClear;
    Ellipse(2, 2, 12, 12);
    MoveTo(11, 11);
    LineTo(16, 16);
  end;
end;

procedure TIMDBGrid.SetBadgeColor(const Value: TColor);
begin
  if FBadgeColor <> Value then
  begin
    FBadgeColor:= Value;
    FGrid.Invalidate; // Força o grid a se repintar
  end;
end;

procedure TIMDBGrid.SetBadgeColumn(const Value: Integer);
begin
  if FBadgeColumn <> Value then
  begin
    FBadgeColumn:= Value;
    Invalidate;
  end;
end;

procedure TIMDBGrid.SetBadgeFont(const Value: TFont);
begin
  FBadgeFont.Assign(Value);
end;

procedure TIMDBGrid.SetColumns(const Value: TDBGridColumns);
begin
  FGrid.Columns.Assign(Value);
end;

procedure TIMDBGrid.SetDataSource(const Value: TDataSource);
begin
  FGrid.DataSource    := Value;
  FDataLink.DataSource:= Value;

  // Se já existirem colunas configuradas, não deixe o DBGrid criar automáticas
  if FGrid.Columns.Count > 0 then
    FGrid.Columns.State:= csCustomized;

  UpdateRegistryCount(nil);
end;

procedure TIMDBGrid.SetHeaderCaption(const Value: string);
begin
  if FHeaderCaption <> Value then
  begin
    FHeaderCaption:= Value;
    FTitleLabel.Caption:= FHeaderCaption;
  end;
end;

procedure TIMDBGrid.SetHeaderColor(const Value: TColor);
begin
  if FHeaderColor <> Value then
  begin
    FHeaderColor:= Value;
    FHeaderPanel.Color:= FHeaderColor;
    Invalidate;
  end;
end;

procedure TIMDBGrid.SetHeaderFont(const Value: TFont);
begin
  FHeaderFont.Assign(Value);
  FTitleLabel.Font.Assign(FHeaderFont);
  FTitleLabel.Caption:= FHeaderCaption;
  Invalidate;
end;

procedure TIMDBGrid.SetHeaderHeight(const Value: Integer);
begin
  if (FHeaderHeight <> Value) and (Value > 0) then
  begin
    FHeaderHeight:= Value;
    if Assigned(FHeaderPanel) then
    begin
      FHeaderPanel.Height:= FHeaderHeight;
      UpdateSearchFieldsPosition;
    end;

    Invalidate;
  end;
end;

procedure TIMDBGrid.SetOptions(const Value: TDBGridOptions);
begin
  FGrid.Options:= Value;
  // Garante que a seleção de linha inteira esteja sempre ativa,
  // independente do que foi marcado no Object Inspector.
  FGrid.Options:= Value + [dgRowSelect];
end;

function TIMDBGrid.GetColumns: TDBGridColumns;
begin
  Result:= FGrid.Columns;
end;

function TIMDBGrid.GetDataSource: TDataSource;
begin
  Result:= FGrid.DataSource;
end;

function TIMDBGrid.GetOptions: TDBGridOptions;
begin
  Result:= FGrid.Options;
end;

procedure TIMDBGrid.SetSearchBackColor(const Value: TColor);
begin
  if FSearchBackColor <> Value then
  begin
    FSearchBackColor       := Value;
    FSearchEdit.Color      := FSearchBackColor;
    FShapeBusca.Brush.Color:= FSearchBackColor;
    Invalidate;
  end;
end;

procedure TIMDBGrid.SetSearchBorderColor(const Value: TColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor:= Value;
    FShapeBusca.Pen.Color:= FBorderColor;
    Invalidate;
  end;
end;

procedure TIMDBGrid.SetSearchIconColor(const Value: TColor);
begin
  if FIconColor <> Value then
  begin
    FIconColor:= Value;
    Invalidate;
  end;
end;

procedure TIMDBGrid.SetSelectedColor(const Value: TColor);
begin
  if FSelectedColor <> Value then
  begin
    FSelectedColor:= Value;
    FGrid.Invalidate;
  end;
end;

procedure TIMDBGrid.SetShowHeader(const Value: Boolean);
begin
  FHeaderVisible         := Value;
  FHeaderPanel.Visible:= Value;
end;

procedure TIMDBGrid.SetSortColumn(const Value: Integer);
begin
  FGrid.SortColumn:= Value;
end;

procedure TIMDBGrid.SetSortOrder(const Value: TSortOrder);
begin
  FGrid.SortOrder:= Value;
end;

procedure TIMDBGrid.SetStripedColor(const Value: TColor);
begin
  if FStripedColor <> Value then
  begin
    FStripedColor:= Value;
    FGrid.Invalidate;
  end;
end;

procedure TIMDBGrid.SetSubTitleFont(const Value: TFont);
begin
  FSubTitleFont.Assign(Value);
  FSubTitleLabel.Font.Assign(FSubTitleFont);
  Invalidate;
end;

function TIMDBGrid.GetRowHeight: Integer;
begin
  Result:= FGrid.RowHeight;
end;

function TIMDBGrid.GetSortColumn: Integer;
begin
  Result:= FGrid.SortColumn;
end;

function TIMDBGrid.GetSortOrder: TSortOrder;
begin
  Result:= FGrid.SortOrder;
end;

procedure TIMDBGrid.SetRowHeight(const Value: Integer);
begin
  FGrid.RowHeight:= Value;
end;

function TIMDBGrid.GetTitleHeight: Integer;
begin
  Result:= FGrid.TitleHeight;
end;

procedure TIMDBGrid.GridClick(Sender: TObject);
begin
  // Repassa o evento para quem estiver usando o TIMCustomDBGrid no Form
  if Assigned(FOnClick) then
    FOnClick(Self); // Passa o TIMCustomDBGrid como Sender, não o InternalGrid
end;

procedure TIMDBGrid.GridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FOnMouseDown) then
    FOnMouseDown(Self, Button, Shift, X, Y);
end;

procedure TIMDBGrid.HeaderFontChanged(Sender: TObject);
begin
  UpdateSearchFieldsPosition;
  Invalidate;
end;

procedure TIMDBGrid.Resize;
begin
  inherited;
  UpdateSearchFieldsPosition;
end;

procedure TIMDBGrid.SetTitleHeight(const Value: Integer);
begin
  FGrid.TitleHeight:= Value;
end;

procedure TIMDBGrid.SubTitleFontChanged(Sender: TObject);
begin
  UpdateSearchFieldsPosition;
  Invalidate;
end;

end.
