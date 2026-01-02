FUNCTION /pweaver/dhl_rateshop.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(CARRIERCONFIG) TYPE  /PWEAVER/CCONFIG OPTIONAL
*"     VALUE(SHIPTO_COMPANY) OPTIONAL
*"     VALUE(SHIPTO_CONTACT) OPTIONAL
*"     VALUE(SHIPTO_ADDRESS1) OPTIONAL
*"     VALUE(SHIPTO_PHONE) OPTIONAL
*"     VALUE(SHIPTO_CITY) OPTIONAL
*"     VALUE(SHIPTO_STATE) OPTIONAL
*"     VALUE(SHIPTO_POSTALCODE) OPTIONAL
*"     VALUE(SHIPTO_COUNTRY) OPTIONAL
*"     VALUE(REFERENCE) OPTIONAL
*"     VALUE(FROM_COMPANY) OPTIONAL
*"     VALUE(FROM_CONTACT) OPTIONAL
*"     VALUE(FROM_PHONE) OPTIONAL
*"     VALUE(FROM_ADDRESS1) OPTIONAL
*"     VALUE(FROM_ADDRESS2) OPTIONAL
*"     VALUE(FROM_CITY) OPTIONAL
*"     VALUE(FROM_STATE) OPTIONAL
*"     VALUE(FROM_POSTALCODE) OPTIONAL
*"     VALUE(FROM_COUNTRY) OPTIONAL
*"     VALUE(PAYMENT_CODE) OPTIONAL
*"     VALUE(PLANT) OPTIONAL
*"     VALUE(COD_FLAG) OPTIONAL
*"  EXPORTING
*"     VALUE(DHL_ERROR) TYPE  CHAR75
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
  TYPES : BEGIN OF typ_rates_dhl,
          service TYPE string,
          freight TYPE string,
          discount TYPE string,
          deliverydate TYPE string,
          END OF typ_rates_dhl.

  DATA: rlength TYPE i,
        txlen TYPE string  .

  DATA : rates_dhl TYPE STANDARD TABLE OF typ_rates_dhl.
  DATA: discount_rates TYPE STANDARD TABLE OF typ_rates_dhl WITH HEADER LINE.
  DATA: ls_rates_dhl TYPE typ_rates_dhl.
  DATA: ls_carrierconfig TYPE /pweaver/cconfig.
  DATA: http_client TYPE REF TO if_http_client .

  DATA: l_ixml          TYPE REF TO if_ixml,
        l_streamfactory TYPE REF TO if_ixml_stream_factory,
        l_parser        TYPE REF TO if_ixml_parser,
        l_istream       TYPE REF TO if_ixml_istream,
        l_document      TYPE REF TO if_ixml_document.

  DATA : resp_xstring TYPE xstring.
  DATA: weight(20) TYPE c,
        weight_temp(16) TYPE p DECIMALS 1,
        total_weight(20) TYPE c.

  DATA: BEGIN OF ls_service,
          name(4) TYPE c,
       END OF ls_service.

  DATA: ls_rfcdes TYPE rfcdes,
               lv_pw_proxy_host TYPE string,
               lv_pw_proxy_service TYPE string,
               lv_start_moff TYPE i,
               lv_end_moff TYPE i,
               lv_length TYPE i.

  DATA packagecount(10) TYPE c.
  DATA :t1(2), t2(2), t3(2).
*  DATA:shipdate LIKE sy-datum.
  DATA time TYPE sy-uzeit.
  DATA: temp_dimension(15) TYPE c.
  DATA: length(5),width(5),height(5).
  DATA:lv_lines(2) TYPE c,
       ls_product TYPE /pweaver/product.
  time = sy-uzeit.
  t1 = sy-uzeit+0(2).
  t2 = sy-uzeit+2(2).
  t3 = sy-uzeit+4(2).



  DATA: lt_carrierconfig TYPE TABLE OF /pweaver/cconfig.
  SELECT SINGLE * FROM /pweaver/cconfig INTO ls_carrierconfig WHERE carriertype = 'DHL'
                                                            AND        plant = plant
                                                            AND rate_shop = 'X'.

  CHECK sy-subrc = 0.
  APPEND ls_carrierconfig TO lt_carrierconfig.
  CLEAR: ls_carrierconfig-accountnumber.
