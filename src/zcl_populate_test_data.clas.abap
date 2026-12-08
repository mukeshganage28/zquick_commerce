CLASS zcl_populate_test_data DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.

CLASS zcl_populate_test_data IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    DATA(lv_now)   = cl_abap_context_info=>get_system_time( ).
    DATA(lv_utc)   = utclong_current( ).

    " 1. Sales Area Mapping
    DATA lt_slsarea TYPE STANDARD TABLE OF zdb_slsarea_map WITH EMPTY KEY.
    lt_slsarea = VALUE #(
      ( channel = 'SHOPIFY' sales_org = '1000' distr_channel = '10' division = '00' )
      ( channel = 'ZEPTO'   sales_org = '1000' distr_channel = '10' division = '00' )
    ).
    MODIFY zdb_slsarea_map FROM TABLE @lt_slsarea.

    " 2. Customer Mapping
    DATA lt_cust TYPE STANDARD TABLE OF zdb_cust_map WITH EMPTY KEY.
    lt_cust = VALUE #(
      ( company_code = '1000' sales_org = '1000' channel = 'SHOPIFY' customer_code = 'PREPAID-DISCOUNT' sap_customer = '1000002' )
      ( company_code = '1000' sales_org = '1000' channel = 'ZEPTO'   customer_code = 'ZEP-MUM-01'       sap_customer = '1000002' )
      ( company_code = '1000' sales_org = '1000' channel = 'ZEPTO'   customer_code = 'ZEP-BLR-02'       sap_customer = '1000003' )
    ).
    MODIFY zdb_cust_map FROM TABLE @lt_cust.

    " 3. Material Mapping
    DATA lt_matl TYPE STANDARD TABLE OF zdb_matl_map WITH EMPTY KEY.
    lt_matl = VALUE #(
      ( channel = 'SHOPIFY' channel_matnr = 'SHP-SKU-001' sap_matnr = 'SNK-CHP-CTM-040-05' )
      ( channel = 'SHOPIFY' channel_matnr = 'SHP-SKU-002' sap_matnr = 'SNK-CHP-CTM-040-01' )
      ( channel = 'ZEPTO'   channel_matnr = 'ZEP-SKU-001' sap_matnr = 'SNK-CHP-CTM-040-05' )
      ( channel = 'ZEPTO'   channel_matnr = 'ZEP-SKU-002' sap_matnr = 'SNK-CHP-CTM-040-01' )
    ).
    MODIFY zdb_matl_map FROM TABLE @lt_matl.

    " 4. Plant Mapping
    DATA lt_plant TYPE STANDARD TABLE OF zdb_plant_map WITH EMPTY KEY.
    lt_plant = VALUE #(
      ( company_code = '1000' sales_org = '1000' channel = 'SHOPIFY' plant_code = 'WH-Bhiwandi' sap_plant = '02SY' )
      ( company_code = '1000' sales_org = '1000' channel = 'ZEPTO'   plant_code = 'VEND-001'    sap_plant = '02SY' )
    ).
    MODIFY zdb_plant_map FROM TABLE @lt_plant.

    " 5. Order Type Mapping
    DATA lt_ordtype TYPE STANDARD TABLE OF zdb_ordtype_map WITH EMPTY KEY.
    lt_ordtype = VALUE #(
      ( channel = 'SHOPIFY' method = 'PREPAID'  sales_order_type = 'OR' )
      ( channel = 'SHOPIFY' method = 'COD'      sales_order_type = 'OR' )
      ( channel = 'ZEPTO'   method = 'STANDARD' sales_order_type = 'OR' )
    ).
    MODIFY zdb_ordtype_map FROM TABLE @lt_ordtype.

    " 6. Shopify Dummy Orders (2 orders: Order 1001 with 2 items, Order 1002 with 1 item)
    DATA lt_shopify TYPE STANDARD TABLE OF zshopify_order WITH EMPTY KEY.
    lt_shopify = VALUE #(
      ( uuid                      = '00000000000000000000000000000001'
        id                        = '50000000000000001001'
        created_at                = lv_utc
        updated_date              = lv_today
        updated_time              = lv_now
        confirmation_number       = 'CONF1001'
        order_number              = '0000001001'
        method                    = 'PREPAID'
        line_item_id              = '90000000000000000001'
        product_id                = '80000000000000000001'
        sku                       = 'SHP-SKU-001'
        line_item_quantity        = 2
        line_item_fulfillable_qty = 2
        current_subtotal_price    = '2000.00'
        total_line_items_price    = '1000.00'
        billing_name              = 'Aarav Sharma'
        shipping_name             = 'Aarav Sharma'
        shipping_city             = 'Mumbai'
        shipping_zip              = '400001'
        shipping_province_code    = 'MH'
        shipping_country_code     = 'IN'
        customer_email            = 'aarav.test@example.com' )

      ( uuid                      = '00000000000000000000000000000002'
        id                        = '50000000000000001001'
        created_at                = lv_utc
        updated_date              = lv_today
        updated_time              = lv_now
        confirmation_number       = 'CONF1001'
        order_number              = '0000001001'
        method                    = 'PREPAID'
        line_item_id              = '90000000000000000002'
        product_id                = '80000000000000000002'
        sku                       = 'SHP-SKU-002'
        line_item_quantity        = 1
        line_item_fulfillable_qty = 1
        current_subtotal_price    = '1200.00'
        total_line_items_price    = '1200.00'
        billing_name              = 'Aarav Sharma'
        shipping_name             = 'Aarav Sharma'
        shipping_city             = 'Mumbai'
        shipping_zip              = '400001'
        shipping_province_code    = 'MH'
        shipping_country_code     = 'IN'
        customer_email            = 'aarav.test@example.com' )

      ( uuid                      = '00000000000000000000000000000003'
        id                        = '50000000000000001002'
        created_at                = lv_utc
        updated_date              = lv_today
        updated_time              = lv_now
        confirmation_number       = 'CONF1002'
        order_number              = '0000001002'
        method                    = 'COD'
        line_item_id              = '90000000000000000003'
        product_id                = '80000000000000000001'
        sku                       = 'SHP-SKU-001'
        line_item_quantity        = 3
        line_item_fulfillable_qty = 3
        current_subtotal_price    = '3000.00'
        total_line_items_price    = '1000.00'
        billing_name              = 'Priya Patel'
        shipping_name             = 'Priya Patel'
        shipping_city             = 'Pune'
        shipping_zip              = '411001'
        shipping_province_code    = 'MH'
        shipping_country_code     = 'IN'
        customer_email            = 'priya.test@example.com' )
    ).
    MODIFY zshopify_order FROM TABLE @lt_shopify.

    " 7. Zepto Dummy POs (2 POs: ZPO-10001 with 2 items, ZPO-10002 with 1 item)
    DATA lt_zepto TYPE STANDARD TABLE OF zzepto_po WITH EMPTY KEY.
    lt_zepto = VALUE #(
      ( po_code            = 'ZPO-10001'
        sku_code           = 'ZEP-SKU-001'
        status             = 'OPEN'
        order_date         = lv_today
        delivery_date      = lv_today + 3
        vendor_code        = 'VEND-001'
        to_store_code      = 'ZEP-MUM-01'
        to_store_name      = 'Zepto Mumbai Dark Store'
        product_name       = 'Classic Chips 40g'
        quantity           = '10.000'
        ean                = '8901234567890'
        mrp                = '1200.0000'
        cost_price         = '1050.00000000'
        tax_exclusive_cost = '1000.00000000'
        total_amount       = '10000.0000' )

      ( po_code            = 'ZPO-10001'
        sku_code           = 'ZEP-SKU-002'
        status             = 'OPEN'
        order_date         = lv_today
        delivery_date      = lv_today + 3
        vendor_code        = 'VEND-001'
        to_store_code      = 'ZEP-MUM-01'
        to_store_name      = 'Zepto Mumbai Dark Store'
        product_name       = 'Masala Chips 40g'
        quantity           = '5.000'
        ean                = '8901234567891'
        mrp                = '1400.0000'
        cost_price         = '1260.00000000'
        tax_exclusive_cost = '1200.00000000'
        total_amount       = '6000.0000' )

      ( po_code            = 'ZPO-10002'
        sku_code           = 'ZEP-SKU-001'
        status             = 'OPEN'
        order_date         = lv_today
        delivery_date      = lv_today + 5
        vendor_code        = 'VEND-001'
        to_store_code      = 'ZEP-BLR-02'
        to_store_name      = 'Zepto Bangalore Dark Store'
        product_name       = 'Classic Chips 40g'
        quantity           = '20.000'
        ean                = '8901234567890'
        mrp                = '1200.0000'
        cost_price         = '1050.00000000'
        tax_exclusive_cost = '1000.00000000'
        total_amount       = '20000.0000' )
    ).
    MODIFY zzepto_po FROM TABLE @lt_zepto.

    " 8. Zepto Export Header (Singleton Row)
    DATA(ls_hdr) = VALUE zdb_zepto_hdr(
      export_id   = 'ZEPTO'
      description = 'Zepto Sales Order Export' ).
    MODIFY zdb_zepto_hdr FROM @ls_hdr.

    " Blinkit Mapping + Header + Dummy POs
    DATA lt_blk_sls TYPE STANDARD TABLE OF zdb_slsarea_map WITH EMPTY KEY.
    lt_blk_sls = VALUE #( ( channel = 'BLINKIT' sales_org = '1000' distr_channel = '10' division = '00' ) ).
    MODIFY zdb_slsarea_map FROM TABLE @lt_blk_sls.

    DATA lt_blk_cust TYPE STANDARD TABLE OF zdb_cust_map WITH EMPTY KEY.
    lt_blk_cust = VALUE #(
      ( company_code = '1000' sales_org = '1000' channel = 'BLINKIT' customer_code = 'OUTLET-MUM-01' sap_customer = '1000002' )
      ( company_code = '1000' sales_org = '1000' channel = 'BLINKIT' customer_code = 'OUTLET-DEL-02' sap_customer = '1000003' ) ).
    MODIFY zdb_cust_map FROM TABLE @lt_blk_cust.

    DATA lt_blk_matl TYPE STANDARD TABLE OF zdb_matl_map WITH EMPTY KEY.
    lt_blk_matl = VALUE #(
      ( channel = 'BLINKIT' channel_matnr = 'BLK-ITEM-001' sap_matnr = 'SNK-CHP-CTM-040-05' )
      ( channel = 'BLINKIT' channel_matnr = 'BLK-ITEM-002' sap_matnr = 'SNK-CHP-CTM-040-01' ) ).
    MODIFY zdb_matl_map FROM TABLE @lt_blk_matl.

    DATA lt_blk_plant TYPE STANDARD TABLE OF zdb_plant_map WITH EMPTY KEY.
    lt_blk_plant = VALUE #(
      ( company_code = '1000' sales_org = '1000' channel = 'BLINKIT' plant_code = 'BVEND-01' sap_plant = '02SY' ) ).
    MODIFY zdb_plant_map FROM TABLE @lt_blk_plant.

    DATA lt_blk_ord TYPE STANDARD TABLE OF zdb_ordtype_map WITH EMPTY KEY.
    lt_blk_ord = VALUE #( ( channel = 'BLINKIT' method = 'STANDARD' sales_order_type = 'OR' ) ).
    MODIFY zdb_ordtype_map FROM TABLE @lt_blk_ord.

    DATA(ls_blk_hdr) = VALUE zdb_zepto_hdr(
      export_id   = 'BLINKIT'
      description = 'Blinkit Sales Order Export' ).
    MODIFY zdb_zepto_hdr FROM @ls_blk_hdr.

    DATA lt_blinkit TYPE STANDARD TABLE OF zblinkit_po WITH EMPTY KEY.
    lt_blinkit = VALUE #(
      ( po_number       = 'BPO-20001'
        item_id         = 'BLK-ITEM-001'
        issue_date      = lv_today
        delivery_date   = lv_today + 2
        expiry_date     = lv_today + 10
        outlet_id       = 'OUTLET-MUM-01'
        vendor_id       = 'BVEND-01'
        buyer_name      = 'Blinkit Mumbai Warehouse'
        buyer_dest_city = 'Mumbai'
        units_ordered   = '12.000'
        basic_price     = '1000.0000'
        hsn_code        = '21069099'
        total_amount    = '12000.00' )

      ( po_number       = 'BPO-20001'
        item_id         = 'BLK-ITEM-002'
        issue_date      = lv_today
        delivery_date   = lv_today + 2
        expiry_date     = lv_today + 10
        outlet_id       = 'OUTLET-MUM-01'
        vendor_id       = 'BVEND-01'
        buyer_name      = 'Blinkit Mumbai Warehouse'
        buyer_dest_city = 'Mumbai'
        units_ordered   = '8.000'
        basic_price     = '1200.0000'
        hsn_code        = '21069099'
        total_amount    = '9600.00' )

      ( po_number       = 'BPO-20002'
        item_id         = 'BLK-ITEM-001'
        issue_date      = lv_today
        delivery_date   = lv_today + 4
        expiry_date     = lv_today + 12
        outlet_id       = 'OUTLET-DEL-02'
        vendor_id       = 'BVEND-01'
        buyer_name      = 'Blinkit Delhi Warehouse'
        buyer_dest_city = 'Delhi'
        units_ordered   = '15.000'
        basic_price     = '1000.0000'
        hsn_code        = '21069099'
        total_amount    = '15000.00' ) ).
    MODIFY zblinkit_po FROM TABLE @lt_blinkit.

    COMMIT WORK.
    out->write( 'Dummy mapping, Shopify, and Zepto test data inserted successfully.' ).
  ENDMETHOD.

ENDCLASS.
