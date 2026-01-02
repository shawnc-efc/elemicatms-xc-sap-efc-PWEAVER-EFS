FUNCTION /pweaver/tnt_rateshop.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(CARRIERCONFIG) TYPE  /PWEAVER/CCONFIG OPTIONAL
*"     VALUE(SHIPTO_COMPANY) TYPE  VBADR-NAME1 OPTIONAL
*"     VALUE(SHIPTO_CONTACT) TYPE  VBADR-NAME2 OPTIONAL
*"     VALUE(SHIPTO_ADDRESS1) TYPE  VBADR-STRAS OPTIONAL
*"     VALUE(SHIPTO_PHONE) TYPE  VBADR-TELF1 OPTIONAL
*"     VALUE(SHIPTO_CITY) TYPE  VBADR-ORT01 OPTIONAL
*"     VALUE(SHIPTO_STATE) TYPE  VBADR-REGIO OPTIONAL
*"     VALUE(SHIPTO_POSTALCODE) TYPE  VBADR-PSTLZ OPTIONAL
*"     VALUE(SHIPTO_COUNTRY) TYPE  VBADR-LAND1 OPTIONAL
*"     VALUE(REFERENCE) TYPE  LIKP-VBELN OPTIONAL
*"     VALUE(FROM_COMPANY) TYPE  VBADR-NAME1 OPTIONAL
*"     VALUE(FROM_CONTACT) TYPE  VBADR-NAME2 OPTIONAL
*"     VALUE(FROM_PHONE) TYPE  VBADR-TELF1 OPTIONAL
*"     VALUE(FROM_ADDRESS1) TYPE  VBADR-STRAS OPTIONAL
*"     VALUE(FROM_ADDRESS2) TYPE  VBADR-PFACH OPTIONAL
*"     VALUE(FROM_CITY) TYPE  VBADR-ORT01 OPTIONAL
*"     VALUE(FROM_STATE) TYPE  VBADR-REGIO OPTIONAL
*"     VALUE(FROM_POSTALCODE) TYPE  VBADR-PSTLZ OPTIONAL
*"     VALUE(FROM_COUNTRY) TYPE  VBADR-LAND1 OPTIONAL
*"     VALUE(PAYMENT_CODE) TYPE  CHAR35 OPTIONAL
*"     VALUE(PLANT) TYPE  WERKS_D OPTIONAL
*"     VALUE(COD_FLAG) OPTIONAL
*"  TABLES
*"      ALL_RATES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      PACKAGES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"----------------------------------------------------------------------

  DATA : lt_xml TYPE TABLE OF string,
             ls_xml TYPE string.

  DATA : ws_req TYPE string,
         ws_resp TYPE string.

  DATA : temp1 TYPE string,
         temp2 TYPE string.

  DATA :  req_len TYPE i,
          resp_len TYPE i.

  TYPES : BEGIN OF typ_rates_ups,
          service TYPE string,
          freight TYPE string,
          discount TYPE string,
          END OF typ_rates_ups.

  DATA : rates_ups TYPE STANDARD TABLE OF typ_rates_ups.
  DATA: ls_rates_ups TYPE typ_rates_ups.
  DATA: ls_carrierconfig TYPE /pweaver/cconfig.
  DATA: http_client TYPE REF TO if_http_client .

  DATA: l_ixml          TYPE REF TO if_ixml,
        l_streamfactory TYPE REF TO if_ixml_stream_factory,
        l_parser        TYPE REF TO if_ixml_parser,
        l_istream       TYPE REF TO if_ixml_istream,
        l_document      TYPE REF TO if_ixml_document.

  DATA : resp_xstring TYPE xstring.
  DATA: weight(20) TYPE c,
        ups_total_weight(20) TYPE c.


  SELECT SINGLE * FROM /pweaver/cconfig INTO ls_carrierconfig WHERE carriertype = 'TNT'
                                                              AND plant = plant
                                                              AND rate_shop = 'X'.

  CHECK sy-subrc = 0.

  REFRESH lt_xml.
  ls_xml = '<?xml version="1.0" standalone="no"?>'.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<PRICEREQUEST>'.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<LOGIN>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<COMPANY>' ls_carrierconfig-userid '</COMPANY>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<PASSWORD>' ls_carrierconfig-password '</PASSWORD>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<APPID>IN</APPID>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE
  '<DATASETS>'
'<COUNTRY>1.0</COUNTRY>'
'<CURRENCY>1.0</CURRENCY>'
'<POSTCODEMASK>1.0</POSTCODEMASK>'
'<TOWNGROUP>1.0</TOWNGROUP>'
'<SERVICE>1.0</SERVICE>'
'<OPTION>1.0</OPTION>'
'</DATASETS>'
 INTO ls_xml.
  APPEND ls_xml TO lt_xml.


