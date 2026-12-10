codeunit 51100 "OFW Bin Code Management"
{
    procedure UpdateSalesLineBinCode(DocumentNo: Code[20]; LineNo: Integer; BinCode: Code[20])
    var
        SalesHeader: Record "Sales Header";
        SalesLine: Record "Sales Line";
    begin
        if not SalesLine.Get(SalesLine."Document Type"::Order, DocumentNo, LineNo) then
            Error(SalesLineNotFoundErr, DocumentNo, LineNo);

        if SalesLine."Qty. to Assemble to Order" > 0 then
            Error(AssemblyBinNotSupportedErr);

        if not SalesHeader.Get(SalesHeader."Document Type"::Order, DocumentNo) then
            Error(SalesHeaderNotFoundErr, DocumentNo);

        if (SalesLine."Bin Code" <> BinCode) and (SalesHeader.Status <> SalesHeader.Status::Open) then
            Error(ReopenOrderErr, DocumentNo);

        if BinCode <> '' then
            ValidateBinInventory(SalesLine, BinCode);

        if SalesLine."Bin Code" = BinCode then
            exit;

        SalesLine.Validate("Bin Code", BinCode);
        SalesLine.Modify(true);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"IWX OFW Order Mgmt.", 'OnBeforeInsertSalesLine', '', false, false)]
    local procedure PopulateOutboundLineBinCode(var precOutboundLineBuffer: Record "IWX OFW Outbound Line Buffer"; precOutboundHeaderBuffer: Record "IWX OFW Outbound Header Buffer"; precSalesLine: Record "Sales Line"; precSalesHeader: Record "Sales Header"; precWhseShipHeader: Record "Warehouse Shipment Header")
    begin
        if precOutboundHeaderBuffer."Document Type" <> precOutboundHeaderBuffer."Document Type"::"Sales Order" then
            exit;

        if (precOutboundLineBuffer."Assembly Order No." <> '') or (precSalesLine."Qty. to Assemble to Order" > 0) then
            exit;

        precOutboundLineBuffer."HMX Bin Code" := precSalesLine."Bin Code";
    end;

    local procedure ValidateBinInventory(SalesLine: Record "Sales Line"; BinCode: Code[20])
    var
        BinContent: Record "Bin Content";
        QuantityAvailableToTake: Decimal;
    begin
        if BinCode = '' then
            exit;

        BinContent.SetRange("Location Code", SalesLine."Location Code");
        BinContent.SetRange("Bin Code", BinCode);
        BinContent.SetRange("Item No.", SalesLine."No.");
        BinContent.SetRange("Variant Code", SalesLine."Variant Code");

        if BinContent.FindSet() then
            repeat
                QuantityAvailableToTake += BinContent.CalcQtyAvailToTake(0);
            until BinContent.Next() = 0;

        if QuantityAvailableToTake < SalesLine."Qty. to Ship (Base)" then
            Error(InsufficientBinInventoryErr, BinCode, QuantityAvailableToTake, SalesLine."No.", SalesLine."Qty. to Ship (Base)");
    end;

    var
        AssemblyBinNotSupportedErr: Label 'Bin Code changes are not supported for assemble-to-order lines.';
        InsufficientBinInventoryErr: Label 'Bin %1 has %2 base units available to take for item %3, but the sales line requires %4 base units.';
        ReopenOrderErr: Label 'Reopen sales order %1 before changing its bin code.';
        SalesHeaderNotFoundErr: Label 'Sales order %1 no longer exists.';
        SalesLineNotFoundErr: Label 'Sales order %1 line %2 no longer exists.';
}
