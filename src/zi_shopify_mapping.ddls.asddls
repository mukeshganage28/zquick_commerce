@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Shopify Order mapping- Interface View'
define root view entity ZI_SHOPIFY_MAPPING
  as select from    zshopify_order  as ord

  // JOINS: lookups driven by an order field
    left outer join zdb_ordtype_map as otyp on  otyp.channel = 'SHOPIFY'
                                            and otyp.method  = ord.method

    left outer join zdb_matl_map    as matl on  matl.channel       = 'SHOPIFY'
                                            and matl.channel_matnr = ord.sku

  // ASSOCIATIONS: lookups driven by the hardcoded values
  ////  association [0..1] to zdb_slsarea_map as _SalesArea
  ////    on  _SalesArea.channel   = $projection.Channel
  ////    and _SalesArea.sales_org = $projection.SalesOrg
  association [0..1] to zdb_slsarea_map as _SalesArea on  _SalesArea.channel   = 'SHOPIFY'
                                                      and _SalesArea.sales_org = '1000'

  ////  association [0..1] to zdb_plant_map as _Plant
  ////    on  _Plant.company_code = $projection.CompanyCode
  ////    and _Plant.sales_org    = $projection.SalesOrg
  ////    and _Plant.channel      = $projection.Channel
  ////    and _Plant.plant_code   = $projection.PlantCode
  association [0..1] to zdb_plant_map   as _Plant     on  _Plant.company_code = '1000'
                                                      and _Plant.sales_org    = '1000'
                                                      and _Plant.channel      = 'SHOPIFY'
                                                      and _Plant.plant_code   = 'WH-Bhiwandi'


  ////  association [0..1] to zdb_cust_map as _Customer
  ////    on  _Customer.company_code  = $projection.CompanyCode
  ////    and _Customer.sales_org     = $projection.SalesOrg
  ////    and _Customer.channel       = $projection.Channel
  ////    and _Customer.customer_code = $projection.CustomerCode
  association [0..1] to zdb_cust_map    as _Customer  on  _Customer.company_code  = '1000'
                                                      and _Customer.sales_org     = '1000'
                                                      and _Customer.channel       = 'SHOPIFY'
                                                      and _Customer.customer_code = 'PREPAID-DISCOUNT'

{
  key ord.uuid                                    as Uuid,

      // Hardcoded values (replace later with real source fields)
//      cast( 'SHOPIFY'          as abap.char(20) ) as Channel,
      cast( 'SHOPIFY'          as abap.char(20) ) as Channel,
      cast( '1000'             as abap.char(4)  ) as CompanyCode,
      cast( '1000'             as abap.char(4)  ) as SalesOrg,
      cast( 'WH-Bhiwandi'      as abap.char(50) ) as PlantCode,
      cast( 'PREPAID-DISCOUNT' as abap.char(50) ) as CustomerCode,

      // Order header
      ord.id                                      as ShopifyId,
      ord.order_number                            as OrderNumber,
      ord.confirmation_number                     as ConfirmationNumber,
      ord.created_at                              as CreatedAt,
      ord.cancelled_at                            as CancelledAt,
      ord.cancel_reason                           as CancelReason,
      ord.updated_date                            as UpdatedDate,
      ord.updated_time                            as UpdatedTime,
      ord.tags                                    as Tags,
      ord.method                                  as Method,

      // Amounts
      ord.current_subtotal_price                  as CurrentSubtotalPrice,
      ord.current_total_discounts                 as CurrentTotalDiscounts,
      ord.current_total_tax                       as CurrentTotalTax,
      ord.total_line_items_price                  as TotalLineItemsPrice,
      ord.total_shipping_amount                   as TotalShippingAmount,
      ord.tax_line_title                          as TaxLineTitle,

      // Line item
      ord.line_item_id                            as LineItemId,
      ord.line_item_quantity                      as LineItemQuantity,
      ord.line_item_fulfillable_qty               as LineItemFulfillableQty,
      ord.product_id                              as ProductId,
      ord.sku                                     as Sku,

      // Customer
      ord.customer_email                          as CustomerEmail,
      ord.customer_phone                          as CustomerPhone,

      // Billing
      ord.billing_name                            as BillingName,
      ord.billing_address1                        as BillingAddress1,
      ord.billing_city                            as BillingCity,
      ord.billing_zip                             as BillingZip,
      ord.billing_province_code                   as BillingProvinceCode,
      ord.billing_country_code                    as BillingCountryCode,
      ord.billing_phone                           as BillingPhone,

      // Shipping
      ord.shipping_name                           as ShippingName,
      ord.shipping_address1                       as ShippingAddress1,
      ord.shipping_city                           as ShippingCity,
      ord.shipping_zip                            as ShippingZip,
      ord.shipping_province_code                  as ShippingProvinceCode,
      ord.shipping_country_code                   as ShippingCountryCode,
      ord.shipping_phone                          as ShippingPhone,

      // Customer default address
      ord.cust_def_name                           as CustDefName,
      ord.cust_def_address1                       as CustDefAddress1,
      ord.cust_def_city                           as CustDefCity,
      ord.cust_def_zip                            as CustDefZip,
      ord.cust_def_province_code                  as CustDefProvinceCode,
      ord.cust_def_country_code                   as CustDefCountryCode,
      ord.cust_def_phone                          as CustDefPhone,

      // SAP result
      ord.sales_order                             as SalesOrder,
      ord.so_status                               as SoStatus,
      ord.so_message                              as SoMessage,
      // Which action applies to this row
      cast(
        case
          when ord.sales_order =  '' and ord.cancelled_at is initial
            then 'CREATE'
          when ord.sales_order <> '' and ord.cancelled_at is not initial
               and ord.so_status <> 'C'
            then 'CANCEL'
          when ord.sales_order <> '' and ord.cancelled_at is initial
               and ord.so_status = 'U'
            then 'UPDATE'
          when ord.sales_order <> '' and ord.cancelled_at is initial
               and ord.so_status = 'S'
            then 'EDIT'
          else 'NONE'
        end as zde_shopify_action )               as ActionCategory,

      cast(
      case
       when ord.sales_order =  '' and ord.cancelled_at is initial
         then 'Create'
       when ord.sales_order <> '' and ord.cancelled_at is not initial
            and ord.so_status <> 'C'
         then 'Cancel'
       when ord.sales_order <> '' and ord.cancelled_at is initial
            and ord.so_status = 'U'
         then 'Update'
       when ord.sales_order <> '' and ord.cancelled_at is initial
            and ord.so_status = 'S'
         then 'Edit'
       else 'None'
      end as abap.char(10) )                      as ActionText,

      // Mapped values: joins
      otyp.sales_order_type                       as SalesOrderType,
      matl.sap_matnr                              as SapMaterial,

      // Mapped values: associations
      _SalesArea.distr_channel                    as DistrChannel,
      _SalesArea.division                         as Division,
      _Plant.sap_plant                            as SapPlant,
      _Customer.sap_customer                      as SapCustomer,

      _SalesArea,
      _Plant,
      _Customer
}
