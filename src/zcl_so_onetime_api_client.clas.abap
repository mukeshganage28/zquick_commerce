CLASS zcl_so_onetime_api_client DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    TYPES: BEGIN OF ty_address,
             name       TYPE string,
             street     TYPE string,
             city       TYPE string,
             postalcode TYPE string,
             region     TYPE string,
             country    TYPE string,
             language   TYPE string,
             email      TYPE string,
             phone      TYPE string,
           END OF ty_address.

    TYPES: BEGIN OF ty_item,
             material TYPE string,
             quantity TYPE string,
             unit     TYPE string,
             plant    TYPE string,
           END OF ty_item,
           tt_item TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

    TYPES: BEGIN OF ty_header,
             ordertype TYPE string,
             salesorg  TYPE string,
             distrchan TYPE string,
             division  TYPE string,
             soldto    TYPE string,
             custref   TYPE string,
           END OF ty_header.

    TYPES: BEGIN OF ty_result,
             salesorder  TYPE string,
             http_status TYPE i,
             message     TYPE string,
           END OF ty_result.

    METHODS create_sales_order

      IMPORTING is_header        TYPE ty_header
                is_soldto_addr   TYPE ty_address
                is_shipto_addr   TYPE ty_address OPTIONAL
                it_items         TYPE tt_item

      RETURNING VALUE(rs_result) TYPE ty_result

      RAISING   cx_web_http_client_error

                cx_http_dest_provider_error.

  PRIVATE SECTION.

    CONSTANTS: c_comm_scenario TYPE if_com_management=>ty_cscn_id    VALUE 'Z_SALES_ORDER_OUT',

               c_service_id    TYPE if_com_management=>ty_cscn_outb_srv_id VALUE 'Z_SALES_ORDER_OUT_REST',

               c_path          TYPE string VALUE '/sap/opu/odata/sap/API_SALES_ORDER_SRV/'.

    METHODS esc       IMPORTING iv_val        TYPE string

                      RETURNING VALUE(rv_out) TYPE string.

    METHODS address_json

      IMPORTING is_addr        TYPE ty_address

      RETURNING VALUE(rv_json) TYPE string.

    METHODS build_payload

      IMPORTING is_header      TYPE ty_header
                is_soldto_addr TYPE ty_address
                is_shipto_addr TYPE ty_address
                it_items       TYPE tt_item

      RETURNING VALUE(rv_json) TYPE string.

ENDCLASS.

CLASS zcl_so_onetime_api_client IMPLEMENTATION.
  METHOD create_sales_order.

    " S/4HANA Public Cloud host and Communication User credentials
