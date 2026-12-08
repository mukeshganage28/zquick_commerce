CLASS lhc_ShopifyMapping DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

    CONSTANTS:
      BEGIN OF gc_status,
        success   TYPE c LENGTH 1 VALUE 'S',
        error     TYPE c LENGTH 1 VALUE 'E',
        updated   TYPE c LENGTH 1 VALUE 'U',
        cancelled TYPE c LENGTH 1 VALUE 'C',
      END OF gc_status,
      BEGIN OF gc_action,
        create TYPE c LENGTH 10 VALUE 'CREATE',
        edit   TYPE c LENGTH 10 VALUE 'EDIT',
        update TYPE c LENGTH 10 VALUE 'UPDATE',
        cancel TYPE c LENGTH 10 VALUE 'CANCEL',
      END OF gc_action.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ShopifyMapping RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR ShopifyMapping RESULT result.

    METHODS createSalesOrder FOR MODIFY
      IMPORTING keys FOR ACTION ShopifyMapping~createSalesOrder RESULT result.

    METHODS updateSalesOrder FOR MODIFY
      IMPORTING keys FOR ACTION ShopifyMapping~updateSalesOrder RESULT result.

    METHODS cancelSalesOrder FOR MODIFY
      IMPORTING keys FOR ACTION ShopifyMapping~cancelSalesOrder RESULT result.

      METHODS is_mapping_complete
      IMPORTING iv_customer   TYPE clike
                iv_material   TYPE clike
                iv_plant      TYPE clike
                iv_order_type TYPE clike
                iv_distr_chan TYPE clike
      RETURNING VALUE(result) TYPE abap_bool.

ENDCLASS.