*'<ORIGINCOUNTRY>GB</ORIGINCOUNTRY>'
*'<ORIGINTOWNNAME>ATHERSTONE</ORIGINTOWNNAME>'
*'<ORIGINPOSTCODE>CV9 1TT</ORIGINPOSTCODE>'
*'<ORIGINTOWNGROUP></ORIGINTOWNGROUP>'
*'<DESTCOUNTRY>CH</DESTCOUNTRY>'
*'<DESTTOWNNAME></DESTTOWNNAME>'
*'<DESTPOSTCODE>1700</DESTPOSTCODE>'
*'<DESTTOWNGROUP>AMS</DESTTOWNGROUP>'
*'<CONTYPE>D</CONTYPE>'
*'<CURRENCY>GBP</CURRENCY>'
*'<WEIGHT>0.2</WEIGHT>'
*'<VOLUME></VOLUME>'
*'<ACCOUNT>1234567</ACCOUNT>'
*'<ITEMS>1</ITEMS>'
*'</PRICECHECK>'
*'</PRICEREQUEST>'
  CONCATENATE '<PRICECHECK>'
        '<RATEID>RATE1</RATEID>'
        '<ORIGINCOUNTRY>' from_country '</ORIGINCOUNTRY>'
        '<ORIGINTOWNNAME>' from_city '</ORIGINTOWNNAME>'
        '<ORIGINPOSTCODE>' from_postalcode '</ORIGINPOSTCODE>'
'<ORIGINTOWNGROUP></ORIGINTOWNGROUP>'
'<DESTCOUNTRY>' shipto_country '</DESTCOUNTRY>'
'<DESTTOWNNAME>' shipto_city '</DESTTOWNNAME>'
'<DESTPOSTCODE>' shipto_postalcode '</DESTPOSTCODE>'
'<DESTTOWNGROUP></DESTTOWNGROUP>'
'<CONTYPE>D</CONTYPE>'
'<CURRENCY>' ls_carrierconfig-currencyunit '</CURRENCY>'
'<WEIGHT>0.2</WEIGHT>'
'<VOLUME></VOLUME>'
'<ACCOUNT>' ls_carrierconfig-accountnumber '</ACCOUNT>'
'<ITEMS>1</ITEMS>'
'</PRICECHECK>'
'</PRICEREQUEST>'
               INTO ls_xml.
  APPEND ls_xml TO lt_xml.

  DATA: weight_temp(16) TYPE p DECIMALS 2.

  LOOP AT packages.

*    PERFORM move_num_to_char_weight USING packages-brgew CHANGING weight.
    IF packages-brgew IS INITIAL.
      packages-brgew = 1.
    ENDIF.
    weight_temp = packages-brgew.
    weight = weight_temp.
    CONDENSE weight.

    DO packages-qty TIMES.
      ups_total_weight = ups_total_weight + packages-brgew.
    ENDDO.
  ENDLOOP.

  LOOP AT lt_xml INTO ls_xml.
    CONCATENATE ws_req ls_xml INTO ws_req.
  ENDLOOP.



  CLEAR: req_len.
  req_len = STRLEN( ws_req ).
*    move: req_len to txlen .

  req_len = req_len + 7.
  CONCATENATE 'xml_in=' ws_req INTO ws_req.


  CALL METHOD cl_http_client=>create
    EXPORTING
      host    = 'iConnection.tnt.com'
      service = '443'
      scheme  = '2'
    IMPORTING
      client  = http_client.


  IF sy-subrc <> 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
    WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
  ENDIF.
  http_client->propertytype_logon_popup = http_client->co_disabled.

  DATA: outtab TYPE TABLE OF string WITH HEADER LINE.
  DATA: utility TYPE REF TO cl_http_utility.
  CREATE OBJECT utility.
  DATA: encoded_username TYPE string,
        encoded_password TYPE string,
         decoded TYPE string.


  CALL METHOD cl_http_utility=>encode_base64
    EXPORTING
      unencoded = 'IntermecBV'
    RECEIVING
      encoded   = encoded_username.

  CALL METHOD cl_http_utility=>encode_base64
    EXPORTING
      unencoded = '1NT3rm3Cbv'
    RECEIVING
      encoded   = encoded_password.

  CALL METHOD http_client->request->set_header_field
    EXPORTING
      name  = '~request_method'
      value = 'POST'.
  CALL METHOD http_client->request->set_header_field
    EXPORTING
      name  = '~server_protocol'
      value = 'HTTP/1.0'.
  CALL METHOD http_client->request->set_header_field
    EXPORTING
      name  = '~request_uri'
      value = '/PriceGate.asp'.

  CALL METHOD http_client->request->set_header_field
    EXPORTING
      name  = 'Content-Type'
      value = 'application/x-www-form-urlencoded'.

  CALL METHOD http_client->authenticate
    EXPORTING
