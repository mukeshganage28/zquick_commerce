@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto PO Items - Interface View'
@Search.searchable: true
define view entity ZI_ZEPTO_ITEM
  as select from zzepto_po as Zepto

  left outer join zdb_slsarea_map as _SlsArea
    on _SlsArea.channel = 'ZEPTO'

  left outer join zdb_cust_map as _CustMap
    on  _CustMap.company_code  = '1000'
    and _CustMap.sales_org     = _SlsArea.sales_org
    and _CustMap.channel       = 'ZEPTO'
    and _CustMap.customer_code = Zepto.to_store_code

  left outer join zdb_matl_map as _MatlMap
    on  _MatlMap.channel       = 'ZEPTO'
    and _MatlMap.channel_matnr = Zepto.sku_code

  left outer join zdb_plant_map as _PlantMap
    on  _PlantMap.company_code = '1000'
    and _PlantMap.sales_org    = _SlsArea.sales_org
    and _PlantMap.channel      = 'ZEPTO'
    and _PlantMap.plant_code   = Zepto.vendor_code

  left outer join zdb_ordtype_map as _OrdType
    on  _OrdType.channel = 'ZEPTO'
    and _OrdType.method  = 'STANDARD'

  association to parent ZI_ZEPTO_HDR as _Header
    on $projection.ExportId = _Header.ExportId
{
  key cast( 'ZEPTO' as abap.char(10) ) as ExportId,
  @Search.defaultSearchElement: true
  key Zepto.po_code                    as PoCode,
  
  @Search.defaultSearchElement: true
  key Zepto.sku_code                   as SkuCode,

      _OrdType.sales_order_type        as SalesOrderType,
      _SlsArea.sales_org               as SalesOrg,
      _SlsArea.distr_channel           as DistrChannel,
      _SlsArea.division                as Division,
      _CustMap.sap_customer            as SoldToParty,
      Zepto.delivery_date              as DeliveryDate,
      Zepto.order_date                 as OrderDate,

      _MatlMap.sap_matnr               as SapMaterial,
      Zepto.ean                        as Ean,
      Zepto.quantity                   as Quantity,
      _PlantMap.sap_plant              as SapPlant,
      Zepto.tax_exclusive_cost         as TaxExclusiveCost,
      Zepto.cost_price                 as CostPrice,
      
      @Search.defaultSearchElement: true
      Zepto.status                     as Status,
      Zepto.to_store_code              as StoreCode,
      Zepto.to_store_name              as StoreName,
      Zepto.vendor_code                as VendorCode,
      Zepto.product_name               as ProductName,
      Zepto.mrp          as Mrp,
      Zepto.margin       as Margin,
      Zepto.expiry_date  as ExpiryDate,

      _Header
}
