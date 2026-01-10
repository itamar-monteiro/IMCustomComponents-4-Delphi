unit IMCustomComponentsRegister;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.IMMenuBar,
  Vcl.IMCardPanel,
  Vcl.IMComboBox,
  Vcl.IMDBGrid,
  Vcl.IMEdit,
  vCL.IMToggleSwitch,
  Vcl.IMCheckBox,
  Vcl.IMButton,
  Vcl.IMRadioButton,
  Vcl.IMCurrencyEdit,
  Vcl.IMDatePicker,
  Vcl.IMTooltip;

  procedure register;

implementation

procedure Register;
begin
  RegisterComponents('IM Custom Components', [
     TIMMenuBar,
     TIMCardPanel,
     TIMComboBox,
     TIMEdit,
     TIMDBGrid,
     TIMToggleSwitch,
     TIMCheckBox,
     TIMRadioButton,
     TIMButton,
     TIMCurrencyEdit,
     TIMDatePicker,
     TIMTooltip
  ]);
end;

end.
