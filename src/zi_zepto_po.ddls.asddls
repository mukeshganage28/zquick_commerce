@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto Purchase Order Interface'
@Metadata.ignorePropagatedAnnotations: true

define root view entity ZI_ZEPTO_PO
  as select from zzepto_po
{
  key po_code                as PoCode,
  key sku_code               as SkuCode,

      expiry_date            as ExpiryDate,
      status                 as Status,
      delivery_date          as DeliveryDate,
      order_date             as OrderDate,
      pdf_file_name          as PdfFileName,

      entity_name            as EntityName,

      vendor_code            as VendorCode,
      vendor_name            as VendorName,

      to_store_code          as ToStoreCode,
      to_store_name          as ToStoreName,

      store_address          as StoreAddress,
      vendor_address         as VendorAddress,
      vendor_pin_code        as VendorPinCode,
      store_billing_address  as StoreBillingAddress,
      store_shipping_address as StoreShippingAddress,

      entity_pan             as EntityPan,
      vendor_pan             as VendorPan,
      entity_gstin           as EntityGstin,
      vendor_gstin           as VendorGstin,
      is_interstate          as IsInterstate,

      total_qty              as TotalQty,

      product_name           as ProductName,
      brand_name             as BrandName,
      quantity               as Quantity,
      ean                    as Ean,
      mrp                    as Mrp,
      cost_price             as CostPrice,

      margin                 as Margin,
      dispatch_margin        as DispatchMargin,
      outbound_margin        as OutboundMargin,
      holding_margin         as HoldingMargin,
      bfd_margin             as BfdMargin,

      hsn_code               as HsnCode,
      hsn_text               as HsnText,

      igst_percentage        as IgstPercentage,
      cgst_percentage        as CgstPercentage,
      sgst_percentage        as SgstPercentage,
      cess_percentage        as CessPercentage,
      absolute_cess          as AbsoluteCess,

      total_amount           as TotalAmount,
      tax_exclusive_cost     as TaxExclusiveCost,

      expiring_url_for_po_pdf as ExpiringUrlForPoPdf
}
