*&---------------------------------------------------------------------*
*&  Include           /PWEAVER/LEFS_V1F01
*&---------------------------------------------------------------------*

*{   INSERT         DEVK900156                                        1

*&---------------------------------------------------------------------*
*&      Form  process_dom
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_L_DOCUMENT  text
*----------------------------------------------------------------------*
FORM process_ups_parse_xml  TABLES rates_ups TYPE table "standard table
                 USING document TYPE REF TO if_ixml_document.

  DATA: node TYPE REF TO if_ixml_node,

        nodes TYPE REF TO if_ixml_node_list,
  iterator TYPE REF TO if_ixml_node_iterator,
  nodemap TYPE REF TO if_ixml_named_node_map,
  attr TYPE REF TO if_ixml_node,
  name TYPE string,
  prefix TYPE string,
  value TYPE string,
  indent TYPE i,
  count TYPE i,
  index TYPE i.

  DATA : BEGIN OF out_tab,
          service TYPE string,
          freight TYPE string,
          discount TYPE string,
          days     TYPE d,
        END OF out_tab.

  DATA: node_name TYPE REF TO if_ixml_node,
        element TYPE REF TO if_ixml_element.
*  Start: Reading calendar format .
 DATA LV_CALENDAR TYPE TFACD-IDENT.
  LV_CALENDAR = 'I1'.
*IF NOT DOCUMENT IS INITIAL.
*  element = document->get_root_element( ).
*  if not element is initial.
*  node_name = element->find_from_name( name = 'NegotiatedRates' ).
*
*  node ?= document.
*  endif.
*  ENDIF.
  node ?= document.
  CHECK NOT node IS INITIAL.

  IF node IS INITIAL. EXIT. ENDIF.

* create a node iterator
  iterator = node->create_iterator( ).


* get current node
  node = iterator->get_next( ).
  IF node IS INITIAL. EXIT. ENDIF.

  WHILE NOT node IS INITIAL.

    name = node->get_name( ).
    CASE name.
      WHEN 'RatedShipment'.
        DO.

          IF node IS INITIAL. EXIT. ENDIF.
          node = iterator->get_next( ).
          IF node IS INITIAL. EXIT. ENDIF.
          name = node->get_name( ).

          IF name = 'Service'.
*            IF NOT OUT_TAB IS INITIAL.
*      APPEND OUT_TAB TO RATES_UPS.
*      CLEAR OUT_TAB.
*      endif.
            DO.
              node = iterator->get_next( ).
              IF node IS INITIAL. EXIT. ENDIF.
              name = node->get_name( ).
              IF name = 'Code'.
                node = iterator->get_next( ).
                value = node->get_value( ).
                out_tab-service = value.
                EXIT.
              ENDIF.
            ENDDO.
          ENDIF.

*          IF name = 'NegotiatedRates'.
*            DO.
*              node = iterator->get_next( ).
*              IF node IS INITIAL. EXIT. ENDIF.
*              name = node->get_name( ).
*              IF name = 'MonetaryValue'.
*                node = iterator->get_next( ).
*                value = node->get_value( ).
*                out_tab-discount = value.
*                EXIT.
*              ENDIF.
*            ENDDO.
*            EXIT.
*          ENDIF.

          IF name = 'TotalCharges' AND out_tab-freight IS INITIAL.
            DO.
              node = iterator->get_next( ).
              IF node IS INITIAL. EXIT. ENDIF.
              name = node->get_name( ).
              IF name = 'MonetaryValue'.
                node = iterator->get_next( ).
                value = node->get_value( ).
                out_tab-freight = value.
                EXIT.
              ENDIF.
            ENDDO.
*            IF node_name IS INITIAL.
*              EXIT.
*            ENDIF.
          ENDIF.

*          Number of Days
          IF NAME = 'GuaranteedDaysToDelivery'.
*                NODE = ITERATOR->GET_NEXT( ).
            VALUE = NODE->GET_VALUE( ).
            DATA : NODAYS TYPE I.
            NODAYS = VALUE.
            CALL FUNCTION 'BKK_ADD_WORKINGDAY'
              EXPORTING
                I_DATE            = SY-DATUM
                I_DAYS            = NODAYS
               I_CALENDAR1       = LV_CALENDAR
*           I_CALENDAR2       =
             IMPORTING
               E_DATE            = OUT_TAB-DAYS
*           E_RETURN          =
                      .
*                OUT_TAB-DAYS = VALUE.
           IF node_name IS INITIAL.
*              EXIT.
            ENDIF.

          ENDIF.
*         End of Number of Days


          IF NAME = 'NegotiatedRates'.
            DO.
              NODE = ITERATOR->GET_NEXT( ).
              IF NODE IS INITIAL. EXIT. ENDIF.
              NAME = NODE->GET_NAME( ).
              IF NAME = 'MonetaryValue'.
                NODE = ITERATOR->GET_NEXT( ).
                VALUE = NODE->GET_VALUE( ).
                out_tab-discount = VALUE.
                EXIT.
              ENDIF.
            ENDDO.
            EXIT.
          ENDIF.



        ENDDO.
    ENDCASE.
    IF NOT out_tab IS INITIAL.
      APPEND out_tab TO rates_ups.
      CLEAR out_tab.
    ENDIF.
    node = iterator->get_next( ).
    IF node IS INITIAL. EXIT. ENDIF.
  ENDWHILE.
ENDFORM.                    "process_ups_parse_xml

*&---------------------------------------------------------------------*
*&      Form  PROCESS_DHL_RESPONSE
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_RATES_UPS  text
*      -->P_L_DOCUMENT  text
*      -->P_WEIGHT  text
*      -->P_SHIPTO_COUNTRY  text
*----------------------------------------------------------------------*
FORM process_dhl_response  TABLES rates_dhl TYPE table "standard table
                           USING  document TYPE REF TO if_ixml_document
                                  weight
                                  shipto_country
                                  error.

  DATA: node TYPE REF TO if_ixml_node,
          nodechild TYPE REF TO if_ixml_node,
          sub_nodechild TYPE REF TO if_ixml_node,
          sub_nodechild1 TYPE REF TO if_ixml_node,
          sub_nodechild2 TYPE REF TO if_ixml_node,
          iterator TYPE REF TO if_ixml_node_iterator,
          iterator1 TYPE REF TO if_ixml_node_iterator,
          sub_iterator TYPE REF TO if_ixml_node_iterator,
          sub_iterator1 TYPE REF TO if_ixml_node_iterator,
          sub_iterator2 TYPE REF TO if_ixml_node_iterator,
          nodemap TYPE REF TO if_ixml_named_node_map,
          attr TYPE REF TO if_ixml_node,
          name TYPE string,
          prefix TYPE string,
          value TYPE string,
          value_type TYPE string,
          indent TYPE i,
          count TYPE i,
          index TYPE i,
          lv_datfm like usr01-datfm.


  DATA: element TYPE REF TO if_ixml_element.
  DATA: nodes TYPE REF TO if_ixml_node_list,
        sub_nodes TYPE REF TO if_ixml_node_list,
        sub_nodes1 TYPE REF TO if_ixml_node_list,
        sub_nodes2 TYPE REF TO if_ixml_node_list.


  DATA : BEGIN OF out_tab,
          service TYPE string,
          freight TYPE string,
          discount TYPE string,
          deliverydate type string,
        END OF out_tab.

  element = document->get_root_element( ).






  node ?= document.
  CHECK NOT node IS INITIAL.
  IF node IS INITIAL. EXIT. ENDIF.

* create a node iterator
  iterator = node->create_iterator( ).
* get current node
  node = iterator->get_next( ).

  WHILE NOT node IS INITIAL.
    name = node->get_name( ).

    IF name = 'GetQuoteResponse'.
      nodes = node->get_children( ).
      iterator1 = nodes->create_iterator( ).
      nodechild  = iterator1->get_next( ).

      WHILE NOT nodechild IS INITIAL.
        name = nodechild->get_name( ).
        if name = 'Note'.
             sub_nodes = nodechild->get_children( ).
          sub_iterator = sub_nodes->create_iterator( ).
          sub_nodechild  = sub_iterator->get_next( ).

          WHILE NOT sub_nodechild IS INITIAL.
            name = sub_nodechild->get_name( ).

            IF name = 'Condition'.
              sub_nodes1 = sub_nodechild->get_children( ).
              sub_iterator1 = sub_nodes1->create_iterator( ).
              sub_nodechild1  = sub_iterator1->get_next( ).

              WHILE NOT sub_nodechild1 IS INITIAL.
                name = sub_nodechild1->get_name( ).

                IF name = 'ConditionData'.
                  value = sub_nodechild1->get_value( ).
                  error = value.
                  CLEAR value.
                  exit.
                ENDIF.

                sub_nodechild1  = sub_iterator1->get_next( ).
              ENDWHILE.
            ENDIF.
            IF NOT out_tab IS INITIAL.
              IF NOT out_tab-service IS INITIAL.
                APPEND out_tab TO rates_dhl.
                CLEAR out_tab.
              ENDIF.
            ENDIF.
            sub_nodechild  = sub_iterator->get_next( ).
          ENDWHILE.

        elseIF name = 'BkgDetails'.
          sub_nodes = nodechild->get_children( ).
          sub_iterator = sub_nodes->create_iterator( ).
          sub_nodechild  = sub_iterator->get_next( ).

          WHILE NOT sub_nodechild IS INITIAL.
            name = sub_nodechild->get_name( ).

            IF name = 'QtdShp'.
              sub_nodes1 = sub_nodechild->get_children( ).
              sub_iterator1 = sub_nodes1->create_iterator( ).
              sub_nodechild1  = sub_iterator1->get_next( ).

              WHILE NOT sub_nodechild1 IS INITIAL.
                name = sub_nodechild1->get_name( ).

                IF name = 'GlobalProductCode'.
                  value = sub_nodechild1->get_value( ).
                  out_tab-service = value.
                  CLEAR value.
                ENDIF.

               if name = 'DeliveryDate'.
                 value = sub_nodechild1->get_value( ).
                 clear lv_datfm.
                 SELECT SINGLE datfm
                   FROM usr01
                   INTO lv_datfm
                   WHERE bname = sy-uname.

               case lv_datfm.
                when 1.
                  concatenate value+8(2) "DD
                              value+5(2) "MM
                              value+0(4) "YYYY
                              into value
                              separated by '.'.
              when 2.
                   concatenate value+5(2) "MM
                             value+8(2) "DD
                             value+0(4) "YYYY
                             into value
                             separated by '/'.
             when 3.

                 concatenate value+5(2) "MM
                             value+8(2) "DD
                             value+0(4) "YYYY
                             into value
                             separated by '-'.
              when 4.

                concatenate  value+0(4) "YYYY
                             value+5(2) "MM
                             value+8(2) "DD
                             into value
                             separated by '.'.

              when 5.

                 concatenate  value+0(4) "YYYY
                             value+5(2) "MM
                             value+8(2) "DD
                             into value
                             separated by '/'.

               when 6.

                 concatenate  value+0(4) "YYYY
                             value+5(2) "MM
                             value+8(2) "DD
                             into value
                             separated by '-'.

               endcase.

                 out_tab-deliverydate = value.
                 clear value.
               endif.

                IF name = 'ShippingCharge'.
                  value = sub_nodechild1->get_value( ).
                  out_tab-freight = value.
                  CLEAR value.
                ENDIF.

                sub_nodechild1  = sub_iterator1->get_next( ).
              ENDWHILE.
            ENDIF.
            IF NOT out_tab IS INITIAL.
              IF NOT out_tab-service IS INITIAL.
                APPEND out_tab TO rates_dhl.
                CLEAR out_tab.
              ENDIF.
            ENDIF.
            sub_nodechild  = sub_iterator->get_next( ).
          ENDWHILE.
        ENDIF.

        nodechild  = iterator1->get_next( ).
      ENDWHILE.

    ENDIF.

*    IF NOT OUT_TAB IS INITIAL.
*      IF NOT OUT_TAB-SERVICE IS INITIAL.
*        APPEND OUT_TAB TO RATES_UPS.
*        CLEAR OUT_TAB.
*      ENDIF.
*    ENDIF.
    node = iterator->get_next( ).
  ENDWHILE.
ENDFORM.                    " PROCESS_DHL_RESPONSE

*&---------------------------------------------------------------------*
*&      Form  PROCESS_DHL_RESPONSE
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_RATES_UPS  text
*      -->P_L_DOCUMENT  text
*      -->P_WEIGHT  text
*      -->P_SHIPTO_COUNTRY  text
*----------------------------------------------------------------------*
FORM process_tnt_response  TABLES rates_ups TYPE table "standard table
                           USING  document TYPE REF TO if_ixml_document
                                  weight
                                  shipto_country.

  DATA: node TYPE REF TO if_ixml_node,
          nodechild TYPE REF TO if_ixml_node,
          sub_nodechild TYPE REF TO if_ixml_node,
          sub_nodechild1 TYPE REF TO if_ixml_node,
          sub_nodechild2 TYPE REF TO if_ixml_node,
          iterator TYPE REF TO if_ixml_node_iterator,
          iterator1 TYPE REF TO if_ixml_node_iterator,
          sub_iterator TYPE REF TO if_ixml_node_iterator,
          sub_iterator1 TYPE REF TO if_ixml_node_iterator,
          sub_iterator2 TYPE REF TO if_ixml_node_iterator,
          nodemap TYPE REF TO if_ixml_named_node_map,
          attr TYPE REF TO if_ixml_node,
          name TYPE string,
          prefix TYPE string,
          value TYPE string,
          value_type TYPE string,
          indent TYPE i,
          count TYPE i,
          index TYPE i.


  DATA: element TYPE REF TO if_ixml_element.
  DATA: nodes TYPE REF TO if_ixml_node_list,
        sub_nodes TYPE REF TO if_ixml_node_list,
        sub_nodes1 TYPE REF TO if_ixml_node_list,
        sub_nodes2 TYPE REF TO if_ixml_node_list.

  element = document->get_root_element( ).




  DATA : BEGIN OF out_tab,
          service TYPE string,
          freight TYPE string,
          discount TYPE string,
        END OF out_tab.


  node ?= document.
  CHECK NOT node IS INITIAL.
  IF node IS INITIAL. EXIT. ENDIF.

* create a node iterator
  iterator = node->create_iterator( ).
* get current node
  node = iterator->get_next( ).

  WHILE NOT node IS INITIAL.
    name = node->get_name( ).

    IF name = 'document'.
      nodes = node->get_children( ).
      iterator1 = nodes->create_iterator( ).
      nodechild  = iterator1->get_next( ).

      WHILE NOT nodechild IS INITIAL.
        name = nodechild->get_name( ).

        IF name = 'PRICE'.
          sub_nodes = nodechild->get_children( ).
          sub_iterator = sub_nodes->create_iterator( ).
          sub_nodechild  = sub_iterator->get_next( ).

          WHILE NOT sub_nodechild IS INITIAL.
            name = sub_nodechild->get_name( ).

                IF name = 'SERVICE'.
                  value = sub_nodechild->get_value( ).
                  out_tab-service = value.
                  CLEAR value.
                ENDIF.

                IF name = 'RATE'.
                  value = sub_nodechild->get_value( ).
                  out_tab-freight = value.
                  CLEAR value.
                ENDIF.
                sub_nodechild  = sub_iterator->get_next( ).
              ENDWHILE.
            ENDIF.
            IF NOT out_tab IS INITIAL.
              IF NOT out_tab-service IS INITIAL.
                APPEND out_tab TO rates_ups.
                CLEAR out_tab.
              ENDIF.
            ENDIF.
          nodechild  = iterator1->get_next( ).
      ENDWHILE.
endif.


*    IF NOT OUT_TAB IS INITIAL.
*      IF NOT OUT_TAB-SERVICE IS INITIAL.
*        APPEND OUT_TAB TO RATES_UPS.
*        CLEAR OUT_TAB.
*      ENDIF.
*    ENDIF.
    node = iterator->get_next( ).
  ENDWHILE.
ENDFORM.                    " PROCESS_TNT_RESPONSE
*&---------------------------------------------------------------------*
*&      Form  PROCESS_WSDL_FEDEX_DOM
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_RATES_UPS  text
*      -->P_L_DOCUMENT  text
*      -->P_WEIGHT  text
*      -->P_SHIPTO_COUNTRY  text
*----------------------------------------------------------------------*
form PROCESS_WSDL_FEDEX_DOM  tables    rates_ups TYPE table "standard table
                                        "Insert correct name for <...>
                             USING  document TYPE REF TO if_ixml_document
                                  weight
                                  shipto_country.

  DATA: NODE TYPE REF TO IF_IXML_NODE,
        NODECHILD TYPE REF TO IF_IXML_NODE,
        SUB_NODECHILD TYPE REF TO IF_IXML_NODE,
        SUB_NODECHILD1 TYPE REF TO IF_IXML_NODE,
        SUB_NODECHILD2 TYPE REF TO IF_IXML_NODE,
        ITERATOR TYPE REF TO IF_IXML_NODE_ITERATOR,
        ITERATOR1 TYPE REF TO IF_IXML_NODE_ITERATOR,
        SUB_ITERATOR TYPE REF TO IF_IXML_NODE_ITERATOR,
        SUB_ITERATOR1 TYPE REF TO IF_IXML_NODE_ITERATOR,
        SUB_ITERATOR2 TYPE REF TO IF_IXML_NODE_ITERATOR,
        NODEMAP TYPE REF TO IF_IXML_NAMED_NODE_MAP,
        ATTR TYPE REF TO IF_IXML_NODE,
        NAME TYPE STRING,
        PREFIX TYPE STRING,
        VALUE TYPE STRING,
        VALUE_TYPE TYPE STRING,
        INDENT TYPE I,
        COUNT TYPE I,
        INDEX TYPE I.


  DATA: ELEMENT TYPE REF TO IF_IXML_ELEMENT.
  DATA: NODES TYPE REF TO IF_IXML_NODE_LIST,
        SUB_NODES TYPE REF TO IF_IXML_NODE_LIST,
        SUB_NODES1 TYPE REF TO IF_IXML_NODE_LIST,
        SUB_NODES2 TYPE REF TO IF_IXML_NODE_LIST.

  ELEMENT = DOCUMENT->GET_ROOT_ELEMENT( ).




  DATA : BEGIN OF OUT_TAB,
          SERVICE TYPE STRING,
          FREIGHT TYPE STRING,
          DISCOUNT_FREIGHT TYPE STRING,
        END OF OUT_TAB.


  NODE ?= DOCUMENT.
  CHECK NOT NODE IS INITIAL.
  IF NODE IS INITIAL. EXIT. ENDIF.

* create a node iterator
  ITERATOR = NODE->CREATE_ITERATOR( ).
* get current node
  NODE = ITERATOR->GET_NEXT( ).

  WHILE NOT NODE IS INITIAL.
    NAME = NODE->GET_NAME( ).

    IF NAME = 'RateReplyDetails'.

      NODES = NODE->GET_CHILDREN( ).
      ITERATOR1 = NODES->CREATE_ITERATOR( ).
      NODECHILD  = ITERATOR1->GET_NEXT( ).

      WHILE NOT NODECHILD IS INITIAL.
        NAME = NODECHILD->GET_NAME( ).

        IF NAME = 'ServiceType'.
          VALUE = NODECHILD->GET_VALUE( ).
          OUT_TAB-SERVICE = VALUE.
        ENDIF.

        IF NAME = 'RatedShipmentDetails'.   "'ActualRateType'.
          SUB_NODES = NODECHILD->GET_CHILDREN( ).
          SUB_ITERATOR = SUB_NODES->CREATE_ITERATOR( ).
          SUB_NODECHILD  = SUB_ITERATOR->GET_NEXT( ).
          WHILE NOT SUB_NODECHILD IS INITIAL.
            NAME = SUB_NODECHILD->GET_NAME( ).
            IF NAME = 'ShipmentRateDetail'.
              SUB_NODES1 = SUB_NODECHILD->GET_CHILDREN( ).
              SUB_ITERATOR1 = SUB_NODES1->CREATE_ITERATOR( ).
              SUB_NODECHILD1  = SUB_ITERATOR1->GET_NEXT( ).
              WHILE NOT SUB_NODECHILD1 IS INITIAL.
                NAME = SUB_NODECHILD1->GET_NAME( ).
                IF NAME = 'RateType'.
                  VALUE_TYPE = SUB_NODECHILD1->GET_VALUE( ).

                  CLEAR VALUE.
                ENDIF.
                IF NAME = 'TotalNetCharge'.
                  SUB_NODES2 = SUB_NODECHILD1->GET_CHILDREN( ).
                  SUB_ITERATOR2 = SUB_NODES2->CREATE_ITERATOR( ).
                  SUB_NODECHILD2  = SUB_ITERATOR2->GET_NEXT( ).
                  WHILE NOT SUB_NODECHILD2 IS INITIAL.
                    NAME = SUB_NODECHILD2->GET_NAME( ).
                    IF NAME = 'Amount'.
                      VALUE = SUB_NODECHILD2->GET_VALUE( ).
                      IF VALUE_TYPE EQ 'PAYOR_ACCOUNT'.
                        OUT_TAB-DISCOUNT_FREIGHT = VALUE.
                        CLEAR VALUE.
                      ELSEIF VALUE_TYPE EQ 'RATED_LIST' or  VALUE_TYPE EQ 'PAYOR_LIST' .
                        OUT_TAB-FREIGHT = VALUE.
                        CLEAR VALUE.
                      ENDIF.

                    ENDIF.
                    SUB_NODECHILD2  = SUB_ITERATOR2->GET_NEXT( ).
                  ENDWHILE.
                ENDIF.
                SUB_NODECHILD1  = SUB_ITERATOR1->GET_NEXT( ).
              ENDWHILE.
            ENDIF.
            SUB_NODECHILD  = SUB_ITERATOR->GET_NEXT( ).
          ENDWHILE.

        ENDIF.
        NODECHILD  = ITERATOR1->GET_NEXT( ).
      ENDWHILE.
    ENDIF.

    IF NOT OUT_TAB IS INITIAL.
      IF NOT OUT_TAB-SERVICE IS INITIAL.
        APPEND OUT_TAB TO RATES_UPS.
        CLEAR OUT_TAB.
      ENDIF.
    ENDIF.
    NODE = ITERATOR->GET_NEXT( ).
  ENDWHILE.

endform.                    " PROCESS_WSDL_FEDEX_DOM
*}   INSERT

