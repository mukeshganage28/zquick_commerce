@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Shopify Order - Consumption View'
@Metadata.allowExtensions: true
@UI.headerInfo: { typeName: 'Shopify Order', typeNamePlural: 'Shopify Orders',
                  title: { type: #STANDARD, value: 'OrderNumber' } }
define root view entity ZC_SHOPIFY_mapping
  provider contract transactional_query
  as projection on ZI_SHOPIFY_MAPPING
{
      @UI.hidden: true
  key Uuid,

      @UI: { lineItem: [ { position: 10 },
                         { type: #FOR_ACTION, dataAction: 'createSalesOrder',
                           label: 'Create Sales Order' } ],
             selectionField: [{ position: 10 }] }
      OrderNumber,
      @UI.lineItem: [{ position: 20 }]
      LineItemId,
      @UI: { lineItem: [{ position: 30 }], selectionField: [{ position: 20 }] }
      Sku,
      @UI.lineItem: [{ position: 40 }]
      LineItemQuantity,
      @UI.lineItem: [{ position: 50 }]
      Method,
      @UI.lineItem: [{ position: 60 }]
      SalesOrderType,
      @UI.lineItem: [{ position: 70 }]
      SapMaterial,
      @UI.lineItem: [{ position: 80 }]
      SapCustomer,
      @UI.lineItem: [{ position: 90 }]
      SapPlant,
      @UI.lineItem: [{ position: 100 }]
      SalesOrg,
      @UI.lineItem: [{ position: 110 }]
      DistrChannel,
      @UI.lineItem: [{ position: 120 }]
      Division,
      @UI: { lineItem: [{ position: 130 }], selectionField: [{ position: 30 }] }
      SalesOrder,
      @UI: { lineItem: [{ position: 140 }], selectionField: [{ position: 40 }] }
      SoStatus,
      @UI.lineItem: [{ position: 150 }]
      SoMessage,
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_SHOPIFY_ACTION_VH', element: 'ActionCode' } }]
      @Consumption.filter: { selectionType: #SINGLE,
                             multipleSelections: false,
                             mandatory: true,
                             defaultValue: 'CREATE' }
      @ObjectModel.text.element: [ 'ActionText' ]
      @UI.textArrangement: #TEXT_ONLY
      ActionCategory,
      ActionText,

      Channel,
      CompanyCode,
      PlantCode,
      CustomerCode,
      ShopifyId,
      ConfirmationNumber,
      CreatedAt,
      CancelledAt,
      CancelReason,
      UpdatedDate,
      UpdatedTime,
      Tags,
      CurrentSubtotalPrice,
      CurrentTotalDiscounts,
      CurrentTotalTax,
      TotalLineItemsPrice,
      TotalShippingAmount,
      TaxLineTitle,
      LineItemFulfillableQty,
      ProductId,
      CustomerEmail,
      CustomerPhone,
      BillingName,
      BillingAddress1,
      BillingCity,
      BillingZip,
      BillingProvinceCode,
      BillingCountryCode,
      BillingPhone,
      ShippingName,
      ShippingAddress1,
      ShippingCity,
      ShippingZip,
      ShippingProvinceCode,
      ShippingCountryCode,
      ShippingPhone,
      CustDefName,
      CustDefAddress1,
      CustDefCity,
      CustDefZip,
      CustDefProvinceCode,
      CustDefCountryCode,
      CustDefPhone
}
