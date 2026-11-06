// Factura sin registrar (Sales Invoice > Draft Invoice, Report Selections "S.Invoice Draft") con el
// formato de la registrada: SalesDraftInvoice.docx es una copia de SalesInvoice.docx. Las columnas que
// la registrada trae del reporte base y el borrador no se agregan aqui con el mismo nombre, para que
// el layout sirva igual.
reportextension 54112 "Sales Draft Invoice Ext" extends "Standard Sales - Draft Invoice"
{
    dataset
    {
        add("Header")
        {
            column(PaymentDueDateText; PaymentDueDateText) { }
            column(PenaltyInterestText; PenaltyInterestText) { }
            column(PackageTrackingNo; "Package Tracking No.") { }
            column(PackageTrackingNo_Lbl; FieldCaption("Package Tracking No.")) { }
            column(ShippingAgentCode; "Shipping Agent Code") { }
            column(ShippingAgentCode_Lbl; FieldCaption("Shipping Agent Code")) { }
            // DocumentTitle_Lbl del reporte base dice 'Draft Invoice'; NORAM la imprime como factura.
            column(InvoiceTitle_Lbl; InvoiceTitleLbl) { }
        }

        modify("Header")
        {
            trigger OnAfterAfterGetRecord()
            begin
                PaymentDueDateText := PaymentTermsNotice.GetPaymentDueDateText("Payment Terms Code", "Bill-to Customer No.", "Due Date");
                PenaltyInterestText := PaymentTermsNotice.GetPenaltyInterestText("Payment Terms Code", "Bill-to Customer No.");
            end;
        }

        add(Line)
        {
            column(Description_2; "Description 2") { }
        }

        add(Totals)
        {
            column(TotalAmountExclInclVAT; TotalAmountExclInclVAT)
            {
                AutoFormatExpression = Header."Currency Code";
                AutoFormatType = 1;
            }
        }

        // Mismo calculo que la registrada: total sin impuesto si los precios lo incluyen, si no con impuesto.
        modify(Totals)
        {
            trigger OnAfterAfterGetRecord()
            begin
                if Header."Prices Including VAT" then
                    TotalAmountExclInclVAT := TotalAmount
                else
                    TotalAmountExclInclVAT := TotalAmountInclVAT;
            end;
        }
    }

    rendering
    {
        layout("WORD-MscloudExperts")
        {
            Type = WORD;
            LayoutFile = './src/ReportExt/SalesDraftInvoice.docx';
        }
    }

    var
        PaymentTermsNotice: Codeunit "Payment Terms Notice MSCE";
        PaymentDueDateText: Text;
        PenaltyInterestText: Text;
        TotalAmountExclInclVAT: Decimal;
        InvoiceTitleLbl: Label 'Invoice';
}