*{   INSERT         ESRK911090                                        2
*&---------------------------------------------------------------------*
*&      Form  process_ups_timetransit_dom
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_RATES_UPS_TIMETRANSIT  text
*      -->P_L_DOCUMENT  text
*      -->P_PLANT  text
*----------------------------------------------------------------------*
FORM process_ups_timetransit_dom  TABLES   P_RATES_UPS_TIMETRANSIT TYPE TABLE
                                             "Insert correct name for <...>
                                  USING DOCUMENT TYPE REF TO IF_IXML_DOCUMENT
            PLANT TYPE WERKS_D.
  DATA: NODE TYPE REF TO IF_IXML_NODE,
   ITERATOR TYPE REF TO IF_IXML_NODE_ITERATOR,
   NODEMAP TYPE REF TO IF_IXML_NAMED_NODE_MAP,
   ATTR TYPE REF TO IF_IXML_NODE,
   NAME TYPE STRING,
   PREFIX TYPE STRING,
   VALUE TYPE STRING,
   INDENT TYPE I,
   COUNT TYPE I,
   INDEX TYPE I.
  DATA VALUE_TYPE TYPE STRING.
  DATA : BEGIN OF OUT_TAB,
          SERVICE TYPE STRING,
          FREIGHT TYPE STRING,
          discount type string,
          days     TYPE d,
        END OF OUT_TAB.
*  Start: Reading calendar format from zpwcalendar table.
  DATA LV_CALENDAR TYPE TFACD-IDENT.
*  SELECT SINGLE CALENDAR FROM ZPWCALENDAR INTO LV_CALENDAR
*  WHERE PLANT EQ PLANT.
*  IF SY-SUBRC NE 0.
  LV_CALENDAR = 'I1'.
*  ENDIF.
  CONDENSE LV_CALENDAR.
*  End: Reading calendar format from zpwcalendar table.
  NODE ?= DOCUMENT.

  CHECK NOT NODE IS INITIAL.

  IF NODE IS INITIAL. EXIT. ENDIF.

* create a node iterator
  ITERATOR = NODE->CREATE_ITERATOR( ).


* get current node
  NODE = ITERATOR->GET_NEXT( ).
  IF node IS INITIAL. EXIT. ENDIF.

* loop over all nodes

  WHILE NOT NODE IS INITIAL.

    NAME = NODE->GET_NAME( ).
    CASE NAME.
      WHEN 'ServiceSummary'.
        DO.
          IF NODE IS INITIAL. EXIT. ENDIF.
          NODE = ITERATOR->GET_NEXT( ).
          IF node IS INITIAL. EXIT. ENDIF.
          NAME = NODE->GET_NAME( ).

          IF NAME = 'Service'.
            DO.
              NODE = ITERATOR->GET_NEXT( ).
              IF NODE IS INITIAL. EXIT. ENDIF.
              NAME = NODE->GET_NAME( ).
              IF NAME = 'Code'.
                NODE = ITERATOR->GET_NEXT( ).
                VALUE = NODE->GET_VALUE( ).
                OUT_TAB-SERVICE = VALUE.
                IF VALUE EQ 'GND'.

                  EXIT.
                ENDIF.
              ENDIF.
            ENDDO.
          ENDIF.
          IF name = 'EstimatedArrival'.
            DO.
              node = iterator->get_next( ).
              IF node IS INITIAL. EXIT. ENDIF.
              name = node->get_name( ).
              IF NAME = 'BusinessTransitDays'.
*                NODE = ITERATOR->GET_NEXT( ).
                VALUE = NODE->GET_VALUE( ).
                DATA : NODAYS TYPE I.
                NODAYS = VALUE.
                CALL FUNCTION 'BKK_ADD_WORKINGDAY'
                  EXPORTING
                    I_DATE            = SY-DATUM
                    I_DAYS            = NODAYS
                   I_CALENDAR1       = LV_CALENDAR
*           I_CALENDAR2       =
                 IMPORTING
                   E_DATE            = OUT_TAB-DAYS
*           E_RETURN          =
                          .
*                OUT_TAB-DAYS = VALUE.
                EXIT.
              ENDIF.

            ENDDO.
          ENDIF.
        ENDDO.
    ENDCASE.
    IF NOT OUT_TAB IS INITIAL.
      APPEND OUT_TAB TO P_RATES_UPS_TIMETRANSIT.
      CLEAR OUT_TAB.
    ENDIF.
    NODE = ITERATOR->GET_NEXT( ).
    IF node IS INITIAL. EXIT. ENDIF.
  ENDWHILE.

 CLEAR LV_CALENDAR.


ENDFORM.                    " process_ups_timetransit_dom

*}   INSERT

*{   INSERT         ESRK911090                                        3
*&---------------------------------------------------------------------*
*&      Form  move_num_to_char_weight
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
*      -->P_PACKAGES_BRGEW  text
*      <--P_WEIGHT  text
*----------------------------------------------------------------------*
FORM move_num_to_char_weight USING p_qty TYPE p CHANGING p_char.
  DATA: positive_qty TYPE p DECIMALS 5,
         negative_sign(1) VALUE '-'.
  DATA: tmp_amount(10) TYPE c.
  DATA: rweight TYPE p DECIMALS 0 VALUE '1.267'.
  DATA: decimal(3) TYPE c.

  IF p_qty > 0.
*  CONDENSE P_QTY.

*in case the qty is negative

    CLEAR: rweight.
    rweight = p_qty.
    WRITE rweight DECIMALS 0 ROUND 2.
    p_qty = rweight.
*  CONDENSE p_qty .
    tmp_amount = p_qty.
    SPLIT tmp_amount AT '.' INTO p_char decimal.
    CONDENSE p_char.
    IF p_char = 0.
      p_char = '1'.
    ENDIF.
     ELSE.
    p_char = '1'.
  ENDIF.                               " p_qty


ENDFORM.                    " move_num_to_char_weight

*}   INSERT
