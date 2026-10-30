tableextension 54106 CustLedgerEntryMSCE extends "Cust. Ledger Entry"
{
    fields
    {
        field(54100; "Order No. MSCE"; Code[20])
        {
            Caption = 'Source Order No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
}
