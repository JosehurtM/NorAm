pageextension 54107 PurchaseOrderMSCE extends "Purchase Order"
{
    actions
    {
        addlast(processing)
        {
            // Solo para pedidos ya recibidos con la moneda equivocada (codeunit 54125).
            action(ChangeCurrencyToUSDMSCE)
            {
                ApplicationArea = All;
                Caption = 'Change Currency to USD';
                ToolTip = 'Changes the currency of a received, not invoiced purchase order and its posted receipts to USD. The amounts are not converted.';
                Image = Currency;
                Visible = CanChangeCurrency;
                Enabled = Rec."Currency Code" <> '';

                trigger OnAction()
                var
                    PurchCurrencyFix: Codeunit "Purch. Currency Fix MSCE";
                begin
                    CurrPage.SaveRecord();
                    PurchCurrencyFix.ChangeToLocalCurrency(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        PurchCurrencyFix: Codeunit "Purch. Currency Fix MSCE";
    begin
        CanChangeCurrency := PurchCurrencyFix.UserCanRun();
    end;

    var
        CanChangeCurrency: Boolean;
}