*    PROXY_AUTHENTICATION = ' '
*    CLIENT               =
      username             = 'IntermecBV'
      password             = '1NT3rm3Cbv'
*    LANGUAGE             =
      .

  CALL METHOD http_client->request->set_cdata
    EXPORTING
      data   = ws_req
      offset = 0
      length = req_len.

  CALL METHOD http_client->send
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2.

  CALL METHOD http_client->receive
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2
      http_processing_failed     = 3.


  CLEAR : ws_resp,resp_len.
  ws_resp = http_client->response->get_cdata( ).
  resp_len = STRLEN( ws_resp ).

  CALL METHOD http_client->close
    EXCEPTIONS
      http_invalid_state = 1
      OTHERS             = 2.
  IF sy-subrc <> 0.
*   MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*              WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
  ENDIF.


  cl_trex_char_utility=>convert_to_utf8( EXPORTING im_char_string = ws_resp
                                         IMPORTING ex_utf8_string = resp_xstring ).


* Creating the main iXML factory

  CALL METHOD cl_ixml=>create
*  EXPORTING
*    TYPE   = 0
    RECEIVING
      rval   = l_ixml.

* Creating a stream factory

  CALL METHOD l_ixml->create_stream_factory
    RECEIVING
      rval = l_streamfactory.

* Create a stream

  CALL METHOD l_streamfactory->create_istream_xstring
    EXPORTING
      string = resp_xstring
    RECEIVING
      rval   = l_istream.

* Creating a document

  CALL METHOD l_ixml->create_document
    RECEIVING
      rval = l_document.

* Create a Parser

  CALL METHOD l_ixml->create_parser
    EXPORTING
      document       = l_document
      istream        = l_istream
      stream_factory = l_streamfactory
    RECEIVING
      rval           = l_parser.

* If Parsing Failes
  IF l_parser->parse( ) NE 0.
    IF l_parser->num_errors( ) NE 0.
      DATA: parseerror TYPE REF TO if_ixml_parse_error,
      str TYPE string,
      i TYPE i,
      count TYPE i,
      index TYPE i.

      count = l_parser->num_errors( ).
*      WRITE: count, ' parse errors have occured:'.
      index = 0.
      WHILE index < count.
        parseerror = l_parser->get_error( index = index ).
        i = parseerror->get_line( ).
*        WRITE: 'line: ', i.
        i = parseerror->get_column( ).
*        WRITE: 'column: ', i.
        str = parseerror->get_reason( ).
*        WRITE: str.
        index = index + 1.
      ENDWHILE.
    ENDIF.
  ENDIF.

* Process the document
  IF l_parser->is_dom_generating( ) EQ 'X'.
*    PERFORM process_dhl_response  TABLES rates_ups USING l_document weight shipto_country.
  ENDIF."

  LOOP AT rates_ups INTO ls_rates_ups WHERE freight <> ''.
    all_rates-plant = packages-plant.
    all_rates-brgew = ups_total_weight.
    all_rates-carriertype = 'TNT'.
    all_rates-freight = ls_rates_ups-freight.
    all_rates-discount = ls_rates_ups-discount.
    SELECT SINGLE lifnr  INTO  all_rates-lifnr FROM /pweaver/cconfig WHERE
       carriertype = 'TNT' AND
       plant = plant AND
       servicetype = ls_rates_ups-service.
    IF sy-subrc = 0.
      APPEND all_rates.
    ENDIF.
  ENDLOOP.


  DATA: markup(10) TYPE c,
          lv_freight(10) TYPE p DECIMALS 2,
          lv_cfreight(10) TYPE c.

  SELECT SINGLE customer_freight FROM /pweaver/fuel INTO markup
                WHERE carriertype = 'TNT'.

  LOOP AT all_rates WHERE  carriertype = 'TNT'.
    lv_cfreight = all_rates-freight * markup.
    CONDENSE lv_cfreight.
    lv_freight = lv_cfreight.
    lv_cfreight = lv_freight.
    CONDENSE lv_cfreight.
    all_rates-freight = all_rates-freight - lv_cfreight.
    MODIFY all_rates INDEX sy-tabix.
    CLEAR markup.
  ENDLOOP.






ENDFUNCTION.