*  APPEND ls_carrierconfig TO lt_carrierconfig.
  SELECT SINGLE * FROM /pweaver/product INTO ls_product WHERE plant EQ ls_carrierconfig-plant.
*  SELECT SINGLE * FROM rfcdes INTO ls_rfcdes WHERE rfcdest = 'UPS_RS'.
*  IF sy-subrc = 0.
*    FIND ALL OCCURRENCES OF 'G=' IN ls_rfcdes-rfcoptions RESPECTING CASE MATCH OFFSET lv_start_moff .
*    IF sy-subrc = 0.
*      FIND ALL OCCURRENCES OF ',g=' IN ls_rfcdes-rfcoptions RESPECTING CASE MATCH OFFSET lv_end_moff .
*      IF sy-subrc = 0.
*        lv_start_moff = lv_start_moff + 2.
*        lv_length =  lv_end_moff - lv_start_moff   .
*        lv_end_moff = lv_end_moff + 3.
*        lv_pw_proxy_host = ls_rfcdes-rfcoptions+lv_start_moff(lv_length).
*        lv_pw_proxy_service = ls_rfcdes-rfcoptions+lv_end_moff(4).
*      ENDIF.
*    ENDIF.
*  ENDIF.
*    endif.
**loop 2 times firts time to get the discount rate and the next to get the published rate.
  LOOP AT lt_carrierconfig INTO ls_carrierconfig.
    REFRESH lt_xml.
    CLEAR: ws_resp, ws_req.

    APPEND '<?xml version="1.0" encoding="UTF-8" ?>' TO lt_xml.
   APPEND '<p:DCTRequest xmlns:p="http://www.dhl.com" xmlns:p1="http://www.dhl.com/datatypes" xmlns:p2="http://www.dhl.com/DCTRequestdatatypes" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.dhl.com DCT-req.xsd">' TO
  lt_xml.
*  APPEND '<p:DCTRequest xsi:schemaLocation="http://www.dhl.com DCT-req.xsd ">' TO lt_xml.
    APPEND '<GetQuote>' TO lt_xml.
    APPEND '<Request>' TO lt_xml.
    APPEND '<ServiceHeader>' TO lt_xml.
    CONCATENATE '<MessageTime>' sy-datum+0(4) '-' sy-datum+4(2) '-'
  sy-datum+6(2)  'T' t1 ':' t2 ':' t3 '-' '08:00' '</MessageTime>' INTO
  ls_xml.
    APPEND ls_xml TO lt_xml.CLEAR ls_xml.
    DATA guid_32 TYPE guid_32.

    CALL FUNCTION 'GUID_CREATE'
      IMPORTING
        ev_guid_32 = guid_32.

    CONCATENATE '<MessageReference>' guid_32 '</MessageReference>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.CLEAR ls_xml.

    CONCATENATE '<SiteID>' ls_carrierconfig-userid '</SiteID>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Password>' ls_carrierconfig-password '</Password>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    APPEND '</ServiceHeader>' TO lt_xml.
    APPEND '</Request>' TO lt_xml.

    APPEND '<From>' TO lt_xml.
    CONCATENATE '<CountryCode>' from_country '</CountryCode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Postalcode>' from_postalcode '</Postalcode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<City>' from_city '</City>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Suburb>' from_state '</Suburb>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    APPEND '</From>' TO lt_xml.

    APPEND '<BkgDetails>' TO lt_xml.

    CONCATENATE '<PaymentCountryCode>' from_country '</PaymentCountryCode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Date>' sy-datum+0(4) '-' sy-datum+4(2) '-'
  sy-datum+6(2) '</Date>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
