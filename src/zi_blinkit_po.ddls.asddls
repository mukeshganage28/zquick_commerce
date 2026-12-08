@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit Purchase Order Interface'
@Metadata.ignorePropagatedAnnotations: true

define root view entity ZI_BLINKIT_PO
  as select from zblinkit_po
{
  key po_number             as PoNumber,
  key item_id               as ItemId,

      buyer_dest_city       as BuyerDestCity,
      buyer_dest_country    as BuyerDestCountry,
      buyer_dest_line1      as BuyerDestLine1,
      buyer_dest_line2      as BuyerDestLine2,
      buyer_dest_postal_code as BuyerDestPostalCode,
      buyer_dest_state      as BuyerDestState,

      buyer_gstin           as BuyerGstin,
      buyer_name            as BuyerName,

      buyer_reg_city        as BuyerRegCity,
      buyer_reg_country     as BuyerRegCountry,
      buyer_reg_line1       as BuyerRegLine1,
      buyer_reg_line2       as BuyerRegLine2,
      buyer_reg_postal_code as BuyerRegPostalCode,
      buyer_reg_state       as BuyerRegState,

      delivery_date         as DeliveryDate,
      expiry_date           as ExpiryDate,
      issue_date            as IssueDate,
      outlet_id             as OutletId,

      supplier_gstin        as SupplierGstin,
      supplier_name         as SupplierName,
      supplier_pan          as SupplierPan,

      total_amount          as TotalAmount,
      total_qty             as TotalQty,
      total_sku             as TotalSku,

      vendor_id             as VendorId,

      basic_price           as BasicPrice,
      hsn_code              as HsnCode,

      cess_percentage       as CessPercentage,
      cgst_percentage       as CgstPercentage,
      igst_percentage       as IgstPercentage,
      sgst_percentage       as SgstPercentage,

      units_ordered         as UnitsOrdered
}
