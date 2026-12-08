CLASS lcl_buffer DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_so_ref,
             po_code TYPE zzepto_po-po_code,
             sku_code TYPE zzepto_po-sku_code,
             pid     TYPE abp_behv_pid,
           END OF ty_so_ref.

    CLASS-DATA ms_hdr     TYPE zdb_zepto_hdr.
    CLASS-DATA mv_changed TYPE abap_bool.
    CLASS-DATA mt_so_refs TYPE STANDARD TABLE OF ty_so_ref WITH EMPTY KEY.
ENDCLASS.

CLASS lhc_zeptoheader DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ZeptoHeader RESULT result.

    METHODS read FOR READ
      IMPORTING keys FOR READ ZeptoHeader RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK ZeptoHeader.

    METHODS rba_items FOR READ
      IMPORTING keys_rba FOR READ ZeptoHeader\_Items FULL result_requested RESULT result LINK association_links.
ENDCLASS.

CLASS lhc_zeptoheader IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD read.
    SELECT * FROM zi_zepto_hdr
      FOR ALL ENTRIES IN @keys
      WHERE ExportId = @keys-ExportId
      INTO CORRESPONDING FIELDS OF TABLE @result.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD rba_items.
    SELECT * FROM zi_zepto_item
      FOR ALL ENTRIES IN @keys_rba
      WHERE ExportId = @keys_rba-ExportId
      INTO TABLE @DATA(lt_items).

    LOOP AT lt_items INTO DATA(ls_item).
      APPEND VALUE #(
        source-ExportId = ls_item-ExportId
        target-ExportId = ls_item-ExportId
        target-PoCode   = ls_item-PoCode
        target-SkuCode  = ls_item-SkuCode
      ) TO association_links.

      IF result_requested = abap_true.
        APPEND CORRESPONDING #( ls_item ) TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zeptoitem DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

  METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ZeptoItem RESULT result.
    METHODS read FOR READ
      IMPORTING keys FOR READ ZeptoItem RESULT result.

    METHODS rba_header FOR READ
      IMPORTING keys_rba FOR READ ZeptoItem\_Header FULL result_requested RESULT result LINK association_links.

    METHODS downloadZeptoData FOR MODIFY
      IMPORTING keys FOR ACTION ZeptoItem~downloadZeptoData RESULT result.
    METHODS createSalesOrder FOR MODIFY
      keys FOR ACTION ZeptoItem~createSalesOrder RESULT result.

    METHODS apply_column_widths
      IMPORTING iv_xlsx        TYPE xstring
      RETURNING VALUE(rv_xlsx) TYPE xstring.
ENDCLASS.

CLASS lhc_zeptoitem IMPLEMENTATION.

  METHOD read.
    SELECT * FROM zi_zepto_item
      FOR ALL ENTRIES IN @keys
      WHERE ExportId = @keys-ExportId
        AND PoCode   = @keys-PoCode
        AND SkuCode  = @keys-SkuCode
      INTO CORRESPONDING FIELDS OF TABLE @result.
  ENDMETHOD.

  METHOD rba_header.
    SELECT * FROM zi_zepto_hdr
      FOR ALL ENTRIES IN @keys_rba
      WHERE ExportId = @keys_rba-ExportId
      INTO TABLE @DATA(lt_hdr).

    LOOP AT keys_rba INTO DATA(ls_key).
      APPEND VALUE #(
        source-ExportId = ls_key-ExportId
        source-PoCode   = ls_key-PoCode
        source-SkuCode  = ls_key-SkuCode
        target-ExportId = ls_key-ExportId
      ) TO association_links.
    ENDLOOP.

    IF result_requested = abap_true.
      result = CORRESPONDING #( lt_hdr ).
    ENDIF.
  ENDMETHOD.

  METHOD downloadZeptoData.
    TYPES: BEGIN OF ty_excel_row,
             sales_order           TYPE string,
             sales_order_type      TYPE string,
             sales_org             TYPE string,
             distr_channel         TYPE string,
             division              TYPE string,
             sold_to_party         TYPE string,
             ship_to_party         TYPE string,
             customer_ref          TYPE string,
             req_delivery_date     TYPE string,
             pricing_date          TYPE string,
             shipping_condition    TYPE string,
             sales_order_item      TYPE string,
             product               TYPE string,
             material_by_customer  TYPE string,
             gtin_ean              TYPE string,
             req_qty               TYPE string,
             req_qty_unit          TYPE string,
             item_category         TYPE string,
             plant                 TYPE string,
             cond_rate_value       TYPE string,
             cond_currency         TYPE string,
             cond_qty              TYPE string,
             cond_qty_unit         TYPE string,
             storage_location      TYPE string,
           END OF ty_excel_row.

    DATA lt_rows TYPE STANDARD TABLE OF ty_excel_row WITH EMPTY KEY.

    IF keys IS INITIAL.
      RETURN.
    ENDIF.

    SELECT * FROM zi_zepto_item
      FOR ALL ENTRIES IN @keys
      WHERE ExportId = @keys-ExportId
        AND PoCode   = @keys-PoCode
        AND SkuCode  = @keys-SkuCode
      INTO TABLE @DATA(lt_zepto).

    IF lt_zepto IS INITIAL.
      RETURN.
    ENDIF.

    SORT lt_zepto BY PoCode ASCENDING SkuCode ASCENDING.