*  CONCATENATE '<ReadyTime>' 'PT' sy-uzeit+0(2) 'H' sy-uzeit+3(2) 'M' '</ReadyTime>' INTO ls_xml.
*  APPEND ls_xml TO lt_xml.
**  CONCATENATE '<ReadyTimeGMTOffset>' '+01:00' '</ReadyTimeGMTOffset>' INTO ls_xml.
**  APPEND ls_xml TO lt_xml.
    APPEND '<ReadyTime>PT10H21M</ReadyTime>' TO lt_xml.
    APPEND    '<ReadyTimeGMTOffset>+01:00</ReadyTimeGMTOffset>' TO lt_xml.
    CONCATENATE '<DimensionUnit>' ls_carrierconfig-dimensionunit '</DimensionUnit>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<WeightUnit>' ls_carrierconfig-weightunit '</WeightUnit>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    DESCRIBE TABLE packages LINES lv_lines.

    CONCATENATE '<NumberOfPieces>' lv_lines '</NumberOfPieces>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    APPEND '<Pieces>' TO lt_xml.


    CLEAR:  total_weight, packagecount.


    LOOP AT packages.
      weight_temp = packages-brgew.
      weight = weight_temp.
      CONDENSE weight.
      SPLIT packages-dimensions AT 'X' INTO length temp_dimension.
      SPLIT temp_dimension AT 'X' INTO width height.

      IF length  IS INITIAL.
        length  = '1'.
        width  = '1'.
        height  = '1'.
      ENDIF.

      DO packages-qty TIMES.
        total_weight = total_weight + packages-brgew.

        packagecount = packagecount + 1.
        CONDENSE packagecount.

        APPEND '<Piece>' TO lt_xml.
        CONCATENATE '<PieceID>' packagecount '</PieceID>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
        APPEND '<PackageTypeCode>BOX</PackageTypeCode>' TO lt_xml.
        CONCATENATE '<Height>' height '</Height>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
        CONCATENATE '<Depth>' width '</Depth>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
        CONCATENATE '<Width>' length '</Width>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
        CONCATENATE '<Weight>'  weight '</Weight>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
        APPEND '</Piece>' TO lt_xml.
      ENDDO.
    ENDLOOP.
    APPEND '</Pieces>' TO lt_xml.
    IF NOT ls_carrierconfig-accountnumber IS INITIAL.
      CONCATENATE '<PaymentAccountNumber>' ls_carrierconfig-accountnumber ' </PaymentAccountNumber>' INTO ls_xml.
      APPEND ls_xml TO lt_xml.
    ENDIF.

    DATA: eu_from_country TYPE t005-xegld,
         eu_to_country TYPE t005-xegld .
    SELECT SINGLE xegld FROM t005 INTO eu_from_country WHERE land1 = from_country.
    SELECT SINGLE xegld FROM t005 INTO eu_to_country WHERE land1 = shipto_country.
    IF  from_country <> shipto_country  .
      IF eu_from_country = 'X' AND eu_to_country = 'X'.
        CONCATENATE '<IsDutiable>' 'N' '</IsDutiable>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
      ELSE.
        CONCATENATE '<IsDutiable>' 'Y' '</IsDutiable>' INTO ls_xml.
        APPEND ls_xml TO lt_xml.
      ENDIF.
    ELSE.
      CONCATENATE '<IsDutiable>' 'N' '</IsDutiable>' INTO ls_xml.
      APPEND ls_xml TO lt_xml.
    ENDIF.
    CONCATENATE '<NetworkTypeCode>' 'AL' '</NetworkTypeCode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
*  APPEND '<QtdShp>' TO lt_xml.
**  CONCATENATE '<GlobalProductCode>' 'P' '</GlobalProductCode>' INTO ls_xml.
**  APPEND ls_xml TO lt_xml.
*  CONCATENATE '<LocalProductCode>' 'O' '</LocalProductCode>' INTO ls_xml.
*  APPEND ls_xml TO lt_xml.
*  APPEND '</QtdShp>' TO lt_xml.
    APPEND '</BkgDetails>' TO lt_xml.


    APPEND '<To>' TO lt_xml.
    CONCATENATE '<CountryCode>' shipto_country '</CountryCode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Postalcode>' shipto_postalcode '</Postalcode>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<City>' shipto_city '</City>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<Suburb>' shipto_state '</Suburb>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    APPEND '</To>' TO lt_xml.

    APPEND '<Dutiable>' TO lt_xml.
    CONCATENATE '<DeclaredCurrency>' ls_carrierconfig-currencyunit '</DeclaredCurrency>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    CONCATENATE '<DeclaredValue>' '1.0' '</DeclaredValue>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
    APPEND '</Dutiable>' TO lt_xml.

    APPEND '</GetQuote>' TO lt_xml.
    APPEND '</p:DCTRequest>' TO lt_xml.

