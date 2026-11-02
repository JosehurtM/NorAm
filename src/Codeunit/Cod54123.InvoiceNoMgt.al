// Numeracion de las facturas que crea el boton Create Invoice (codeunit 54122): la factura sigue el
// numero del pedido, S-ORD102792 -> S-INV102792 -> PS-INV102792. Si el pedido se factura en varias
// veces (envios parciales), las siguientes llevan sufijo: S-INV102792-2 -> PS-INV102792-2.
// Las facturas creadas a mano y las registradas desde el pedido (Post > Invoice) siguen con la serie.
//
// El numero registrado se pone al registrar y no al crear la factura: con Posting No. lleno, borrar
// la factura sin registrar hace que BC cree una factura registrada vacia con ese numero para no dejar
// huecos en la serie (PostSales-Delete.InitDeleteHeader).
//
// Depende de que los rangos de S-ORD y S-INV+ no se crucen (hoy 101001-102999 y 103001-104999). Al
// abrir lineas nuevas en esas series hay que mantenerlas separadas: si la serie normal llega a un
// numero ya usado por un pedido, BC no deja registrar esa factura.
codeunit 54123 "Invoice No. Mgt. MSCE"
{
    // Vacio si el numero del pedido no termina en digitos: la factura toma entonces el siguiente de
    // la serie, como cualquier otra.
    procedure GetInvoiceNo(OrderNo: Code[20]) InvoiceNo: Code[20]
    var
        SalesHeader: Record "Sales Header";
        SalesInvHeader: Record "Sales Invoice Header";
        OrderDigits: Code[20];
        InvoiceCount: Integer;
    begin
        OrderDigits := CopyStr(OrderNo, StrLen(DelChr(OrderNo, '>', '0123456789')) + 1);
        if OrderDigits = '' then
            exit('');

        InvoiceNo := InvoicePrefixTok + OrderDigits;
        InvoiceCount := 1;
        while SalesHeader.Get(SalesHeader."Document Type"::Invoice, InvoiceNo) or
              SalesInvHeader.Get(GetPostedInvoiceNo(InvoiceNo))
        do begin
            InvoiceCount += 1;
            InvoiceNo := InvoicePrefixTok + OrderDigits + '-' + Format(InvoiceCount);
        end;
    end;

    local procedure GetPostedInvoiceNo(InvoiceNo: Code[20]): Code[20]
    begin
        exit(PostedInvoicePrefixTok + CopyStr(InvoiceNo, StrLen(InvoicePrefixTok) + 1));
    end;

    // Sin numero registrado y sin serie solo quedan las facturas de Create Invoice: las demas traen
    // la serie S-INV desde que se crean. En vista previa no se toca y BC pone su numero de prueba.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnBeforeUpdatePostingNo', '', false, false)]
    local procedure SetPostingNoOnBeforeUpdatePostingNo(var SalesHeader: Record "Sales Header"; PreviewMode: Boolean)
    var
        SalesInvHeader: Record "Sales Invoice Header";
    begin
        if PreviewMode then
            exit;
        if (SalesHeader."Document Type" <> SalesHeader."Document Type"::Invoice) or
           (SalesHeader."Posting No." <> '') or (SalesHeader."No. Series" <> '') or
           (SalesHeader."Order No. MSCE" = '') or
           (CopyStr(SalesHeader."No.", 1, StrLen(InvoicePrefixTok)) <> InvoicePrefixTok)
        then
            exit;

        SalesHeader."Posting No." := GetPostedInvoiceNo(SalesHeader."No.");
        if SalesInvHeader.Get(SalesHeader."Posting No.") then
            Error(PostedInvoiceExistsErr, SalesHeader."No.", SalesHeader."Posting No.");
    end;

    var
        // Prefijos de las series S-INV (Invoice Nos.) y S-INV+ (Posted Invoice Nos.).
        InvoicePrefixTok: Label 'S-INV', Locked = true;
        PostedInvoicePrefixTok: Label 'PS-INV', Locked = true;
        PostedInvoiceExistsErr: Label 'Sales invoice %1 cannot be posted because posted sales invoice %2 already exists. Check that the Posted Invoice Nos. series does not overlap the Sales Order Nos. series.', Comment = '%1 = Invoice No., %2 = Posted Invoice No.';
}
