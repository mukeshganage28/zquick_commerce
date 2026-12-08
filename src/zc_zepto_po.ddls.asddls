@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto Purchase Order Projection'
@Metadata.ignorePropagatedAnnotations: true

define root view entity ZC_ZEPTO_PO
  provider contract transactional_query
  as projection on ZI_ZEPTO_PO
{
  key PoCode,
  key SkuCode,

      ExpiryDate,
      Status,
      DeliveryDate,
      OrderDate,
      PdfFileName,

      EntityName,

      VendorCode,
      VendorName,

      ToStoreCode,
      ToStoreName,

      StoreAddress,
      VendorAddress,
      VendorPinCode,
      StoreBillingAddress,
      StoreShippingAddress,

      EntityPan,
      VendorPan,
      EntityGstin,
      VendorGstin,
      IsInterstate,

      TotalQty,

      ProductName,
      BrandName,
      Quantity,
      Ean,
      Mrp,
      CostPrice,

      Margin,
      DispatchMargin,
      OutboundMargin,
      HoldingMargin,
      BfdMargin,

      HsnCode,
      HsnText,

      IgstPercentage,
      CgstPercentage,
      SgstPercentage,
      CessPercentage,
      AbsoluteCess,

      TotalAmount,
      TaxExclusiveCost,

      ExpiringUrlForPoPdf
}