*  DATA : filename_xml TYPE string.
**
*    IF ls_carrierconfig-accountnumber IS NOT INITIAL.
*      filename_xml = 'C:\Clients\dhl_published.xml'.
*    ELSEIF ls_carrierconfig-accountnumber IS INITIAL.
*      filename_xml = 'C:\Clients\dhl_discount.xml'.
*    ENDIF.
*
*CALL METHOD cl_gui_frontend_services=>gui_download
*       EXPORTING
**     BIN_FILESIZE              =
*         filename                  = filename_xml
*         filetype                  = 'ASC'
**     APPEND                    = SPACE
**     WRITE_FIELD_SEPARATOR     = SPACE
**     HEADER                    = '00'
**     TRUNC_TRAILING_BLANKS     = SPACE
**     WRITE_LF                  = 'X'
**     COL_SELECT                = SPACE
**     COL_SELECT_MASK           = SPACE
**     DAT_MODE                  = SPACE
**     CONFIRM_OVERWRITE         = SPACE
**     NO_AUTH_CHECK             = SPACE
**     CODEPAGE                  = SPACE
**     IGNORE_CERR               = ABAP_TRUE
**     REPLACEMENT               = '#'
**     WRITE_BOM                 = SPACE
**     TRUNC_TRAILING_BLANKS_EOL = 'X'
**     WK1_N_FORMAT              = SPACE
**     WK1_N_SIZE                = SPACE
**     WK1_T_FORMAT              = SPACE
**     WK1_T_SIZE                = SPACE
**   IMPORTING
**     FILELENGTH                =
*       CHANGING
*         data_tab                  = lt_xml
*       EXCEPTIONS
*         file_write_error          = 1
*         no_batch                  = 2
*         gui_refuse_filetransfer   = 3
*         invalid_type              = 4
*         no_authority              = 5
*         unknown_error             = 6
*         header_not_allowed        = 7
*         separator_not_allowed     = 8
*         filesize_not_allowed      = 9
*         header_too_long           = 10
*         dp_error_create           = 11
*         dp_error_send             = 12
*         dp_error_write            = 13
*         unknown_dp_error          = 14
*         access_denied             = 15
*         dp_out_of_memory          = 16
*         disk_full                 = 17
*         dp_timeout                = 18
*         file_not_found            = 19
*         dataprovider_exception    = 20
*         control_flush_error       = 21
*         not_supported_by_gui      = 22
*         error_no_gui              = 23
*         OTHERS                    = 24
*             .
*    IF sy-subrc <> 0.
**  MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
**             WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*    ENDIF.

    CLEAR ws_req.


    LOOP AT lt_xml INTO ls_xml.
      CONCATENATE ws_req ls_xml INTO ws_req.
    ENDLOOP.

    req_len = STRLEN( ws_req ).
    MOVE:  req_len  TO txlen .

    DATA: lv_pw_host TYPE string.

    lv_pw_host = ls_carrierconfig-url_confirm.
    lv_pw_proxy_host = ls_product-proxyip.
    lv_pw_proxy_service = ls_product-proxyportno.
    TRANSLATE lv_pw_host TO LOWER CASE.
    TRANSLATE lv_pw_proxy_host TO LOWER CASE.


    IF NOT lv_pw_proxy_host IS INITIAL.
      CALL METHOD cl_http_client=>create
        EXPORTING
          host          = lv_pw_host
          service       = '443'
          scheme        = '2'
          proxy_host    = lv_pw_proxy_host
          proxy_service = lv_pw_proxy_service
        IMPORTING
          client        = http_client.
      IF sy-subrc <> 0.
        MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
                   WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
      ENDIF.
    ELSE.
      CALL METHOD cl_http_client=>create
            EXPORTING
              host          =  lv_pw_host
              service       = '443'
              scheme        = '2'
