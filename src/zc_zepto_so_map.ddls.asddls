@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto PO to Sales Order Mapp Consumption View'
@Metadata.allowExtensions: true
define root view entity ZC_ZEPTO_SO_MAP
  provider contract transactional_query
  as projection on ZI_ZEPTO_SO_MAP
{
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
      Attachment,
      MimeType,
      FileName
}