**    APPEND VALUE #( sales_order = 'Fill in Sales Order Data' ) TO lt_rows.
**    APPEND VALUE #( ) TO lt_rows.
**    APPEND VALUE #( sales_order = 'HEADER' sales_order_item = 'ITEM' ) TO lt_rows.

**    APPEND VALUE #(
**      sales_order = 'HEADER.SALESORDER'  sales_order_type = 'HEADER.SALESORDERTYPE'
**      sales_org = 'HEADER.SALESORGANIZATION' distr_channel = 'HEADER.DISTRIBUTIONCHANNEL'
**      division = 'HEADER.ORGANIZATIONDIVISION' sold_to_party = 'HEADER.SOLDTOPARTY'
**      ship_to_party = 'HEADER.SHIPTOPARTY' customer_ref = 'HEADER.PURCHASEORDERBYCUSTOMER'
**      req_delivery_date = 'HEADER.REQUESTEDDELIVERYDATE' pricing_date = 'HEADER.PRICINGDATE'
**      shipping_condition = 'HEADER.SHIPPINGCONDITION' sales_order_item = 'ITEM.SALESORDERITEM'
**      product = 'ITEM.PRODUCT' material_by_customer = 'ITEM.MATERIALBYCUSTOMER'
**      gtin_ean = 'ITEM.PRODUCTSTANDARDID' req_qty = 'ITEM.REQUESTEDQUANTITY'
**      req_qty_unit = 'ITEM.REQUESTEDQUANTITYUNIT' item_category = 'ITEM.SALESORDERITEMCATEGORY'
**      plant = 'ITEM.PLANT' cond_rate_value = 'ITEM_PRICE.ZSEL.CONDITIONRATEVALUE'
**      cond_currency = 'ITEM_PRICE.ZSEL.CONDITIONCURRENCY' cond_qty = 'ITEM_PRICE.ZSEL.CONDITIONQUANTITY'
**      cond_qty_unit = 'ITEM_PRICE.ZSEL.CONDITIONQUANTITYUNIT' storage_location = 'ITEM.STORAGELOCATION'
**    ) TO lt_rows.

    APPEND VALUE #(
      sales_order = '*Sales Order (Temporary ID)' sales_order_type = '*Sales Order Type'
      sales_org = '*Sales Organization' distr_channel = '*Distribution Channel'
      division = '*Division' sold_to_party = '*Sold-to Party' ship_to_party = 'Ship-to Party'
      customer_ref = 'Customer Reference' req_delivery_date = 'Requested Delivery Date'
      pricing_date = 'Pricing Date' shipping_condition = 'Shipping Conditions'
      sales_order_item = '*Item (Temporary ID)' product = '*Product'
      material_by_customer = 'Customer Material' gtin_ean = 'GTIN (EAN/UPC)'
      req_qty = '*Requested Quantity' req_qty_unit = 'Requested Qty Unit'
      item_category = 'Item Category' plant = 'Plant'
    ) TO lt_rows.

    DATA lv_order_seq TYPE n LENGTH 5 VALUE 0.
    DATA lv_item_seq  TYPE i VALUE 0.
    DATA lv_prev_po   TYPE zzepto_po-po_code.
    DATA lv_rate_dec  TYPE p LENGTH 15 DECIMALS 2.

    LOOP AT lt_zepto INTO DATA(ls_z).
      IF ls_z-PoCode <> lv_prev_po.
        lv_order_seq += 1.
        lv_item_seq   = 1.
        lv_prev_po    = ls_z-PoCode.
      ELSE.
        lv_item_seq  += 1.
      ENDIF.

      lv_rate_dec = ls_z-TaxExclusiveCost.
      DATA(lv_qty_str) = COND string(
        WHEN frac( ls_z-Quantity ) = 0
        THEN condense( CONV string( CONV i( ls_z-Quantity ) ) )
        ELSE condense( CONV string( ls_z-Quantity ) ) ).

      APPEND VALUE #(
        sales_order          = |ZEPTO{ lv_order_seq }|
        sales_order_type     = ls_z-SalesOrderType
        sales_org            = ls_z-SalesOrg
        distr_channel        = ls_z-DistrChannel
        division             = ls_z-Division
        sold_to_party        = ls_z-SoldToParty
        ship_to_party        = ls_z-SoldToParty
        customer_ref         = ls_z-PoCode
        req_delivery_date    = COND #( WHEN ls_z-DeliveryDate IS NOT INITIAL THEN |{ ls_z-DeliveryDate DATE = ISO }| )
        pricing_date         = COND #( WHEN ls_z-OrderDate IS NOT INITIAL THEN |{ ls_z-OrderDate DATE = ISO }| )
        sales_order_item     = condense( CONV string( lv_item_seq ) )
        product              = ls_z-SapMaterial
        material_by_customer = ls_z-SkuCode
        gtin_ean             = ls_z-Ean
        req_qty              = lv_qty_str
        req_qty_unit         = 'EA'
        plant                = ls_z-SapPlant
        cond_rate_value      = condense( CONV string( lv_rate_dec ) )
        cond_currency        = 'INR'
        cond_qty             = '1'
        cond_qty_unit        = 'EA'
        storage_location     = 'AFSS'
      ) TO lt_rows.
    ENDLOOP.

    DATA(lo_write) = xco_cp_xlsx=>document->empty( )->write_access( ).
    DATA(lo_sheet) = lo_write->get_workbook( )->worksheet->at_position( 1 ).
    lo_sheet->set_name( 'Order Data' ).

    lo_sheet->select(
      xco_cp_xlsx_selection=>pattern_builder->simple_from_to(
        )->from_column( xco_cp_xlsx=>coordinate->for_alphabetic_value( 'A' )
        )->to_column(   xco_cp_xlsx=>coordinate->for_alphabetic_value( 'X' )
        )->from_row(    xco_cp_xlsx=>coordinate->for_numeric_value( 1 )
        )->get_pattern( )
      )->row_stream( )->operation->write_from( REF #( lt_rows ) )->execute( ).

    DATA(lv_xlsx)     = apply_column_widths( lo_write->get_file_content( ) ).
    DATA(lv_today)    = cl_abap_context_info=>get_system_date( ).
    DATA(lv_filename) = |Zepto_Sales_Order_Import_{ lv_today }.xlsx|.

    " Buffer the single Excel file on the Header record
    lcl_buffer=>ms_hdr = VALUE #(
      export_id  = keys[ 1 ]-ExportId
      attachment = lv_xlsx
      mimetype   = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
      filename   = lv_filename
      last_generated_at = utclong_current( ) ).
    lcl_buffer=>mv_changed = abap_true.

    " Return $self for selected items (side effect refreshes Header automatically)
    LOOP AT lt_zepto INTO DATA(ls_row).
      APPEND VALUE #(
        %tky   = VALUE #( ExportId = ls_row-ExportId PoCode = ls_row-PoCode SkuCode = ls_row-SkuCode )
        %param = CORRESPONDING #( ls_row )
      ) TO result.
    ENDLOOP.

    APPEND VALUE #( %msg = new_message_with_text(
                      severity = if_abap_behv_message=>severity-success
                      text     = |Excel ready above in "Generated Excel File" ({ lv_filename }).| ) )
           TO reported-zeptoitem.
  ENDMETHOD.

  METHOD apply_column_widths.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( iv_xlsx ).
    lo_zip->get( EXPORTING name = 'xl/worksheets/sheet1.xml' IMPORTING content = DATA(lv_xml_x) ).

    DATA(lv_xml) = cl_abap_conv_codepage=>create_in( )->convert( lv_xml_x ).

   DATA(lv_cols) =
      |<cols>| &&
      |<col min="1" max="1" width="29" customWidth="1"/>| &&
      |<col min="2" max="2" width="24" customWidth="1"/>| &&
      |<col min="3" max="3" width="26" customWidth="1"/>| &&
      |<col min="4" max="4" width="27" customWidth="1"/>| &&
      |<col min="5" max="5" width="28" customWidth="1"/>| &&
      |<col min="6" max="6" width="22" customWidth="1"/>| &&
      |<col min="7" max="7" width="22" customWidth="1"/>| &&
      |<col min="8" max="8" width="32" customWidth="1"/>| &&
      |<col min="9" max="9" width="30" customWidth="1"/>| &&
      |<col min="10" max="10" width="22" customWidth="1"/>| &&
      |<col min="11" max="11" width="26" customWidth="1"/>| &&
      |<col min="12" max="12" width="23" customWidth="1"/>| &&
      |<col min="13" max="13" width="22" customWidth="1"/>| &&
      |<col min="14" max="14" width="25" customWidth="1"/>| &&
      |<col min="15" max="15" width="25" customWidth="1"/>| &&
      |<col min="16" max="16" width="25" customWidth="1"/>| &&
      |<col min="17" max="17" width="27" customWidth="1"/>| &&
      |<col min="18" max="18" width="30" customWidth="1"/>| &&
      |<col min="19" max="19" width="14" customWidth="1"/>| &&
      |<col min="20" max="20" width="36" customWidth="1"/>| &&
      |<col min="21" max="21" width="35" customWidth="1"/>| &&
      |<col min="22" max="22" width="36" customWidth="1"/>| &&
      |<col min="23" max="23" width="40" customWidth="1"/>| &&
      |<col min="24" max="24" width="24" customWidth="1"/>| &&
      |</cols><sheetData>|.

    REPLACE FIRST OCCURRENCE OF '<sheetData>' IN lv_xml WITH lv_cols.

    lo_zip->delete( name = 'xl/worksheets/sheet1.xml' ).
    lo_zip->add(
      name    = 'xl/worksheets/sheet1.xml'
      content = cl_abap_conv_codepage=>create_out( )->convert( lv_xml ) ).

    rv_xlsx = lo_zip->save( ).
  ENDMETHOD.

  METHOD get_instance_authorizations.

  ENDMETHOD.

 METHOD createSalesOrder.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.

    SELECT * FROM zi_zepto_item
      FOR ALL ENTRIES IN @keys
      WHERE ExportId = @keys-ExportId
        AND PoCode   = @keys-PoCode
        AND SkuCode  = @keys-SkuCode
      INTO TABLE @DATA(lt_zepto).

    DATA(lt_input) = VALUE zcl_channel_so_creator=>tt_channel_items(
      FOR ls_z IN lt_zepto (
        po_code          = ls_z-PoCode
        item_code        = ls_z-SkuCode
        status           = ls_z-Status
        sales_order_type = ls_z-SalesOrderType
        sales_org        = ls_z-SalesOrg
        distr_channel    = ls_z-DistrChannel
        division         = ls_z-Division
        sold_to_party    = ls_z-SoldToParty
        sap_material     = ls_z-SapMaterial
        sap_plant        = ls_z-SapPlant
        quantity         = ls_z-Quantity
        rate             = ls_z-TaxExclusiveCost
        mrp              = ls_z-Mrp
        cost_price       = ls_z-CostPrice
        margin           = ls_z-Margin
        order_date       = ls_z-OrderDate
        delivery_date    = ls_z-DeliveryDate
        expiry_date      = ls_z-ExpiryDate ) ).

    zcl_channel_so_creator=>create_sales_orders(
      EXPORTING it_items        = lt_input
                iv_channel      = 'ZEPTO'
                iv_check_mrp    = abap_true
                iv_check_margin = abap_true
      IMPORTING et_so_refs      = DATA(lt_refs)
                et_errors       = DATA(lt_errors)
                ev_so_count     = DATA(lv_count)
                ev_has_errors   = DATA(lv_has_err) ).

    IF lv_has_err = abap_true.
      LOOP AT lt_errors INTO DATA(ls_err).
        APPEND VALUE #(
          %tky = COND #( WHEN ls_err-po_code IS NOT INITIAL
                         THEN VALUE #( ExportId = keys[ 1 ]-ExportId PoCode = ls_err-po_code SkuCode = ls_err-item_code )
                         ELSE keys[ 1 ]-%tky )
          %msg = COND #( WHEN ls_err-msg_obj IS BOUND
                         THEN ls_err-msg_obj
                         ELSE new_message_with_text( severity = if_abap_behv_message=>severity-error text = ls_err-text ) )
        ) TO reported-zeptoitem.
      ENDLOOP.
      APPEND VALUE #( %tky = keys[ 1 ]-%tky ) TO failed-zeptoitem.
      RETURN.
    ENDIF.

    lcl_buffer=>mt_so_refs = VALUE #( FOR ls_r IN lt_refs ( po_code = ls_r-po_code sku_code = ls_r-item_code pid = ls_r-pid ) ).

    LOOP AT lt_zepto INTO DATA(ls_res).
      ls_res-Status = 'CREATED'.
      APPEND VALUE #(
        %tky   = VALUE #( ExportId = ls_res-ExportId PoCode = ls_res-PoCode SkuCode = ls_res-SkuCode )
        %param = CORRESPONDING #( ls_res )
      ) TO result.
    ENDLOOP.

    APPEND VALUE #( %msg = new_message_with_text(
                      severity = if_abap_behv_message=>severity-success
                      text     = |Sales Order creation triggered for { lv_count } Zepto PO(s).| ) )
           TO reported-zeptoitem.
  ENDMETHOD.
