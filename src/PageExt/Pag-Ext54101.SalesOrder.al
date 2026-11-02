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

        // Factura sin registrar con lo enviado y el numero del pedido (codeunit 54122).
        addlast("P&osting")
        {
            action(CreateInvoice)
            {
                ApplicationArea = Basic, Suite;
                Caption = 'Create Invoice';
                Image = NewSalesInvoice;
                ToolTip = 'Create a sales invoice with everything shipped and not yet invoiced on this order, with the order number filled in, so you can review it before posting.';

                trigger OnAction()
                var
                    SalesOrderInvoice: Codeunit "Sales Order Invoice MSCE";
                begin
                    SalesOrderInvoice.CreateInvoice(Rec);
                end;
            }
        }

        // Boton propio junto a Posting, no dentro del split button.
        addafter(Category_Category6)
        {
            actionref(CreateInvoiceRef; CreateInvoice)
            {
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
