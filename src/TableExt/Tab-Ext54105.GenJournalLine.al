tableextension 54105 GenJournalLineMSCE extends "Gen. Journal Line"
{
    fields
    {
        // Solo de paso entre Sales Header y Cust. Ledger Entry durante el registro (codeunit 54121).
        field(54100; "Order No. MSCE"; Code[20])
        {
            Caption = 'Source Order No.';
            DataClassification = CustomerContent;
        }
    }
}
