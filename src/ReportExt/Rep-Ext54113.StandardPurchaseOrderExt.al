// Purchase Order en Word (PurchaseOrderExt.docx). El layout esta hecho sobre el reporte 1322, no sobre el
// 10122 "Purchase Order" que extiende la 54101 con RDLC: para que se use, Report Selections > Purchase >
// Order debe apuntar al 1322 (en la localizacion US apunta por defecto al 10122).
reportextension 54113 "Standard Purchase Order Ext" extends "Standard Purchase - Order"
{
    dataset
    {
        // Columna Description 2 del layout, en el lugar de Unit. Sufijo MSCE para no chocar con columnas
        // de otras extensiones instaladas (la "Report - Desc 2" de Bond agrega Description 2 a reportes base).
        add("Purchase Line")
        {
            column(Desc2_PurchLine_MSCE; "Description 2") { }
            column(Desc2_PurchLine_MSCE_Lbl; FieldCaption("Description 2")) { }
        }
    }

    rendering
    {
        layout("WORD-MscloudExperts")
        {
            Type = WORD;
            LayoutFile = './src/ReportExt/PurchaseOrderExt.docx';
        }
    }
}