DATA(lv_s4_host) = `https://my447429-api.s4hana.cloud.sap`.
    DATA(lv_user)    = `ZSALES_USER`.
    DATA(lv_pass)    = `ol}cU[[h5pvX2Rfy}a@Lj(bNZ{bxZwGxY[Dl{}/~`.

    " 1. Destination from URL (host only; the full path is set per request below)
    DATA(lo_dest)   = cl_http_destination_provider=>create_by_url( i_url = lv_s4_host ).
    DATA(lo_client) = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).

    " 2. Fetch CSRF token (same client instance keeps the session cookies)
    DATA(lo_req) = lo_client->get_http_request( ).
    lo_req->set_authorization_basic( i_username = lv_user i_password = lv_pass ).
    lo_req->set_uri_path( c_path ).
    lo_req->set_header_field( i_name = 'x-csrf-token' i_value = 'fetch' ).
    lo_req->set_header_field( i_name = 'Accept'       i_value = 'application/json' ).

    DATA(lo_resp)  = lo_client->execute( if_web_http_client=>get ).
    DATA(lv_token) = lo_resp->get_header_field( 'x-csrf-token' ).

    " 3. POST deep insert
    lo_req = lo_client->get_http_request( ).
    lo_req->set_authorization_basic( i_username = lv_user i_password = lv_pass ).
    lo_req->set_uri_path( c_path && 'A_SalesOrder' ).
    lo_req->set_header_field( i_name = 'x-csrf-token' i_value = lv_token ).
    lo_req->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
    lo_req->set_header_field( i_name = 'Accept'       i_value = 'application/json' ).
    lo_req->set_text( build_payload(
                        is_header      = is_header
                        is_soldto_addr = is_soldto_addr
                        is_shipto_addr = COND #( WHEN is_shipto_addr IS INITIAL
                                                 THEN is_soldto_addr ELSE is_shipto_addr )
                        it_items       = it_items ) ).

    lo_resp = lo_client->execute( if_web_http_client=>post ).

    rs_result-http_status = lo_resp->get_status( )-code.
    DATA(lv_body) = lo_resp->get_text( ).

    IF rs_result-http_status = 201.
      FIND REGEX `"SalesOrder"\s*:\s*"(\d+)"` IN lv_body SUBMATCHES rs_result-salesorder.
      rs_result-message = |Sales order { rs_result-salesorder } created|.
    ELSE.
      " OData error: {"error":{"message":{"value":"..."}}}
      FIND REGEX `"value"\s*:\s*"([^"]*)"` IN lv_body SUBMATCHES rs_result-message.
      IF rs_result-message IS INITIAL.
        rs_result-message = lv_body.
      ENDIF.
    ENDIF.

    lo_client->close( ).

  ENDMETHOD.

  METHOD build_payload.

    " Pad customer number to 10 digits (ALPHA conversion)
    DATA(lv_soldto) = |{ is_header-soldto ALPHA = IN WIDTH = 10 }|.

    DATA(lv_items) = REDUCE string(

  INIT s = ``

  FOR ls_i IN it_items

  NEXT s = s && COND #( WHEN s IS NOT INITIAL THEN `,` ) &&

           |\{"Material":"{ esc( ls_i-material ) }",| &&

           |"RequestedQuantity":"{ esc( ls_i-quantity ) }",| &&

           |"RequestedQuantityUnit":"{ esc( ls_i-unit ) }",| &&

           |"ProductionPlant":"{ esc( ls_i-plant ) }"\}| ).

    rv_json =
      |\{| &&
      |"SalesOrderType":"{ esc( is_header-ordertype ) }",| &&
      |"SalesOrganization":"{ esc( is_header-salesorg ) }",| &&
      |"DistributionChannel":"{ esc( is_header-distrchan ) }",| &&
      |"OrganizationDivision":"{ esc( is_header-division ) }",| &&
      |"SoldToParty":"{ esc( lv_soldto ) }",|  &&              " <-- changed
      |"PurchaseOrderByCustomer":"{ esc( is_header-custref ) }",| &&
      |"to_Partner":[| &&
        |\{"PartnerFunction":"AG","to_Address":[{ address_json( is_soldto_addr ) }]\},| &&
        |\{"PartnerFunction":"WE","Customer":"{ esc( lv_soldto ) }",| &&   " <-- changed
          |"to_Address":[{ address_json( is_shipto_addr ) }]\}| &&
      |],| &&
      |"to_Item":[{ lv_items }]| &&
      |\}|.

  ENDMETHOD.

  METHOD address_json.

    rv_json =

      |\{"AddressRepresentationCode":"",| &&

      |"OrganizationName1":"{ esc( is_addr-name ) }",| &&

      |"StreetName":"{ esc( is_addr-street ) }",| &&

      |"CityName":"{ esc( is_addr-city ) }",| &&

      |"PostalCode":"{ esc( is_addr-postalcode ) }",| &&

      |"Region":"{ esc( is_addr-region ) }",| &&

      |"Country":"{ esc( is_addr-country ) }",| &&

            |"CorrespondenceLanguage":"{ COND string( WHEN is_addr-language IS INITIAL

                                                 THEN `EN` ELSE esc( is_addr-language ) ) }",| &&

      |"EmailAddress":"{ esc( is_addr-email ) }",| &&

      |"PhoneNumber":"{ esc( is_addr-phone ) }"\}|.

  ENDMETHOD.

  METHOD esc.

    rv_out = escape( val = iv_val format = cl_abap_format=>e_json_string ).

  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.

    TRY.

        DATA(ls_res) = create_sales_order(

is_header = VALUE #(
  ordertype  = 'OR'
  salesorg   = '1810'
  distrchan  = '10'
  division   = '00'
  soldto     = '1000113'
  custref    = 'ABC#123'
)

is_soldto_addr = VALUE #(
  name        = 'Rahul Sharma'
  street      = 'MG road'
  city        = 'Mumbai'
  postalcode  = '400064'
  region      = 'MH'
  country     = 'IN'
  email       = 'rahul@example.com'
  phone       = '9800000000'
)

it_items = VALUE #(
  (
    material = '298'
    quantity = '2'
    unit     = 'EA'
    plant    = '1810' ) ) ).

        out->write( |HTTP { ls_res-http_status }: { ls_res-message }| ).

      CATCH cx_web_http_client_error cx_http_dest_provider_error INTO DATA(lx).

        out->write( lx->get_text( ) ).

    ENDTRY.

  ENDMETHOD.

ENDCLASS.


