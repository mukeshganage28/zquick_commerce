CLASS lhc_ShopifyOrder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ShopifyOrder RESULT result.
    METHODS createSalesOrder FOR MODIFY
      IMPORTING keys FOR ACTION ShopifyOrder~createSalesOrder RESULT result.
ENDCLASS.

CLASS lhc_ShopifyOrder IMPLEMENTATION.
  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD createSalesOrder.
    READ ENTITIES OF ZI_SHOPIFY_ORDER IN LOCAL MODE
      ENTITY ShopifyOrder
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(orders).

    " TODO: call your sales order creation logic here
    " (e.g. released API for A_SalesOrder), then update the status:
    MODIFY ENTITIES OF ZI_SHOPIFY_ORDER IN LOCAL MODE
      ENTITY ShopifyOrder
      UPDATE FIELDS ( SalesOrder SoStatus SoMessage )
      WITH VALUE #( FOR o IN orders
                    ( %tky      = o-%tky
                      SoStatus  = 'S'
                      SoMessage = 'Sales order created' ) ).

    READ ENTITIES OF ZI_SHOPIFY_ORDER IN LOCAL MODE
      ENTITY ShopifyOrder ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(result_orders).
    result = VALUE #( FOR r IN result_orders ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.
