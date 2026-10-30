// Rastreo del pedido de origen en facturas creadas aparte (Post > Ship en el pedido y luego una
// Sales Invoice nueva con Get Shipment Lines). External Document No. no se toca: es el PO del cliente.
// El dato viaja asi:
//   Sales Shipment Line."Order No." -> Sales Header                (Get Shipment Lines, aqui)
//   Sales Header                    -> Sales Invoice Header        (TransferFields de Sales-Post, sin codigo)
//   Sales Header                    -> Gen. Journal Line -> Cust. Ledger Entry   (al registrar, aqui)
//
// Para el registro se usan los eventos de tabla de CopyFromSalesHeader / CopyFromGenJnlLine y no
// OnBeforePostCustomerEntry de Sales-Post: ese solo corre con el motor de registro antiguo, esta
// obsoleto en BC 23 y desaparece en BC 24.
codeunit 54121 "Order No. Mgt. MSCE"
{
    // Gana el primer pedido de las lineas traidas. Si la factura ya tiene valor (manual o de una
    // corrida anterior de Get Shipment Lines) no se pisa.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Get Shipment", 'OnAfterCreateInvLines', '', false, false)]
    local procedure FillOrderNoOnAfterCreateInvLines(var SalesShipmentLine2: Record "Sales Shipment Line"; var SalesHeader: Record "Sales Header")
    var
        SalesShipmentLine: Record "Sales Shipment Line";
    begin
        // Se relee: el calculo de descuento de Get Shipment Lines puede haber modificado la cabecera.
        if not SalesHeader.Get(SalesHeader."Document Type", SalesHeader."No.") then
            exit;
        if SalesHeader."Order No. MSCE" <> '' then
            exit;

        // Copia para no mover el cursor de la seleccion; Copy conserva filtros y marcas.
        SalesShipmentLine.Copy(SalesShipmentLine2);
        SalesShipmentLine.SetFilter("Order No.", '<>%1', '');
        if not SalesShipmentLine.FindFirst() then
            exit;

        SalesHeader."Order No. MSCE" := SalesShipmentLine."Order No.";
        SalesHeader.Modify();
    end;

    // Lo llaman los dos motores de registro (Sales-Post y Sales Post Invoice) al armar el movimiento
    // del cliente.
    [EventSubscriber(ObjectType::Table, Database::"Gen. Journal Line", 'OnAfterCopyGenJnlLineFromSalesHeader', '', false, false)]
    local procedure CopyOrderNoOnAfterCopyGenJnlLineFromSalesHeader(SalesHeader: Record "Sales Header"; var GenJournalLine: Record "Gen. Journal Line")
    begin
        GenJournalLine."Order No. MSCE" := SalesHeader."Order No. MSCE";
    end;

    [EventSubscriber(ObjectType::Table, Database::"Cust. Ledger Entry", 'OnAfterCopyCustLedgerEntryFromGenJnlLine', '', false, false)]
    local procedure CopyOrderNoOnAfterCopyCustLedgerEntryFromGenJnlLine(var CustLedgerEntry: Record "Cust. Ledger Entry"; GenJournalLine: Record "Gen. Journal Line")
    begin
        CustLedgerEntry."Order No. MSCE" := GenJournalLine."Order No. MSCE";
    end;
}
