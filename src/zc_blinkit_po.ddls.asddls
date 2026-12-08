@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit Purchase Order Projection'
@Metadata.ignorePropagatedAnnotations: true

define root view entity ZC_BLINKIT_PO
  provider contract transactional_query
  as projection on ZI_BLINKIT_PO
{
  key PoNumber,
  key ItemId,

      BuyerDestCity,
      BuyerDestCountry,
      BuyerDestLine1,
      BuyerDestLine2,
      BuyerDestPostalCode,
      BuyerDestState,

      BuyerGstin,
      BuyerName,

      BuyerRegCity,
      BuyerRegCountry,
      BuyerRegLine1,
      BuyerRegLine2,
      BuyerRegPostalCode,
      BuyerRegState,

      DeliveryDate,
      ExpiryDate,
      IssueDate,
      OutletId,

      SupplierGstin,
      SupplierName,
      SupplierPan,

      TotalAmount,
      TotalQty,
      TotalSku,

      VendorId,

      BasicPrice,
      HsnCode,

      CessPercentage,
      CgstPercentage,
      IgstPercentage,
      SgstPercentage,

      UnitsOrdered
}