ENDCLASS.

CLASS lsc_zi_zepto_hdr DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS finalize          REDEFINITION.
    METHODS check_before_save REDEFINITION.
    METHODS save              REDEFINITION.
    METHODS cleanup           REDEFINITION.
    METHODS cleanup_finalize  REDEFINITION.
ENDCLASS.

CLASS lsc_zi_zepto_hdr IMPLEMENTATION.
  METHOD finalize.          ENDMETHOD.
  METHOD check_before_save. ENDMETHOD.

  METHOD save.
    IF lcl_buffer=>mv_changed = abap_true.
      UPDATE zdb_zepto_hdr
        SET attachment        = @lcl_buffer=>ms_hdr-attachment,
            mimetype          = @lcl_buffer=>ms_hdr-mimetype,
            filename          = @lcl_buffer=>ms_hdr-filename,
            last_generated_at = @lcl_buffer=>ms_hdr-last_generated_at
        WHERE export_id = @lcl_buffer=>ms_hdr-export_id.
    ENDIF.

    LOOP AT lcl_buffer=>mt_so_refs INTO DATA(ls_ref).
      IF ls_ref-pid IS NOT INITIAL.
        CONVERT KEY OF i_salesordertp FROM ls_ref-pid TO DATA(ls_so_key).
      ENDIF.

      UPDATE zzepto_po
        SET status = 'CREATED'
        WHERE po_code  = @ls_ref-po_code
          AND sku_code = @ls_ref-sku_code.
    ENDLOOP.
  ENDMETHOD.

  METHOD cleanup.
    CLEAR: lcl_buffer=>ms_hdr, lcl_buffer=>mv_changed, lcl_buffer=>mt_so_refs.
  ENDMETHOD.

  METHOD cleanup_finalize.  ENDMETHOD.
ENDCLASS.