*            proxy_host    = '10.130.254.99'
*            proxy_service = '8080'
            IMPORTING
              client        = http_client.
      IF sy-subrc <> 0.
        MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
                   WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
      ENDIF.
    ENDIF.


    http_client->propertytype_logon_popup = http_client->co_disabled.


    CALL METHOD http_client->request->set_header_field
      EXPORTING
        name  = '~request_method'
        value = 'POST'.

    CALL METHOD http_client->request->set_header_field
      EXPORTING
        name  = '~server_protocol'
        value = 'HTTP/1.1'.

    CALL METHOD http_client->request->set_header_field
      EXPORTING
        name  = '~request_uri'
        value = '/XMLShippingServlet'.


    CALL METHOD http_client->request->set_header_field
      EXPORTING
        name  = 'Content-Type'
        value = 'application/x-www-form-urlencoded; charset=utf-8'.

    CALL METHOD http_client->request->set_header_field
      EXPORTING
        name  = 'Content-Length'
        value = txlen.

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

    CLEAR ws_resp.

    ws_resp = http_client->response->get_cdata( ).

    REFRESH lt_xml.
    ls_xml = ws_resp.
    APPEND ls_xml TO lt_xml.

    DATA : filename_xml TYPE string.

    IF ls_carrierconfig-accountnumber IS NOT INITIAL.
      filename_xml = 'C:\Clients\dhl_published_response.xml'.
    ELSEIF ls_carrierconfig-accountnumber IS INITIAL.
      filename_xml = 'C:\Clients\dhl_discount_response.xml'.
    ENDIF.




    CALL METHOD http_client->close
      EXCEPTIONS
        http_invalid_state = 1
        OTHERS             = 2.
    IF sy-subrc <> 0.
* MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
    ENDIF.

    resp_len = STRLEN( ws_resp ).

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
      IF ls_carrierconfig-accountnumber IS INITIAL.
        REFRESH rates_dhl.
*    PERFORM PROCESS_FEDEX_DOM  TABLES RATES_UPS USING L_DOCUMENT WEIGHT SHIPTO_COUNTRY.
        PERFORM process_dhl_response  TABLES rates_dhl USING l_document weight shipto_country dhl_error.
      ELSE.
        PERFORM process_dhl_response  TABLES rates_dhl USING l_document weight shipto_country dhl_error.
      ENDIF.
    ENDIF."

  ENDLOOP.
  SORT rates_dhl ASCENDING.
  DELETE ADJACENT DUPLICATES FROM rates_dhl.
  LOOP AT rates_dhl INTO ls_rates_dhl WHERE freight <> ''.
    all_rates-plant = packages-plant.
    all_rates-brgew = total_weight.
    all_rates-carriertype = 'DHL'.
    all_rates-freight = ls_rates_dhl-freight.
    all_rates-deliverydate = ls_rates_dhl-deliverydate.
    READ TABLE discount_rates WITH KEY service = ls_rates_dhl-service.
    IF sy-subrc = 0.
      all_rates-discount = discount_rates-freight.
    ELSE.
      all_rates-discount = ls_rates_dhl-freight.
    ENDIF.

    IF ls_rates_dhl-service = 'U' AND eu_from_country = 'X' AND eu_to_country = 'X'.
      ls_rates_dhl-service = 'P'.
    ENDIF.
    SELECT SINGLE lifnr INTO all_rates-lifnr FROM /pweaver/cconfig
      WHERE carriertype = 'DHL'
      AND plant = plant
       AND servicetype = ls_rates_dhl-service.
    IF sy-subrc = 0.
      APPEND all_rates.
    ENDIF.
  ENDLOOP.



ENDFUNCTION.
