pageextension 54105 PostedSalesInvoiceMSCE extends "Posted Sales Invoice"
{
    layout
    {
        // Al lado del Order No. estandar: ese se llena cuando se factura desde el pedido, el nuestro
        // cuando la factura se armo con Get Shipment Lines.
        addafter("Order No.")
        {
            field("Order No. MSCE"; Rec."Order No. MSCE")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the sales order that the invoice was created from when it was built with Get Shipment Lines.';
            }
        }
    }
}
