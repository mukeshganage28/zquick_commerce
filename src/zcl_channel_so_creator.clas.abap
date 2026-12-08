CLASS zcl_channel_so_creator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_channel_item,
             po_code          TYPE c LENGTH 20,
             item_code        TYPE c LENGTH 36,
             status           TYPE c LENGTH 20,
             sales_order_type TYPE c LENGTH 4,
             sales_org        TYPE c LENGTH 4,
             distr_channel    TYPE c LENGTH 2,
             division         TYPE c LENGTH 2,
             sold_to_party    TYPE c LENGTH 10,
             sap_material     TYPE c LENGTH 40,
             sap_plant        TYPE c LENGTH 4,
             storage_location TYPE c LENGTH 4,
             quantity         TYPE p LENGTH 15 DECIMALS 3,
             uom              TYPE c LENGTH 3,
             rate             TYPE p LENGTH 15 DECIMALS 2,
             mrp              TYPE p LENGTH 15 DECIMALS 4,
             cost_price       TYPE p LENGTH 15 DECIMALS 4,
             margin           TYPE p LENGTH 15 DECIMALS 4,
             order_date       TYPE d,
             delivery_date    TYPE d,
             expiry_date      TYPE d,
           END OF ty_channel_item,
           tt_channel_items TYPE STANDARD TABLE OF ty_channel_item WITH EMPTY KEY.

    TYPES: BEGIN OF ty_so_ref,
             po_code   TYPE c LENGTH 20,
             item_code TYPE c LENGTH 36,
             pid       TYPE abp_behv_pid,
           END OF ty_so_ref,
           tt_so_refs TYPE STANDARD TABLE OF ty_so_ref WITH EMPTY KEY.

    TYPES: BEGIN OF ty_error,
             po_code   TYPE c LENGTH 20,
             item_code TYPE c LENGTH 36,
             text      TYPE string,
             msg_obj   TYPE REF TO if_abap_behv_message,
           END OF ty_error,
           tt_errors TYPE STANDARD TABLE OF ty_error WITH EMPTY KEY.

    CLASS-METHODS create_sales_orders
      IMPORTING it_items             TYPE tt_channel_items
                iv_channel           TYPE string
                iv_cond_type         TYPE string    DEFAULT 'ZSEL'
                iv_currency          TYPE c         DEFAULT 'INR'
                iv_check_mrp         TYPE abap_bool DEFAULT abap_true
                iv_check_margin      TYPE abap_bool DEFAULT abap_true
                iv_check_pricing_api TYPE abap_bool DEFAULT abap_true
      EXPORTING et_so_refs           TYPE tt_so_refs
                et_errors            TYPE tt_errors
                ev_so_count          TYPE i
                ev_has_errors        TYPE abap_bool.

  PRIVATE SECTION.
    CLASS-METHODS validate_pricing_via_api
      IMPORTING iv_cond_type  TYPE string
                iv_sales_org  TYPE string
                iv_distr_chan TYPE string
                iv_customer   TYPE string
                iv_material   TYPE string
                iv_val_date   TYPE d
                iv_po_rate    TYPE p
      RETURNING VALUE(rv_err) TYPE string.
ENDCLASS.

