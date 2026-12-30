// Boton Change Currency to USD del Purchase Order (pageextension 54107). Corrige pedidos de compra
// creados con la moneda equivocada cuando ya estan recibidos: ahi el estandar no deja cambiar Currency
// Code (borra y recrea las lineas, y exige Quantity Received = 0) y Undo Receipt tampoco sirve si la
// mercancia ya salio.
//
// NO convierte importes: los numeros del pedido ya son dolares y solo estaban mal rotulados, asi que
// 330.14 SEK queda como 330.14 USD. Moneda en blanco = moneda local.
//
// Los movimientos de valor del recibo no se tocan: al registrar la factura, Item Jnl.-Post Line
// reversa el costo esperado con el importe original y deja el costo real de la factura.
codeunit 54125 "Purch. Currency Fix MSCE"
{
    Permissions = tabledata "Purch. Rcpt. Header" = rm,
                  tabledata "Purch. Rcpt. Line" = rm,
                  tabledata "Purch. Comment Line" = ri;

    procedure ChangeToLocalCurrency(PurchOrderHeader: Record "Purchase Header")
    var
        PurchHeader: Record "Purchase Header";
        OldCurrencyCode: Code[10];
        OrderTotal: Decimal;
    begin
        if not UserCanRun() then
            Error(NotAllowedErr);

        PurchHeader.LockTable();
        PurchHeader.Get(PurchOrderHeader."Document Type", PurchOrderHeader."No.");
        CheckOrder(PurchHeader);

        OldCurrencyCode := PurchHeader."Currency Code";
        OrderTotal := GetOrderTotal(PurchHeader);
        if not Confirm(ChangeCurrencyQst, false, PurchHeader."No.", OldCurrencyCode, LocalCurrencyTok, Format(OrderTotal, 0, '<Precision,2:2><Standard Format,0>')) then
            exit;

        // Asignacion directa y no Validate: el Validate es el que recrea las lineas.
        PurchHeader."Currency Code" := '';
        PurchHeader."Currency Factor" := 0;
        PurchHeader.Modify();

        UpdateOrderLines(PurchHeader);
        if GetOrderTotal(PurchHeader) <> OrderTotal then
            Error(TotalChangedErr, PurchHeader."No.");

        UpdateReceipts(PurchHeader, OldCurrencyCode);
        AddComment("Purchase Comment Document Type"::Order, PurchHeader."No.", OldCurrencyCode);

        Message(CurrencyChangedMsg, PurchHeader."No.", LocalCurrencyTok);
    end;

    procedure UserCanRun(): Boolean
    var
        UserPermissions: Codeunit "User Permissions";
    begin
        exit(UserPermissions.IsSuper(UserSecurityId()));
    end;

    local procedure CheckOrder(PurchHeader: Record "Purchase Header")
    var
        GLSetup: Record "General Ledger Setup";
        PurchLine: Record "Purchase Line";
    begin
        // Dejar la moneda en blanco solo significa USD si la moneda local es USD.
        GLSetup.Get();
        GLSetup.TestField("LCY Code", LocalCurrencyTok);

        PurchHeader.TestField("Document Type", PurchHeader."Document Type"::Order);
        PurchHeader.TestField("Currency Code");
        PurchHeader.TestField(Status, PurchHeader.Status::Open);

        PurchLine.SetRange("Document Type", PurchHeader."Document Type");
        PurchLine.SetRange("Document No.", PurchHeader."No.");
        if PurchLine.FindSet() then
            repeat
                PurchLine.TestField("Quantity Invoiced", 0);
                PurchLine.TestField("Prepmt. Amt. Inv.", 0);
                PurchLine.TestField("Inv. Discount Amount", 0);
                PurchLine.TestField("Job No.", '');
            until PurchLine.Next() = 0;

        CheckNoOpenInvoice(PurchHeader);
    end;

    // Una factura sin registrar hecha con Get Receipt Lines se quedaria en la moneda anterior.
    local procedure CheckNoOpenInvoice(PurchHeader: Record "Purchase Header")
    var
        PurchRcptHeader: Record "Purch. Rcpt. Header";
        PurchInvLine: Record "Purchase Line";
    begin
        PurchInvLine.SetRange("Document Type", PurchInvLine."Document Type"::Invoice);
        PurchRcptHeader.SetRange("Order No.", PurchHeader."No.");
        if PurchRcptHeader.FindSet() then
            repeat
                PurchInvLine.SetRange("Receipt No.", PurchRcptHeader."No.");
                if PurchInvLine.FindFirst() then
                    Error(OpenInvoiceErr, PurchRcptHeader."No.", PurchInvLine."Document No.");
            until PurchRcptHeader.Next() = 0;
    end;

    local procedure UpdateOrderLines(PurchHeader: Record "Purchase Header")
    var
        PurchLine: Record "Purchase Line";
    begin
        PurchLine.SetRange("Document Type", PurchHeader."Document Type");
        PurchLine.SetRange("Document No.", PurchHeader."No.");
        if PurchLine.FindSet(true) then
            repeat
                PurchLine."Currency Code" := '';
                // Mismo costo; el Validate recalcula los importes en moneda local con la cabecera nueva.
                if PurchLine.Type <> PurchLine.Type::" " then
                    PurchLine.Validate("Direct Unit Cost");
                PurchLine.Modify(true);
            until PurchLine.Next() = 0;
    end;

    local procedure UpdateReceipts(PurchHeader: Record "Purchase Header"; OldCurrencyCode: Code[10])
    var
        PurchRcptHeader: Record "Purch. Rcpt. Header";
        PurchRcptLine: Record "Purch. Rcpt. Line";
        PurchLine: Record "Purchase Line";
    begin
        // Por si un pedido viejo uso el mismo numero: solo recibos del mismo proveedor y moneda.
        PurchRcptHeader.SetRange("Order No.", PurchHeader."No.");
        PurchRcptHeader.SetRange("Buy-from Vendor No.", PurchHeader."Buy-from Vendor No.");
        if PurchRcptHeader.FindSet(true) then
            repeat
                if PurchRcptHeader."Currency Code" = OldCurrencyCode then begin
                    PurchRcptHeader."Currency Code" := '';
                    PurchRcptHeader."Currency Factor" := 0;
                    PurchRcptHeader.Modify();

                    PurchRcptLine.SetRange("Document No.", PurchRcptHeader."No.");
                    PurchRcptLine.SetRange("Order No.", PurchHeader."No.");
                    if PurchRcptLine.FindSet(true) then
                        repeat
                            if PurchLine.Get(PurchHeader."Document Type", PurchHeader."No.", PurchRcptLine."Order Line No.") then begin
                                PurchRcptLine."Unit Cost (LCY)" := PurchLine."Unit Cost (LCY)";
                                PurchRcptLine.Modify();
                            end;
                        until PurchRcptLine.Next() = 0;

                    AddComment("Purchase Comment Document Type"::Receipt, PurchRcptHeader."No.", OldCurrencyCode);
                end;
            until PurchRcptHeader.Next() = 0;
    end;

    local procedure GetOrderTotal(PurchHeader: Record "Purchase Header"): Decimal
    var
        PurchLine: Record "Purchase Line";
    begin
        PurchLine.SetRange("Document Type", PurchHeader."Document Type");
        PurchLine.SetRange("Document No.", PurchHeader."No.");
        PurchLine.CalcSums("Line Amount");
        exit(PurchLine."Line Amount");
    end;

    // Rastro de quien y cuando. En el recibo queda aunque el pedido se borre al facturarse.
    local procedure AddComment(DocumentType: Enum "Purchase Comment Document Type"; DocumentNo: Code[20]; OldCurrencyCode: Code[10])
    var
        PurchCommentLine: Record "Purch. Comment Line";
        NextLineNo: Integer;
    begin
        PurchCommentLine.SetRange("Document Type", DocumentType);
        PurchCommentLine.SetRange("No.", DocumentNo);
        PurchCommentLine.SetRange("Document Line No.", 0);
        if PurchCommentLine.FindLast() then
            NextLineNo := PurchCommentLine."Line No.";
        NextLineNo += 10000;

        PurchCommentLine.Init();
        PurchCommentLine."Document Type" := DocumentType;
        PurchCommentLine."No." := DocumentNo;
        PurchCommentLine."Document Line No." := 0;
        PurchCommentLine."Line No." := NextLineNo;
        PurchCommentLine.Date := Today();
        PurchCommentLine.Comment := CopyStr(StrSubstNo(AuditCommentLbl, OldCurrencyCode, LocalCurrencyTok, UserId()), 1, MaxStrLen(PurchCommentLine.Comment));
        PurchCommentLine.Insert();
    end;

    var
        LocalCurrencyTok: Label 'USD', Locked = true;
        ChangeCurrencyQst: Label 'The currency of purchase order %1 and its posted receipts will change from %2 to %3.\\The amounts will NOT be converted: the order total stays at %4, now in %3.\\Before you continue, make sure the vendor invoice has not already been recorded another way.\\Do you want to continue?', Comment = '%1 = order no., %2 = old currency, %3 = new currency, %4 = order total';
        CurrencyChangedMsg: Label 'Purchase order %1 is now in %2.', Comment = '%1 = order no., %2 = new currency';
        NotAllowedErr: Label 'Only users with the SUPER permission set can change the currency of a received purchase order.';
        OpenInvoiceErr: Label 'Receipt %1 is already on unposted purchase invoice %2. Delete that invoice before you change the currency.', Comment = '%1 = receipt no., %2 = invoice no.';
        TotalChangedErr: Label 'The total of purchase order %1 changed during the correction, so nothing was saved.', Comment = '%1 = order no.';
        AuditCommentLbl: Label 'Currency %1 to %2, amounts not converted. By %3', Comment = '%1 = old currency, %2 = new currency, %3 = user';
}
