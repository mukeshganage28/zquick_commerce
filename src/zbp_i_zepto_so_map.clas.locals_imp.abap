CLASS lcl_buffer DEFINITION.
  PUBLIC SECTION.
    CLASS-DATA mt_files TYPE STANDARD TABLE OF zdb_zepto_file WITH EMPTY KEY.
ENDCLASS.

CLASS lhc_zeptoorder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ZeptoOrder RESULT result.

    METHODS read FOR READ
      IMPORTING keys FOR READ ZeptoOrder RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK ZeptoOrder.

    METHODS downloadZeptoData FOR MODIFY
      IMPORTING keys FOR ACTION ZeptoOrder~downloadZeptoData RESULT result.

    METHODS apply_column_widths
      IMPORTING iv_xlsx        TYPE xstring
      RETURNING VALUE(rv_xlsx) TYPE xstring.
ENDCLASS.

CLASS lhc_zeptoorder IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD read.
    SELECT *
      FROM zi_zepto_so_map
      FOR ALL ENTRIES IN @keys
      WHERE PoCode  = @keys-PoCode
        AND SkuCode = @keys-SkuCode
      INTO CORRESPONDING FIELDS OF TABLE @result.
  ENDMETHOD.

  METHOD lock.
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

    " 1. Fetch ONLY the selected rows
    SELECT *
      FROM zi_zepto_so_map
      FOR ALL ENTRIES IN @keys
      WHERE PoCode  = @keys-PoCode
        AND SkuCode = @keys-SkuCode
      INTO TABLE @DATA(lt_zepto).

    IF lt_zepto IS INITIAL.
      APPEND VALUE #( %msg = new_message_with_text(
                        severity = if_abap_behv_message=>severity-warning
                        text     = 'No Zepto PO records found for selected rows.' ) )
             TO reported-zeptoorder.
      RETURN.
    ENDIF.

    SORT lt_zepto BY PoCode ASCENDING SkuCode ASCENDING.

    " 2. Rows 1-3: Template Title & Section Headers
    APPEND VALUE #( sales_order = 'Fill in Sales Order Data' ) TO lt_rows.
    APPEND VALUE #( ) TO lt_rows.
    APPEND VALUE #( sales_order = 'HEADER' sales_order_item = 'ITEM' ) TO lt_rows.

    " 3. Row 4: Technical Field Names
    APPEND VALUE #(
      sales_order          = 'HEADER.SALESORDER'
      sales_order_type     = 'HEADER.SALESORDERTYPE'
      sales_org            = 'HEADER.SALESORGANIZATION'
      distr_channel        = 'HEADER.DISTRIBUTIONCHANNEL'
      division             = 'HEADER.ORGANIZATIONDIVISION'
      sold_to_party        = 'HEADER.SOLDTOPARTY'
      ship_to_party        = 'HEADER.SHIPTOPARTY'
      customer_ref         = 'HEADER.PURCHASEORDERBYCUSTOMER'
      req_delivery_date    = 'HEADER.REQUESTEDDELIVERYDATE'
      pricing_date         = 'HEADER.PRICINGDATE'
      shipping_condition   = 'HEADER.SHIPPINGCONDITION'
      sales_order_item     = 'ITEM.SALESORDERITEM'
      product              = 'ITEM.PRODUCT'
      material_by_customer = 'ITEM.MATERIALBYCUSTOMER'
      gtin_ean             = 'ITEM.PRODUCTSTANDARDID'
      req_qty              = 'ITEM.REQUESTEDQUANTITY'
      req_qty_unit         = 'ITEM.REQUESTEDQUANTITYUNIT'
      item_category        = 'ITEM.SALESORDERITEMCATEGORY'
      plant                = 'ITEM.PLANT'
      cond_rate_value      = 'ITEM_PRICE.ZSEL.CONDITIONRATEVALUE'
      cond_currency        = 'ITEM_PRICE.ZSEL.CONDITIONCURRENCY'
      cond_qty             = 'ITEM_PRICE.ZSEL.CONDITIONQUANTITY'
      cond_qty_unit        = 'ITEM_PRICE.ZSEL.CONDITIONQUANTITYUNIT'
      storage_location     = 'ITEM.STORAGELOCATION'
    ) TO lt_rows.

    " 4. Row 5: Column Descriptions
    APPEND VALUE #(
      sales_order          = '*Sales Order (Temporary ID)'
      sales_order_type     = '*Sales Order Type'
      sales_org            = '*Sales Organization'
      distr_channel        = '*Distribution Channel'
      division             = '*Division'
      sold_to_party        = '*Sold-to Party'
      ship_to_party        = 'Ship-to Party'
      customer_ref         = 'Customer Reference'
      req_delivery_date    = 'Requested Delivery Date'
      pricing_date         = 'Pricing Date'
      shipping_condition   = 'Shipping Conditions'
      sales_order_item     = '*Item (Temporary ID)'
      product              = '*Product'
      material_by_customer = 'Customer Material'
      gtin_ean             = 'GTIN (EAN/UPC)'
      req_qty              = '*Requested Quantity'
      req_qty_unit         = 'Requested Qty Unit'
      item_category        = 'Item Category'
      plant                = 'Plant'
    ) TO lt_rows.

    " 5. Row 6+: Group selected rows by PoCode
    DATA lv_order_seq TYPE n LENGTH 5 VALUE 0.
    DATA lv_item_seq  TYPE i VALUE 0.
    DATA lv_prev_po   TYPE zzepto_po-po_code.
    DATA lv_rate_dec  TYPE p LENGTH 15 DECIMALS 2.

    LOOP AT lt_zepto INTO DATA(ls_zepto).
      IF ls_zepto-PoCode <> lv_prev_po.
        lv_order_seq += 1.
        lv_item_seq   = 1.
        lv_prev_po    = ls_zepto-PoCode.
      ELSE.
        lv_item_seq  += 1.
      ENDIF.

      lv_rate_dec = ls_zepto-TaxExclusiveCost.

      DATA(lv_qty_str) = COND string(
        WHEN frac( ls_zepto-Quantity ) = 0
        THEN condense( CONV string( CONV i( ls_zepto-Quantity ) ) )
        ELSE condense( CONV string( ls_zepto-Quantity ) ) ).

      DATA(lv_deliv_date) = COND string(
        WHEN ls_zepto-DeliveryDate IS NOT INITIAL
        THEN |{ ls_zepto-DeliveryDate DATE = ISO }| ).

      DATA(lv_order_date) = COND string(
        WHEN ls_zepto-OrderDate IS NOT INITIAL
        THEN |{ ls_zepto-OrderDate DATE = ISO }| ).

      APPEND VALUE #(
        sales_order          = |ZEPTO{ lv_order_seq }|
        sales_order_type     = ls_zepto-SalesOrderType
        sales_org            = ls_zepto-SalesOrg
        distr_channel        = ls_zepto-DistrChannel
        division             = ls_zepto-Division
        sold_to_party        = ls_zepto-SoldToParty
        ship_to_party        = ls_zepto-SoldToParty
        customer_ref         = ls_zepto-PoCode
        req_delivery_date    = lv_deliv_date
        pricing_date         = lv_order_date
        shipping_condition   = ''
        sales_order_item     = condense( CONV string( lv_item_seq ) )
        product              = ls_zepto-SapMaterial
        material_by_customer = ls_zepto-SkuCode
        gtin_ean             = ls_zepto-Ean
        req_qty              = lv_qty_str
        req_qty_unit         = 'EA'
        item_category        = ''
        plant                = ls_zepto-SapPlant
        cond_rate_value      = condense( CONV string( lv_rate_dec ) )
        cond_currency        = 'INR'
        cond_qty             = '1'
        cond_qty_unit        = 'EA'
        storage_location     = 'AFSS'
      ) TO lt_rows.
    ENDLOOP.

    " 6. Build XLSX starting at B1 and apply proper column widths
    DATA(lo_write_access) = xco_cp_xlsx=>document->empty( )->write_access( ).
    DATA(lo_worksheet)    = lo_write_access->get_workbook( )->worksheet->at_position( 1 ).
    lo_worksheet->set_name( 'Order Data' ).

    DATA(lo_selection_pattern) = xco_cp_xlsx_selection=>pattern_builder->simple_from_to(
      )->from_column( xco_cp_xlsx=>coordinate->for_alphabetic_value( 'B' )
      )->to_column(   xco_cp_xlsx=>coordinate->for_alphabetic_value( 'Y' )
      )->from_row(    xco_cp_xlsx=>coordinate->for_numeric_value( 1 )
      )->get_pattern( ).

    lo_worksheet->select( lo_selection_pattern
      )->row_stream(
      )->operation->write_from( REF #( lt_rows )
      )->execute( ).

    DATA(lv_xlsx_xstring) = apply_column_widths( lo_write_access->get_file_content( ) ).
    DATA(lv_today)        = cl_abap_context_info=>get_system_date( ).
    DATA(lv_filename)     = |Zepto_Sales_Order_Import_{ lv_today }.xlsx|.
    DATA(lv_mimetype)     = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'.

    " 7. Buffer file on the first selected row (persisted in SAVE)
    CLEAR lcl_buffer=>mt_files.
    APPEND VALUE #(
      po_code    = keys[ 1 ]-PoCode
      sku_code   = keys[ 1 ]-SkuCode
      attachment = lv_xlsx_xstring
      mimetype   = lv_mimetype
      filename   = lv_filename
    ) TO lcl_buffer=>mt_files.

    " 8. Return $self result + confirmation toast
    LOOP AT lt_zepto INTO DATA(ls_row).
      DATA ls_param LIKE LINE OF result.
      ls_param-%tky   = VALUE #( PoCode = ls_row-PoCode SkuCode = ls_row-SkuCode ).
      ls_param-%param = CORRESPONDING #( ls_row ).
      IF ls_row-PoCode = keys[ 1 ]-PoCode AND ls_row-SkuCode = keys[ 1 ]-SkuCode.
        ls_param-%param-Attachment = lv_xlsx_xstring.
        ls_param-%param-MimeType   = lv_mimetype.
        ls_param-%param-FileName   = lv_filename.
      ENDIF.
      APPEND ls_param TO result.
    ENDLOOP.

    APPEND VALUE #( %msg = new_message_with_text(
                      severity = if_abap_behv_message=>severity-success
                      text     = |Excel ready: click { lv_filename } in the Excel File column to download.| ) )
           TO reported-zeptoorder.
  ENDMETHOD.

  METHOD apply_column_widths.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( iv_xlsx ).
    lo_zip->get( EXPORTING name = 'xl/worksheets/sheet1.xml' IMPORTING content = DATA(lv_xml_x) ).

    DATA(lv_xml) = cl_abap_conv_codepage=>create_in( )->convert( lv_xml_x ).

    DATA(lv_cols) =
      |<cols>| &&
      |<col min="1" max="1" width="3" customWidth="1"/>| &&
      |<col min="2" max="2" width="29" customWidth="1"/>| &&
      |<col min="3" max="3" width="24" customWidth="1"/>| &&
      |<col min="4" max="4" width="26" customWidth="1"/>| &&
      |<col min="5" max="5" width="27" customWidth="1"/>| &&
      |<col min="6" max="6" width="28" customWidth="1"/>| &&
      |<col min="7" max="7" width="22" customWidth="1"/>| &&
      |<col min="8" max="8" width="22" customWidth="1"/>| &&
      |<col min="9" max="9" width="32" customWidth="1"/>| &&
      |<col min="10" max="10" width="30" customWidth="1"/>| &&
      |<col min="11" max="11" width="22" customWidth="1"/>| &&
      |<col min="12" max="12" width="26" customWidth="1"/>| &&
      |<col min="13" max="13" width="23" customWidth="1"/>| &&
      |<col min="14" max="14" width="22" customWidth="1"/>| &&
      |<col min="15" max="15" width="25" customWidth="1"/>| &&
      |<col min="16" max="16" width="25" customWidth="1"/>| &&
      |<col min="17" max="17" width="25" customWidth="1"/>| &&
      |<col min="18" max="18" width="27" customWidth="1"/>| &&
      |<col min="19" max="19" width="30" customWidth="1"/>| &&
      |<col min="20" max="20" width="14" customWidth="1"/>| &&
      |<col min="21" max="21" width="36" customWidth="1"/>| &&
      |<col min="22" max="22" width="35" customWidth="1"/>| &&
      |<col min="23" max="23" width="36" customWidth="1"/>| &&
      |<col min="24" max="24" width="40" customWidth="1"/>| &&
      |<col min="25" max="25" width="24" customWidth="1"/>| &&
      |</cols><sheetData>|.

    REPLACE FIRST OCCURRENCE OF '<sheetData>' IN lv_xml WITH lv_cols.

    lo_zip->delete( name = 'xl/worksheets/sheet1.xml' ).
    lo_zip->add(
      name    = 'xl/worksheets/sheet1.xml'
      content = cl_abap_conv_codepage=>create_out( )->convert( lv_xml ) ).

    rv_xlsx = lo_zip->save( ).
  ENDMETHOD.

ENDCLASS.

CLASS lsc_zi_zepto_so_map DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS finalize          REDEFINITION.
    METHODS check_before_save REDEFINITION.
    METHODS save              REDEFINITION.
    METHODS cleanup           REDEFINITION.
    METHODS cleanup_finalize  REDEFINITION.
ENDCLASS.

CLASS lsc_zi_zepto_so_map IMPLEMENTATION.
  METHOD finalize.          ENDMETHOD.
  METHOD check_before_save. ENDMETHOD.

  METHOD save.
    IF lcl_buffer=>mt_files IS NOT INITIAL.
      MODIFY zdb_zepto_file FROM TABLE @lcl_buffer=>mt_files.
    ENDIF.
  ENDMETHOD.

  METHOD cleanup.
    CLEAR lcl_buffer=>mt_files.
  ENDMETHOD.

  METHOD cleanup_finalize.  ENDMETHOD.
ENDCLASS.
