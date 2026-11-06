// El dialogo de Post del Sales Order abre con Ship and Invoice marcado (opcion 3), y un OK sin mirar
// registra la factura directo, con numero normal y sin pasar por Create Invoice (codeunit 54122). Aqui
// abre con Ship (opcion 1). Las tres opciones siguen disponibles: solo cambia la que viene marcada.
//
// El dialogo de Warehouse Shipment y Batch Post Sales Orders no pasan por estos eventos.
codeunit 54124 "Sales Post Default MSCE"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post (Yes/No)", 'OnBeforeConfirmPost', '', false, false)]
    local procedure SetShipDefaultOnPost(var SalesHeader: Record "Sales Header"; var DefaultOption: Integer)
    begin
        SetShipDefault(SalesHeader, DefaultOption);
    end;

    // Post and Print y Post and Email.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post + Print", 'OnBeforeConfirmPostProcedure', '', false, false)]
    local procedure SetShipDefaultOnPostAndPrint(var SalesHeader: Record "Sales Header"; var DefaultOption: Integer)
    begin
        SetShipDefault(SalesHeader, DefaultOption);
    end;

    local procedure SetShipDefault(SalesHeader: Record "Sales Header"; var DefaultOption: Integer)
    begin
        // Las Return Order usan el mismo dialogo con Receive e Invoice: se dejan como estan.
        if SalesHeader."Document Type" = SalesHeader."Document Type"::Order then
            DefaultOption := 1;
    end;
}
