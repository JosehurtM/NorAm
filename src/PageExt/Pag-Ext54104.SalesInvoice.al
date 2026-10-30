pageextension 54104 SalesInvoiceMSCE extends "Sales Invoice"
{
    layout
    {
        // Junto al PO del cliente (External Document No.), que es la otra referencia del documento.
        addafter("External Document No.")
        {
            field("Order No. MSCE"; Rec."Order No. MSCE")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the sales order that this invoice was created from. It is filled in automatically when you use Get Shipment Lines, and you can change it manually.';
            }
        }
    }
}
