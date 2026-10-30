tableextension 54104 SalesInvoiceHeaderMSCE extends "Sales Invoice Header"
{
    fields
    {
        // Mismo ID que en Sales Header: lo llena el TransferFields de Sales-Post. No cambiar el ID.
        field(54100; "Order No. MSCE"; Code[20])
        {
            Caption = 'Source Order No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
}
