// Botones Open Invoice y Create Invoice del Sales Order (pageextensions 54101 y 54102). Create Invoice
// crea la Sales Invoice sin registrar con lo enviado y no facturado del pedido que no este ya en otra
// factura sin registrar, con el numero del pedido puesto, para revisarla antes de registrar. Open
// Invoice abre las que ya existen. Reemplazan el Get Shipment Lines a mano, que NORAM no quiere usar.
//
// Las lineas salen de los envios (la misma logica de Get Shipment Lines), no de las lineas del
// pedido: si se copiaran del pedido, al registrar la factura se volveria a enviar y a descontar
// inventario.
//
// EventSubscriberInstance = Manual: el subscriber que omite la linea "Shipment No. ...:" solo corre
// mientras CreateInvoice lo tiene enlazado. Get Shipment Lines a mano sigue funcionando igual.
codeunit 54122 "Sales Order Invoice MSCE"
{
    EventSubscriberInstance = Manual;

    procedure CreateInvoice(SalesOrderHeader: Record "Sales Header")
    var
        SalesInvHeader: Record "Sales Header";
        SalesShptLine: Record "Sales Shipment Line";
        SalesGetShipment: Codeunit "Sales-Get Shipment";
        SkipShipmentTextLines: Codeunit "Sales Order Invoice MSCE";
    begin
        SalesOrderHeader.TestField("Document Type", SalesOrderHeader."Document Type"::Order);

        SalesShptLine.SetRange("Order No.", SalesOrderHeader."No.");
        SalesShptLine.SetFilter("Qty. Shipped Not Invoiced", '<>0');
        if SalesShptLine.IsEmpty() then
            Error(NothingToInvoiceErr, SalesOrderHeader."No.");
        if not MarkLinesNotOnOpenInvoice(SalesShptLine) then
            Error(AllOnOpenInvoiceErr, SalesOrderHeader."No.");

        CreateInvoiceHeader(SalesOrderHeader, SalesInvHeader);

        BindSubscription(SkipShipmentTextLines);
        SalesGetShipment.SetSalesHeader(SalesInvHeader);
        SalesGetShipment.CreateInvLines(SalesShptLine);
        UnbindSubscription(SkipShipmentTextLines);

        if Confirm(OpenCreatedInvoiceQst, true, SalesInvHeader."No.") then
            Page.Run(Page::"Sales Invoice", SalesInvHeader);
    end;

    procedure OpenInvoice(SalesOrderHeader: Record "Sales Header")
    var
        SalesInvHeader: Record "Sales Header";
    begin
        SalesOrderHeader.TestField("Document Type", SalesOrderHeader."Document Type"::Order);

        MarkOpenInvoices(SalesOrderHeader, SalesInvHeader);
        SalesInvHeader.MarkedOnly(true);
        case SalesInvHeader.Count() of
            0:
                Message(NoOpenInvoiceMsg, SalesOrderHeader."No.");
            1:
                begin
                    SalesInvHeader.FindFirst();
                    Page.Run(Page::"Sales Invoice", SalesInvHeader);
                end;
            else
                Page.Run(Page::"Sales Invoice List", SalesInvHeader);
        end;
    end;

    // Deja marcadas las lineas de envio que no estan en una factura sin registrar y dice si queda
    // alguna. Sin esto se duplicarian las cantidades: Get Shipment Lines no descuenta lo que esta en
    // otras facturas sin registrar.
    local procedure MarkLinesNotOnOpenInvoice(var SalesShptLine: Record "Sales Shipment Line"): Boolean
    var
        SalesLine: Record "Sales Line";
    begin
        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Invoice);
        if SalesShptLine.FindSet() then
            repeat
                SalesLine.SetRange("Shipment No.", SalesShptLine."Document No.");
                SalesLine.SetRange("Shipment Line No.", SalesShptLine."Line No.");
                SalesShptLine.Mark(SalesLine.IsEmpty());
            until SalesShptLine.Next() = 0;
        SalesShptLine.MarkedOnly(true);
        exit(SalesShptLine.FindFirst());
    end;

    // Facturas sin registrar del pedido: las que tienen lineas de sus envios y las que lo llevan en
    // Order No. MSCE (por ejemplo una factura a la que le borraron las lineas).
    local procedure MarkOpenInvoices(SalesOrderHeader: Record "Sales Header"; var SalesInvHeader: Record "Sales Header")
    var
        SalesShptHeader: Record "Sales Shipment Header";
        SalesLine: Record "Sales Line";
    begin
        SalesInvHeader.SetRange("Document Type", SalesInvHeader."Document Type"::Invoice);
        SalesInvHeader.SetRange("Order No. MSCE", SalesOrderHeader."No.");
        if SalesInvHeader.FindSet() then
            repeat
                SalesInvHeader.Mark(true);
            until SalesInvHeader.Next() = 0;
        SalesInvHeader.SetRange("Order No. MSCE");

        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Invoice);
        SalesShptHeader.SetRange("Order No.", SalesOrderHeader."No.");
        if SalesShptHeader.FindSet() then
            repeat
                SalesLine.SetRange("Shipment No.", SalesShptHeader."No.");
                if SalesLine.FindSet() then
                    repeat
                        SalesInvHeader.Get(SalesLine."Document Type", SalesLine."Document No.");
                        SalesInvHeader.Mark(true);
                    until SalesLine.Next() = 0;
            until SalesShptHeader.Next() = 0;
    end;

    local procedure CreateInvoiceHeader(SalesOrderHeader: Record "Sales Header"; var SalesInvHeader: Record "Sales Header")
    var
        InvoiceNoMgt: Codeunit "Invoice No. Mgt. MSCE";
    begin
        SalesInvHeader.Init();
        SalesInvHeader."Document Type" := SalesInvHeader."Document Type"::Invoice;
        // Mismo numero que el pedido (codeunit 54123). Con el No. puesto, Insert no toma la serie.
        SalesInvHeader."No." := InvoiceNoMgt.GetInvoiceNo(SalesOrderHeader."No.");
        SalesInvHeader.SetHideValidationDialog(true);
        SalesInvHeader.Insert(true);

        // Primero el cliente, que trae los valores por defecto; despues se pisan con los del pedido.
        // Bill-to y moneda tienen que coincidir con los del envio o Get Shipment Lines salta las lineas.
        SalesInvHeader.Validate("Sell-to Customer No.", SalesOrderHeader."Sell-to Customer No.");
        if SalesInvHeader."Bill-to Customer No." <> SalesOrderHeader."Bill-to Customer No." then
            SalesInvHeader.Validate("Bill-to Customer No.", SalesOrderHeader."Bill-to Customer No.");
        if SalesInvHeader."Currency Code" <> SalesOrderHeader."Currency Code" then
            SalesInvHeader.Validate("Currency Code", SalesOrderHeader."Currency Code");

        // Ship-to Code antes que el resto: al validarlo se recalculan ubicacion, impuesto y envio.
        SalesInvHeader.Validate("Ship-to Code", SalesOrderHeader."Ship-to Code");
        SalesInvHeader.Validate("Location Code", SalesOrderHeader."Location Code");
        SalesInvHeader.Validate("Salesperson Code", SalesOrderHeader."Salesperson Code");
        SalesInvHeader.Validate("Payment Terms Code", SalesOrderHeader."Payment Terms Code");
        SalesInvHeader.Validate("Payment Method Code", SalesOrderHeader."Payment Method Code");
        SalesInvHeader.Validate("Shipment Method Code", SalesOrderHeader."Shipment Method Code");
        SalesInvHeader.Validate("Tax Liable", SalesOrderHeader."Tax Liable");
        SalesInvHeader.Validate("Tax Area Code", SalesOrderHeader."Tax Area Code");

        // Direccion de envio y contactos tal como quedaron en el pedido (pueden estar cambiados a mano).
        SalesInvHeader."Ship-to Name" := SalesOrderHeader."Ship-to Name";
        SalesInvHeader."Ship-to Name 2" := SalesOrderHeader."Ship-to Name 2";
        SalesInvHeader."Ship-to Address" := SalesOrderHeader."Ship-to Address";
        SalesInvHeader."Ship-to Address 2" := SalesOrderHeader."Ship-to Address 2";
        SalesInvHeader."Ship-to City" := SalesOrderHeader."Ship-to City";
        SalesInvHeader."Ship-to Post Code" := SalesOrderHeader."Ship-to Post Code";
        SalesInvHeader."Ship-to County" := SalesOrderHeader."Ship-to County";
        SalesInvHeader."Ship-to Country/Region Code" := SalesOrderHeader."Ship-to Country/Region Code";
        SalesInvHeader."Ship-to Contact" := SalesOrderHeader."Ship-to Contact";
        SalesInvHeader."Sell-to Contact No." := SalesOrderHeader."Sell-to Contact No.";
        SalesInvHeader."Sell-to Contact" := SalesOrderHeader."Sell-to Contact";
        SalesInvHeader."Bill-to Contact No." := SalesOrderHeader."Bill-to Contact No.";
        SalesInvHeader."Bill-to Contact" := SalesOrderHeader."Bill-to Contact";

        SalesInvHeader."External Document No." := SalesOrderHeader."External Document No.";
        SalesInvHeader."Your Reference" := SalesOrderHeader."Your Reference";
        SalesInvHeader."Order No. MSCE" := SalesOrderHeader."No.";

        // Dimensiones al final: las validaciones de arriba las recalculan desde el cliente.
        SalesInvHeader.Validate("Dimension Set ID", SalesOrderHeader."Dimension Set ID");
        SalesInvHeader.Modify(true);
    end;

    // Omite la linea "Shipment No. S-SHPT...:" que Get Shipment Lines pone antes de cada envio.
    [EventSubscriber(ObjectType::Table, Database::"Sales Shipment Line", 'OnBeforeInsertInvLineFromShptLineBeforeInsertTextLine', '', false, false)]
    local procedure SkipShipmentTextLine(var Handled: Boolean)
    begin
        Handled := true;
    end;

    var
        NothingToInvoiceErr: Label 'Sales order %1 has nothing shipped and not yet invoiced. Post the shipment first.';
        AllOnOpenInvoiceErr: Label 'Everything shipped on sales order %1 is already on an unposted sales invoice. Choose Open Invoice to see it.';
        NoOpenInvoiceMsg: Label 'Sales order %1 has no unposted sales invoice. Choose Create Invoice to create one.';
        OpenCreatedInvoiceQst: Label 'Invoice %1 has been created. Do you want to open it now?';
}
