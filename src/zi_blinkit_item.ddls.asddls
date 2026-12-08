@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit PO Items - Interface View'
@Search.searchable: true
define view entity ZI_BLINKIT_ITEM
  as select from zblinkit_po as Blinkit

  left outer join zdb_slsarea_map as _SlsArea
    on _SlsArea.channel = 'BLINKIT'

  left outer join zdb_cust_map as _CustMap
    on  _CustMap.company_code  = '1000'
    and _CustMap.sales_org     = _SlsArea.sales_org
    and _CustMap.channel       = 'BLINKIT'
    and _CustMap.customer_code = Blinkit.outlet_id

  left outer join zdb_matl_map as _MatlMap
    on  _MatlMap.channel       = 'BLINKIT'
    and _MatlMap.channel_matnr = Blinkit.item_id

  left outer join zdb_plant_map as _PlantMap
    on  _PlantMap.company_code = '1000'
    and _PlantMap.sales_org    = _SlsArea.sales_org
    and _PlantMap.channel      = 'BLINKIT'
    and _PlantMap.plant_code   = Blinkit.vendor_id

  left outer join zdb_ordtype_map as _OrdType
    on  _OrdType.channel = 'BLINKIT'
    and _OrdType.method  = 'STANDARD'

  association to parent ZI_BLINKIT_HDR as _Header
    on $projection.ExportId = _Header.ExportId
{
  key cast( 'BLINKIT' as abap.char(10) ) as ExportId,

  @Search.defaultSearchElement: true
  key Blinkit.po_number                  as PoNumber,

  @Search.defaultSearchElement: true
  key Blinkit.item_id                    as ItemId,

      _OrdType.sales_order_type          as SalesOrderType,
      _SlsArea.sales_org                 as SalesOrg,
      _SlsArea.distr_channel             as DistrChannel,
      _SlsArea.division                  as Division,
      _CustMap.sap_customer              as SoldToParty,
      Blinkit.delivery_date              as DeliveryDate,
      Blinkit.issue_date                 as IssueDate,
      Blinkit.expiry_date                as ExpiryDate,

      _MatlMap.sap_matnr                 as SapMaterial,
      Blinkit.units_ordered              as UnitsOrdered,
      _PlantMap.sap_plant                as SapPlant,
      Blinkit.basic_price                as BasicPrice,
      Blinkit.hsn_code                   as HsnCode,
      Blinkit.total_amount               as TotalAmount,

      @Search.defaultSearchElement: true
      Blinkit.outlet_id                  as OutletId,
      Blinkit.vendor_id                  as VendorId,
      Blinkit.buyer_name                 as BuyerName,
      Blinkit.buyer_dest_city            as DestCity,
      Blinkit.status      as Status,
      Blinkit.sales_order as SalesOrder,

      _Header
}
