pageextension 51100 "IWX OFW Order Worksheet Ext" extends "IWX OFW Order Worksheet"
{
    layout
    {
        addfirst(Content)
        {
            group(SelectedOrderCountGroup)
            {
                Caption = 'Selection';

                field(SelectedOrderCount; SelectedOrderCount)
                {
                    ApplicationArea = All;
                    Caption = 'Selected Order Count';
                    Editable = false;

                    trigger OnDrillDown()
                    begin
                        UpdateSelectedOrderCount();
                    end;
                }
            }
        }
    }

    actions
    {
        modify(acCreatePicks_Promoted)
        {
            Visible = false;
        }

        modify(acSendToWorksheet_Promoted)
        {
            Visible = false;
        }

        modify(acSendToMovement_Promoted)
        {
            Visible = false;
        }

        addlast(Category_Process)
        {
            actionref(AdvancedLineFilter_Promoted; acAdvancedLineFilter)
            {
            }
        }

        addfirst(Processing)
        {
            action(RefreshSelectedOrderCount)
            {
                ApplicationArea = All;
                Caption = 'Refresh Selected Order Count';
                Image = Refresh;

                trigger OnAction()
                begin
                    UpdateSelectedOrderCount();
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        UpdateSelectedOrderCount();
    end;

    var
        SelectedOrderCount: Integer;
        SelectedOrders: Record "IWX OFW Outbound Header Buffer" temporary;

    local procedure UpdateSelectedOrderCount()
    var
        OrderKeys: Dictionary of [Text, Integer];
        OrderKey: Text;
    begin
        SelectedOrders.Copy(Rec, true);
        CurrPage.SetSelectionFilter(SelectedOrders);

        SelectedOrderCount := 0;
        if SelectedOrders.FindSet() then
            repeat
                OrderKey := Format(SelectedOrders."Document Type") + '|' + SelectedOrders."Document No.";
                if not OrderKeys.ContainsKey(OrderKey) then begin
                    OrderKeys.Add(OrderKey, 1);
                    SelectedOrderCount += 1;
                end;
            until SelectedOrders.Next() = 0;
    end;
}
