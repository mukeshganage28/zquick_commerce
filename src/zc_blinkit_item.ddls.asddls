@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit PO Items - Consumption View'
@Metadata.allowExtensions: true
@Search.searchable: true
define view entity ZC_BLINKIT_ITEM
  as projection on ZI_BLINKIT_ITEM
{
  key ExportId,
  key PoNumber,
  key ItemId,
      SalesOrderType,
      SalesOrg,
      DistrChannel,
      Division,
      SoldToParty,
      DeliveryDate,
      IssueDate,
      ExpiryDate,
      SapMaterial,
      UnitsOrdered,
      SapPlant,
      BasicPrice,
      HsnCode,
      TotalAmount,
      OutletId,
      VendorId,
      BuyerName,
      DestCity,
      Status,
    SalesOrder,

      _Header : redirected to parent ZC_BLINKIT_HDR
}
