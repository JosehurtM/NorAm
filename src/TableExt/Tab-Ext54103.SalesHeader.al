tableextension 54103 SalesHeaderMSCE extends "Sales Header"
{
    fields
    {
        // Pedido de origen de la factura. External Document No. no sirve porque NORAM lo usa para
        // el PO del cliente. Se llena solo con Create Invoice del pedido (codeunit 54122) o con Get
        // Shipment Lines (codeunit 54121) y se puede editar a mano. El mismo ID 54100 en Sales Invoice Header hace que el TransferFields de Sales-Post
        // lo copie a la factura registrada sin codigo.
        field(54100; "Order No. MSCE"; Code[20])
        {
            Caption = 'Source Order No.';
            DataClassification = CustomerContent;
        }
    }
}