CLASS lhc_ShopifyMapping IMPLEMENTATION.

  "-----------------------------------------------------------------
  " Global authorization
  "-----------------------------------------------------------------
  METHOD get_global_authorizations.
    " Add authority-check logic here if needed.
    " With no code, all operations are allowed.
  ENDMETHOD.


  "-----------------------------------------------------------------
  " Instance features: enable buttons per row, based on ActionCategory
  "-----------------------------------------------------------------
  METHOD get_instance_features.

    READ ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        FIELDS ( ActionCategory )
        WITH CORRESPONDING #( keys )
      RESULT DATA(orders).

    result = VALUE #( FOR o IN orders
      ( %tky = o-%tky

        %action-createSalesOrder = COND #( WHEN o-ActionCategory = gc_action-create
                                           THEN if_abap_behv=>fc-o-enabled
                                           ELSE if_abap_behv=>fc-o-disabled )

        %action-updateSalesOrder = COND #( WHEN o-ActionCategory = gc_action-update
                                           THEN if_abap_behv=>fc-o-enabled
                                           ELSE if_abap_behv=>fc-o-disabled )

        %action-cancelSalesOrder = COND #( WHEN o-ActionCategory = gc_action-cancel
                                           THEN if_abap_behv=>fc-o-enabled
                                           ELSE if_abap_behv=>fc-o-disabled )

        %update                  = COND #( WHEN o-ActionCategory = gc_action-edit
                                           THEN if_abap_behv=>fc-o-enabled
                                           ELSE if_abap_behv=>fc-o-disabled ) ) ).

  ENDMETHOD.


  "-----------------------------------------------------------------
  " Helper: all mapped SAP values must be present
  "-----------------------------------------------------------------
  METHOD is_mapping_complete.
    result = xsdbool( iv_customer   IS NOT INITIAL AND
                      iv_material   IS NOT INITIAL AND
                      iv_plant      IS NOT INITIAL AND
                      iv_order_type IS NOT INITIAL AND
                      iv_distr_chan IS NOT INITIAL ).
  ENDMETHOD.

  "-----------------------------------------------------------------
  " Action: Update existing sales order
  "-----------------------------------------------------------------
  METHOD updateSalesOrder.

    READ ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(orders).

    DATA updates TYPE TABLE FOR UPDATE zi_shopify_Mapping.

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<o>).

      DATA(lv_status)  = gc_status-success.
      DATA(lv_message) = CONV zi_shopify_mapping-SoMessage( 'Sales order updated' ).

      IF <o>-SalesOrder IS INITIAL.

        lv_status  = gc_status-error.
        lv_message = 'No sales order exists to update'.

      ELSEIF is_mapping_complete( iv_customer   = <o>-SapCustomer
                     iv_material   = <o>-SapMaterial
                     iv_plant      = <o>-SapPlant
                     iv_order_type = <o>-SalesOrderType
                     iv_distr_chan = <o>-DistrChannel ) = abap_false.

        lv_status  = gc_status-error.
        lv_message = 'Mapping missing: check customer, material, plant, order type, sales area'.

      ELSE.

        " TODO: call the change BAPI, for example BAPI_SALESORDER_CHANGE,
        " for sales order <o>-SalesOrder with the latest Shopify values
        " (quantity, address and so on).
        " On error set lv_status = gc_status-error and lv_message = BAPI message.

      ENDIF.

      APPEND VALUE #( %tky      = <o>-%tky
                      SoStatus  = lv_status
                      SoMessage = lv_message ) TO updates.

      IF lv_status = gc_status-error.
        APPEND VALUE #( %tky = <o>-%tky ) TO failed-shopifyMapping.
        APPEND VALUE #( %tky = <o>-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = CONV #( lv_message ) ) )
               TO reported-shopifyMapping.
      ENDIF.

    ENDLOOP.

    MODIFY ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        UPDATE FIELDS ( SoStatus SoMessage )
        WITH updates.

    READ ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(result_orders).

    result = VALUE #( FOR r IN result_orders ( %tky = r-%tky %param = r ) ).

  ENDMETHOD.

  METHOD createSalesOrder.

    READ ENTITIES OF zi_shopify_mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(orders).

    DATA updates  TYPE TABLE FOR UPDATE zi_shopify_mapping.
    DATA lt_items TYPE zcl_so_onetime_api_client=>tt_item.
    DATA ls_head  TYPE zcl_so_onetime_api_client=>ty_header.
    DATA ls_sold  TYPE zcl_so_onetime_api_client=>ty_address.
    DATA ls_ship  TYPE zcl_so_onetime_api_client=>ty_address.
    DATA lv_first TYPE abap_bool.
    DATA lv_ok    TYPE abap_bool.
    DATA lv_msg   TYPE string.
    DATA lv_vbeln TYPE string.

    DATA(lo_api) = NEW zcl_so_onetime_api_client( ).

    SORT orders BY ShopifyId.

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<row>)
         GROUP BY <row>-ShopifyId ASSIGNING FIELD-SYMBOL(<grp>).

      CLEAR: lt_items, ls_head, ls_sold, ls_ship, lv_vbeln, lv_msg.
      lv_first = abap_true.
      lv_ok    = abap_true.

      " ---- Build header, addresses and items from the group rows ----
      LOOP AT GROUP <grp> ASSIGNING FIELD-SYMBOL(<o>).

        IF is_mapping_complete( iv_customer   = <o>-SapCustomer
                        iv_material   = <o>-SapMaterial
                        iv_plant      = <o>-SapPlant
                        iv_order_type = <o>-SalesOrderType
                        iv_distr_chan = <o>-DistrChannel ) = abap_false.

          lv_ok  = abap_false.
          lv_msg = 'Mapping missing: check customer, material, plant, order type, sales area'.
        ENDIF.

        IF lv_first = abap_true.
          lv_first = abap_false.

          ls_head = VALUE #( ordertype = <o>-SalesOrderType
                             salesorg  = <o>-SalesOrg
                             distrchan = <o>-DistrChannel
                             division  = <o>-Division
                             soldto    = <o>-SapCustomer
                             custref   = <o>-ConfirmationNumber ).

          ls_sold = VALUE #( name       = <o>-BillingName
                             street     = <o>-BillingAddress1
                             city       = <o>-BillingCity
                             postalcode = <o>-BillingZip
                             region     = <o>-BillingProvinceCode
                             country    = <o>-BillingCountryCode
                             email      = <o>-CustomerEmail
                             phone      = <o>-BillingPhone ).

          ls_ship = VALUE #( name       = <o>-ShippingName
                             street     = <o>-ShippingAddress1
                             city       = <o>-ShippingCity
                             postalcode = <o>-ShippingZip
                             region     = <o>-ShippingProvinceCode
                             country    = <o>-ShippingCountryCode
                             email      = <o>-CustomerEmail
                             phone      = <o>-ShippingPhone ).
        ENDIF.

        APPEND VALUE #( material = <o>-SapMaterial
                        quantity = |{ <o>-LineItemQuantity }|
                        unit     = 'EA'                       " ASSUMPTION
                        plant    = <o>-SapPlant ) TO lt_items.

      ENDLOOP.

      " ---- Call the API client ----
      IF lv_ok = abap_true.
        TRY.
            DATA(ls_res) = lo_api->create_sales_order(
                             is_header      = ls_head
                             is_soldto_addr = ls_sold
                             is_shipto_addr = ls_ship
                             it_items       = lt_items ).

            IF ls_res-http_status = 201.
              lv_vbeln = ls_res-salesorder.
              lv_msg   = ls_res-message.
            ELSE.
              lv_ok  = abap_false.
              lv_msg = |HTTP { ls_res-http_status }: { ls_res-message }|.
            ENDIF.

          CATCH cx_web_http_client_error cx_http_dest_provider_error INTO DATA(lx).
            lv_ok  = abap_false.
            lv_msg = lx->get_text( ).
        ENDTRY.
      ENDIF.

      " ---- Write the result to every row of the group ----
      LOOP AT GROUP <grp> ASSIGNING <o>.

        APPEND VALUE #( %tky       = <o>-%tky
                        SalesOrder = COND #( WHEN lv_ok = abap_true THEN lv_vbeln )
                        SoStatus   = COND #( WHEN lv_ok = abap_true
                                             THEN gc_status-success
                                             ELSE gc_status-error )
                        SoMessage  = lv_msg ) TO updates.

        IF lv_ok = abap_false.
          APPEND VALUE #( %tky = <o>-%tky ) TO failed-shopifymapping.
          APPEND VALUE #( %tky = <o>-%tky
                          %msg = new_message_with_text(
                                   severity = if_abap_behv_message=>severity-error
                                   text     = CONV #( lv_msg ) ) )
                 TO reported-shopifymapping.
        ENDIF.

      ENDLOOP.

    ENDLOOP.

    MODIFY ENTITIES OF zi_shopify_mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        UPDATE FIELDS ( SalesOrder SoStatus SoMessage )
        WITH updates.

    READ ENTITIES OF zi_shopify_mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(result_orders).

    result = VALUE #( FOR r IN result_orders ( %tky = r-%tky %param = r ) ).

  ENDMETHOD.


  "-----------------------------------------------------------------
  " Action: Cancel sales order
  "-----------------------------------------------------------------
  METHOD cancelSalesOrder.

    READ ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(orders).

    DATA updates TYPE TABLE FOR UPDATE zi_shopify_Mapping.

    LOOP AT orders ASSIGNING FIELD-SYMBOL(<o>).

      DATA(lv_status)  = gc_status-cancelled.
      DATA(lv_message) = CONV zi_shopify_mapping-SoMessage( 'Sales order cancelled' ).

      IF <o>-SalesOrder IS INITIAL.

        lv_status  = gc_status-error.
        lv_message = 'No sales order exists to cancel'.

      ELSE.

        " TODO: reject the items with BAPI_SALESORDER_CHANGE (reason for
        " rejection) or delete the order, for sales order <o>-SalesOrder.
        " On error set lv_status = gc_status-error and lv_message = BAPI message.

      ENDIF.

      APPEND VALUE #( %tky      = <o>-%tky
                      SoStatus  = lv_status
                      SoMessage = lv_message ) TO updates.

      IF lv_status = gc_status-error.
        APPEND VALUE #( %tky = <o>-%tky ) TO failed-shopifyMapping.
        APPEND VALUE #( %tky = <o>-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = CONV #( lv_message ) ) )
               TO reported-shopifyMapping.
      ENDIF.

    ENDLOOP.

    MODIFY ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        UPDATE FIELDS ( SoStatus SoMessage )
        WITH updates.

    READ ENTITIES OF zi_shopify_Mapping IN LOCAL MODE
      ENTITY ShopifyMapping
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(result_orders).

    result = VALUE #( FOR r IN result_orders ( %tky = r-%tky %param = r ) ).

  ENDMETHOD.

ENDCLASS.