CLASS zcl_channel_so_creator IMPLEMENTATION.

  METHOD create_sales_orders.
    CLEAR: et_so_refs, et_errors, ev_so_count, ev_has_errors.

    IF it_items IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_items) = it_items.
    SORT lt_items BY po_code ASCENDING item_code ASCENDING.

    " ==========================================================
    " STEP 1: COMMON VALIDATIONS + PRICING API CHECK
    " ==========================================================
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    LOOP AT lt_items INTO DATA(ls_val).
      DATA(lv_err) = ``.

      IF ls_val-status = 'CREATED'.
        lv_err = |[{ iv_channel }] Sales Order already created for PO { ls_val-po_code }.|.
      ELSEIF ls_val-sales_order_type IS INITIAL
          OR ls_val-sales_org        IS INITIAL
          OR ls_val-distr_channel    IS INITIAL
          OR ls_val-division         IS INITIAL
          OR ls_val-sold_to_party    IS INITIAL
          OR ls_val-sap_material     IS INITIAL
          OR ls_val-sap_plant        IS INITIAL.
        lv_err = |[{ iv_channel }] Missing SAP mapping (Order Type/Sales Area/Customer/Material/Plant) for { ls_val-po_code } / { ls_val-item_code }.|.
      ELSEIF ls_val-quantity <= 0.
        lv_err = |[{ iv_channel }] Quantity must be greater than 0 for { ls_val-po_code } / { ls_val-item_code }.|.
      ELSEIF iv_check_mrp = abap_true AND ls_val-mrp <= 0.
        lv_err = |[{ iv_channel }] MRP must be greater than 0 for { ls_val-po_code } / { ls_val-item_code }.|.
      ELSEIF iv_check_mrp = abap_true AND ( ls_val-rate > ls_val-mrp OR ls_val-cost_price > ls_val-mrp ).
        lv_err = |[{ iv_channel }] Cost price exceeds MRP ({ ls_val-mrp }) for { ls_val-po_code } / { ls_val-item_code }.|.
      ELSEIF iv_check_margin = abap_true AND ls_val-margin < 0.
        lv_err = |[{ iv_channel }] Negative margin ({ ls_val-margin }) not allowed for { ls_val-po_code } / { ls_val-item_code }.|.
      ELSEIF ls_val-expiry_date IS NOT INITIAL AND ls_val-expiry_date < lv_today.
        lv_err = |[{ iv_channel }] PO { ls_val-po_code } expired on { ls_val-expiry_date DATE = ISO }.|.
      ENDIF.

      " Pricing Condition Record Validation via API_SLSPRICINGCONDITIONRECORD_SRV
      IF lv_err IS INITIAL AND iv_check_pricing_api = abap_true.
        DATA(lv_val_date) = COND d(
          WHEN ls_val-order_date IS NOT INITIAL THEN ls_val-order_date
          ELSE lv_today ).

        DATA lv_val_kunnr TYPE c LENGTH 10.
        lv_val_kunnr = |{ ls_val-sold_to_party ALPHA = IN }|.

        lv_err = validate_pricing_via_api(
          iv_cond_type  = iv_cond_type
          iv_sales_org  = CONV #( ls_val-sales_org )
          iv_distr_chan = CONV #( ls_val-distr_channel )
          iv_customer   = CONV #( lv_val_kunnr )
          iv_material   = CONV #( ls_val-sap_material )
          iv_val_date   = lv_val_date
          iv_po_rate    = ls_val-rate ).
      ENDIF.

      IF lv_err IS NOT INITIAL.
        ev_has_errors = abap_true.
        APPEND VALUE #( po_code   = ls_val-po_code
                        item_code = ls_val-item_code
                        text      = lv_err ) TO et_errors.
      ENDIF.
    ENDLOOP.

    IF ev_has_errors = abap_true.
      RETURN.
    ENDIF.

    " ==========================================================
    " STEP 2: CREATE SALES ORDER(S) VIA I_SalesOrderTP (1 per PO)
    " ==========================================================
    DATA lt_so_hdr   TYPE TABLE FOR CREATE i_salesordertp\\salesorder.
    DATA lt_so_item  TYPE TABLE FOR CREATE i_salesordertp\\salesorder\_item.
    DATA lt_so_price TYPE TABLE FOR CREATE i_salesordertp\\salesorderitem\_itempricingelement.
    DATA lv_po_idx   TYPE i VALUE 0.
    DATA lv_item_idx TYPE i VALUE 0.

    LOOP AT lt_items INTO DATA(ls_po_grp) GROUP BY ( po_code = ls_po_grp-po_code ) INTO DATA(ls_grp_key).
      lv_po_idx += 1.
      DATA(lv_hdr_cid) = |HDR_{ lv_po_idx }|.

      DATA lv_kunnr TYPE c LENGTH 10.
      lv_kunnr = |{ ls_po_grp-sold_to_party ALPHA = IN }|.

      APPEND VALUE #(
        %cid                    = lv_hdr_cid
        SalesOrderType          = ls_po_grp-sales_order_type
        SalesOrganization       = ls_po_grp-sales_org
        DistributionChannel     = ls_po_grp-distr_channel
        OrganizationDivision    = ls_po_grp-division
        SoldToParty             = lv_kunnr
        PurchaseOrderByCustomer = ls_po_grp-po_code
        RequestedDeliveryDate   = ls_po_grp-delivery_date
        PricingDate             = COND #( WHEN ls_po_grp-order_date IS NOT INITIAL
                                          THEN ls_po_grp-order_date
                                          ELSE lv_today )
      ) TO lt_so_hdr.

      DATA lt_target_items LIKE LINE OF lt_so_item.
      CLEAR lt_target_items.
      lt_target_items-%cid_ref = lv_hdr_cid.

      LOOP AT GROUP ls_grp_key INTO DATA(ls_it).
        lv_item_idx += 1.
        DATA(lv_item_cid) = |ITM_{ lv_item_idx }|.
        DATA(lv_uom)      = COND #( WHEN ls_it-uom IS NOT INITIAL THEN ls_it-uom ELSE 'EA' ).
        DATA(lv_sloc)     = COND #( WHEN ls_it-storage_location IS NOT INITIAL THEN ls_it-storage_location ELSE 'AFSS' ).

        APPEND VALUE #(
          %cid                  = lv_item_cid
          Product               = ls_it-sap_material
          RequestedQuantity     = ls_it-quantity
          RequestedQuantityUnit = lv_uom
          Plant                 = ls_it-sap_plant
          StorageLocation       = lv_sloc
          MaterialByCustomer    = ls_it-item_code
        ) TO lt_target_items-%target.

        APPEND VALUE #(
          %cid_ref = lv_item_cid
          %target  = VALUE #( (
            %cid                  = |PRC_{ lv_item_idx }|
            ConditionType         = iv_cond_type
            ConditionRateAmount   = ls_it-rate
            ConditionCurrency     = iv_currency
            ConditionQuantity     = 1
            ConditionQuantityUnit = lv_uom
          ) )
        ) TO lt_so_price.
      ENDLOOP.

      APPEND lt_target_items TO lt_so_item.
    ENDLOOP.

    MODIFY ENTITIES OF i_salesordertp PRIVILEGED
      ENTITY SalesOrder
        CREATE FIELDS ( SalesOrderType
                        SalesOrganization
                        DistributionChannel
                        OrganizationDivision
                        SoldToParty
                        PurchaseOrderByCustomer
                        RequestedDeliveryDate
                        PricingDate )
        WITH lt_so_hdr
      CREATE BY \_Item
        FIELDS ( Product
                 RequestedQuantity
                 RequestedQuantityUnit
                 Plant
                 StorageLocation
                 MaterialByCustomer )
        WITH lt_so_item
      ENTITY SalesOrderItem
        CREATE BY \_ItemPricingElement
          FIELDS ( ConditionType
                   ConditionRateAmount
                   ConditionCurrency
                   ConditionQuantity
                   ConditionQuantityUnit )
          WITH lt_so_price
      MAPPED   DATA(ls_so_mapped)
      FAILED   DATA(ls_so_failed)
      REPORTED DATA(ls_so_reported).

    IF ls_so_failed-salesorder IS NOT INITIAL OR ls_so_failed-salesorderitem IS NOT INITIAL.
      ev_has_errors = abap_true.
      LOOP AT ls_so_reported-salesorder INTO DATA(ls_rep_hdr).
        APPEND VALUE #( msg_obj = ls_rep_hdr-%msg ) TO et_errors.
      ENDLOOP.
      LOOP AT ls_so_reported-salesorderitem INTO DATA(ls_rep_itm).
        APPEND VALUE #( msg_obj = ls_rep_itm-%msg ) TO et_errors.
      ENDLOOP.
      RETURN.
    ENDIF.

    LOOP AT ls_so_mapped-salesorder INTO DATA(ls_map).
      READ TABLE lt_so_hdr INTO DATA(ls_h) WITH KEY cid COMPONENTS %cid = ls_map-%cid.
      IF sy-subrc = 0.
        LOOP AT lt_items INTO DATA(ls_sel) WHERE po_code = ls_h-PurchaseOrderByCustomer.
          APPEND VALUE #( po_code   = ls_sel-po_code
                          item_code = ls_sel-item_code
                          pid       = ls_map-%pid ) TO et_so_refs.
        ENDLOOP.
      ENDIF.
    ENDLOOP.

    ev_so_count = lines( lt_so_hdr ).
  ENDMETHOD.

  METHOD validate_pricing_via_api.
    TYPES: BEGIN OF ty_record,
             conditionratevalue     TYPE string,
             conditionratevalueunit TYPE string,
             conditionisdeleted     TYPE abap_bool,
           END OF ty_record,

           BEGIN OF ty_validity,
             conditionrecord            TYPE string,
             conditiontype              TYPE string,
             conditiontable             TYPE string,
             salesorganization          TYPE string,
             distributionchannel        TYPE string,
             customer                   TYPE string,
             material                   TYPE string,
             conditionvaliditystartdate TYPE string,
             conditionvalidityenddate   TYPE string,
             to_slsprcgconditionrecord  TYPE ty_record,
           END OF ty_validity,

           BEGIN OF ty_d,
             results TYPE STANDARD TABLE OF ty_validity WITH EMPTY KEY,
           END OF ty_d,

           BEGIN OF ty_response,
             d TYPE ty_d,
           END OF ty_response.

    TRY.
        DATA(lo_dest) = cl_http_destination_provider=>create_by_comm_arrangement(
          comm_scenario = 'ZCS_PRCG_API'
          service_id    = 'ZOUT_PRCG_API_REST' ).

        DATA(lo_client)  = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).
        DATA(lo_request) = lo_client->get_http_request( ).

        DATA(lv_iso_date) = |{ iv_val_date DATE = ISO }T00:00:00|.
        DATA(lv_filter) =
          |ConditionType eq '{ iv_cond_type }' | &&
          |and Material eq '{ iv_material }' | &&
          |and ConditionValidityStartDate le datetime'{ lv_iso_date }' | &&
          |and ConditionValidityEndDate ge datetime'{ lv_iso_date }'|.

        lo_request->set_uri_path( '/A_SlsPrcgCndnRecdValidity' ).
        lo_request->set_query(
          |$filter={ cl_web_http_utility=>escape_url( lv_filter ) }| &&
          |&$expand=to_SlsPrcgConditionRecord&$format=json| ).
        lo_request->set_header_field( i_name = 'Accept' i_value = 'application/json' ).

        DATA(lo_response) = lo_client->execute( if_web_http_client=>get ).
        DATA(lv_status)   = lo_response->get_status( )-code.
        DATA(lv_json)     = lo_response->get_text( ).
        lo_client->close( ).

        IF lv_status <> 200.
          rv_err = |Pricing API call failed (HTTP { lv_status }) for { iv_material }.|.
          RETURN.
        ENDIF.

        DATA ls_resp TYPE ty_response.
        xco_cp_json=>data->from_string( lv_json )->write_to( REF #( ls_resp ) ).

        DATA lt_matches TYPE STANDARD TABLE OF ty_validity WITH EMPTY KEY.
        LOOP AT ls_resp-d-results INTO DATA(ls_rec).
          IF ls_rec-to_slsprcgconditionrecord-conditionisdeleted = abap_true.
            CONTINUE.
          ENDIF.
          IF ( ls_rec-salesorganization   = iv_sales_org  OR ls_rec-salesorganization   IS INITIAL )
         AND ( ls_rec-distributionchannel = iv_distr_chan OR ls_rec-distributionchannel IS INITIAL )
         AND ( ls_rec-customer            = iv_customer   OR ls_rec-customer            IS INITIAL ).
            APPEND ls_rec TO lt_matches.
          ENDIF.
        ENDLOOP.

        SORT lt_matches BY customer DESCENDING
                           salesorganization DESCENDING
                           distributionchannel DESCENDING.

        IF lt_matches IS INITIAL.
          rv_err = |No valid { iv_cond_type } pricing condition record found for { iv_material } on { iv_val_date DATE = ISO }.|.
          RETURN.
        ENDIF.

        DATA(ls_active) = lt_matches[ 1 ].
        DATA lv_sap_rate TYPE p LENGTH 15 DECIMALS 2.
        lv_sap_rate = ls_active-to_slsprcgconditionrecord-conditionratevalue.

        IF iv_po_rate <> lv_sap_rate.
          rv_err = |Price mismatch for { iv_material }: PO rate { iv_po_rate } vs SAP { iv_cond_type } { lv_sap_rate } { ls_active-to_slsprcgconditionrecord-conditionratevalueunit }.|.
        ENDIF.

      CATCH cx_root INTO DATA(lx_err).
        rv_err = |Pricing API error for { iv_material }: { lx_err->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
