@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto PO Items - Consumption View'
@Metadata.allowExtensions: true
@Search.searchable: true
define view entity ZC_ZEPTO_ITEM
  as projection on ZI_ZEPTO_ITEM
{
  key ExportId,
  key PoCode,
  key SkuCode,
      SalesOrderType,
      SalesOrg,
      DistrChannel,
      Division,
      SoldToParty,
      DeliveryDate,
      OrderDate,
      SapMaterial,
      Ean,
      Quantity,
      SapPlant,
      TaxExclusiveCost,
      CostPrice,
      Status,
      StoreCode,
      StoreName,
      VendorCode,
      ProductName,
      Mrp,
      Margin,
        ExpiryDate,

      _Header : redirected to parent ZC_ZEPTO_HDR
}
