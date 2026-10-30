pageextension 54106 CustomerLedgerEntriesMSCE extends "Customer Ledger Entries"
{
    layout
    {
        addafter("Document No.")
        {
            field("Order No. MSCE"; Rec."Order No. MSCE")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the sales order that the invoice behind this entry was created from.';
            }
        }
    }
}
