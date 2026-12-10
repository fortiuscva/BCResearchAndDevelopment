pageextension 51101 "HMX OFW Lines Ext" extends "IWX OFW Order Worksheet Lines"
{
    layout
    {
        modify("HMX Bin Code")
        {
            Visible = false;
        }

        addafter(fldDescription)
        {
            field(HMXBinCode; Rec."HMX Bin Code")
            {
                ApplicationArea = All;
                Caption = 'Bin Code';
                Editable = (Rec."Document Type" = Rec."Document Type"::"Sales Order") and (Rec."Assembly Order No." = '');

                trigger OnLookup(var Text: Text): Boolean
                var
                    BinContent: Record "Bin Content";
                    BinContentsList: Page "Bin Contents List";
                begin
                    if not IsEligibleForBinChange() then
                        exit(true);

                    BinContent.SetRange("Location Code", Rec."Location Code");
                    BinContent.SetRange("Item No.", Rec."Item No.");
                    BinContent.SetRange("Variant Code", Rec."Variant Code");
                    BinContent.SetFilter("Quantity (Base)", '>%1', 0);

                    BinContentsList.SetTableView(BinContent);
                    BinContentsList.LookupMode(true);
                    if BinContentsList.RunModal() = Action::LookupOK then begin
                        BinContentsList.GetRecord(BinContent);
                        Text := BinContent."Bin Code";
                    end;

                    exit(true);
                end;

                trigger OnValidate()
                var
                    OFWBinCodeManagement: Codeunit "OFW Bin Code Management";
                begin
                    if not IsEligibleForBinChange() then
                        Error(BinChangeNotAllowedErr);

                    OFWBinCodeManagement.UpdateSalesLineBinCode(Rec."Document No.", Rec."Line No.", Rec."HMX Bin Code");
                end;
            }
        }
    }

    local procedure IsEligibleForBinChange(): Boolean
    var
        SalesLine: Record "Sales Line";
    begin
        if (Rec."Document Type" <> Rec."Document Type"::"Sales Order") or (Rec."Assembly Order No." <> '') then
            exit(false);

        if not SalesLine.Get(SalesLine."Document Type"::Order, Rec."Document No.", Rec."Line No.") then
            exit(false);

        exit(SalesLine."Qty. to Assemble to Order" = 0);
    end;

    var
        BinChangeNotAllowedErr: Label 'Bin Code changes are not supported for assemble-to-order or non-sales-order lines.';
}
