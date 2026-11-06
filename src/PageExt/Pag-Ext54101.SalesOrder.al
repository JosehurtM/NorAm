pageextension 54101 SalesOrder extends "Sales Order"
{
    layout
    {

        modify(Control297)  // Este es el grupo que contiene el campo Ship-to County
        {
            Visible = true;
        }

        modify("Ship-to County")
        {
            Visible = true;
            ApplicationArea = all;
        }
    }
    actions
    {
        modify(ProformaInvoice)
        {
            Visible = false;
        }

        addafter(ProformaInvoice)
        {
            action(CommercialInvoice)
            {
                ApplicationArea = Basic, Suite;
                Caption = 'Commercial Invoice';
                Ellipsis = true;
                Image = ViewPostedOrder;
                ToolTip = 'View or print the Commercial Invoice.';

                trigger OnAction()
                begin
                    PrintProformaSalesInvoice(Rec);
                end;
            }
        }

        // Luego, añadimos la referencia en el área promocionada
        addafter("Work Order_Promoted")
        {
            actionref(CommercialInvoiceRef; CommercialInvoice)
            {
            }
        }

        // Facturas sin registrar del pedido: abrir las que existen o crear una con lo enviado (codeunit 54122).
        addlast("P&osting")
        {
            action(OpenInvoice)
            {
                ApplicationArea = Basic, Suite;
                Caption = 'Open Invoice';
                Image = Invoice;
                ToolTip = 'Open the unposted sales invoice for this order. If there is more than one, open the list of them.';

                trigger OnAction()
                var
                    SalesOrderInvoice: Codeunit "Sales Order Invoice MSCE";
                begin
                    SalesOrderInvoice.OpenInvoice(Rec);
                end;
            }
            action(CreateInvoice)
            {
                ApplicationArea = Basic, Suite;
                Caption = 'Create Invoice';
                Image = NewSalesInvoice;
                ToolTip = 'Create a sales invoice with everything shipped that is not yet invoiced or on another unposted invoice, with the order number filled in, so you can review it before posting.';

                trigger OnAction()
                var
                    SalesOrderInvoice: Codeunit "Sales Order Invoice MSCE";
                begin
                    SalesOrderInvoice.CreateInvoice(Rec);
                end;
            }
        }

        // Grupo propio junto a Posting, no dentro del split button.
        addafter(Category_Category6)
        {
            group(Category_InvoiceMSCE)
            {
                Caption = 'Invoice';

                actionref(OpenInvoiceRef; OpenInvoice)
                {
                }
                actionref(CreateInvoiceRef; CreateInvoice)
                {
                }
            }
        }
    }


    procedure PrintProformaSalesInvoice(SalesHeader: Record "Sales Header")
    var
        ReportSelections: Record "Report Selections";
    begin
        SalesHeader.SetRecFilter();
        ReportSelections.PrintForCust(
            ReportSelections.Usage::"Pro Forma S. Invoice", SalesHeader, SalesHeader.FieldNo("Bill-to Customer No."));
    end;

}
