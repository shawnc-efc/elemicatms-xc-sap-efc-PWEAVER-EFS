FUNCTION /pweaver/ups_rateshop.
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
*"     VALUE(PAYMENT_CODE) TYPE  CHAR35 OPTIONAL
*"     VALUE(PLANT) TYPE  WERKS_D OPTIONAL
*"     VALUE(COD_FLAG) OPTIONAL
*"     VALUE(TOTAL_WEIGHT) OPTIONAL
*"     VALUE(SATURDAY_FLAG) OPTIONAL
*"     VALUE(SIGNATURE_TYPE) OPTIONAL
*"     VALUE(COD_AMOUNT) OPTIONAL
*"     VALUE(RESIDENTIAL_FLAG) OPTIONAL
*"     VALUE(INSURANCE_AMOUNT) OPTIONAL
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
          discount type string,
          days     TYPE D,
          END OF typ_rates_ups.

  DATA : rates_ups TYPE STANDARD TABLE OF typ_rates_ups.
  DATA: ls_rates_ups TYPE typ_rates_ups.
   DATA : rates_ups_timetransit TYPE STANDARD TABLE OF typ_rates_ups.
  DATA: ls_carrierconfig TYPE /PWEAVER/CCONFIG.
  DATA: http_client TYPE REF TO if_http_client .

  DATA: l_ixml          TYPE REF TO if_ixml,
        l_streamfactory TYPE REF TO if_ixml_stream_factory,
        l_parser        TYPE REF TO if_ixml_parser,
        l_istream       TYPE REF TO if_ixml_istream,
        l_document      TYPE REF TO if_ixml_document.

  DATA : resp_xstring TYPE xstring.
  DATA: weight(15) TYPE c,
        ups_total_weight(15) TYPE c,
        lv_special_option type string.


  SELECT SINGLE * FROM /PWEAVER/CCONFIG INTO ls_carrierconfig WHERE plant = plant
                                                              and   carriertype = 'UPS'
                                                              and  rate_shop = 'X'.

    check sy-subrc = 0.
  REFRESH lt_xml.
  ls_xml = '<?xml version=''1.0''?>'.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<AccessRequest xml:lang=''en-US''>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<AccessLicenseNumber>' ls_carrierconfig-licenseno '</AccessLicenseNumber>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<UserId>' ls_carrierconfig-userid '</UserId>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<Password>' ls_carrierconfig-password '</Password>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  ls_xml = '</AccessRequest>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<?xml version=''1.0''?>'
  '<RatingServiceSelectionRequest xml:lang=''en-US''>'
    '<Request>'
      '<TransactionReference>'
        '<CustomerContext>Rating and Service</CustomerContext>'
        '<XpciVersion>1.0001</XpciVersion>'
      '</TransactionReference>'
      '<RequestAction>Rate</RequestAction>'
      '<RequestOption>shop</RequestOption>'
    '</Request>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
   ls_xml =   '<PickupType><Code>01</Code></PickupType>'.
  append ls_xml to lt_xml.
  CONCATENATE '<Shipment>'
       '<Shipper>'
         '<ShipperNumber>' ls_carrierconfig-accountnumber '</ShipperNumber>'
         '<Address>'
       '<StateProvinceCode>' from_state '</StateProvinceCode>'
       '<PostalCode>' from_postalcode '</PostalCode>'
       '<CountryCode>' from_country '</CountryCode>'
         '</Address>'
       '</Shipper>'
       '<ShipTo>'
         '<Address>'
         '<City>' shipto_city '</City>'
         '<StateProvinceCode>' shipto_state '</StateProvinceCode>'
       '<PostalCode>' shipto_postalcode  '</PostalCode>'
       '<CountryCode>' shipto_country '</CountryCode>' into ls_xml.
    APPEND ls_xml TO lt_xml.
    if residential_flag is not initial.
     APPEND '<ResidentialAddress></ResidentialAddress>' TO lt_xml.
    ENDIF.
    CONCATENATE '</Address>'
       '</ShipTo>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.


  DATA: temp_weight(10) TYPE p DECIMALS 2.
  DATA: temp_dimension(15) TYPE c.
  DATA: length(5),width(5),height(5).


  LOOP AT packages.
    temp_weight = packages-brgew.
    weight = temp_weight.
    CONDENSE weight.
    SPLIT packages-dimensions AT 'X' INTO length temp_dimension.
    SPLIT temp_dimension AT 'X' INTO width height.

    IF length  IS INITIAL.
      length  = '1'.
      width  = '1'.
      height  = '1'.
    ENDIF.

    DO packages-qty TIMES.
      ups_total_weight = ups_total_weight + weight.
      CONCATENATE
       '<Package>'
             '<PackagingType>'
               '<Code>02</Code>'
               '<Description>Package </Description>'
             '</PackagingType>'
             '<Dimensions>'
             '<UnitOfMeasurement><Code>IN</Code></UnitOfMeasurement>'
             '<Length>' length '</Length>'
             '<Width>'  width  '</Width>'
             '<Height>' height  '</Height>'
             '</Dimensions>'
             '<Description>Rate Shopping </Description>'
             '<PackageWeight>'
               '<Weight>' weight '</Weight>'
             '</PackageWeight>' INTO ls_xml.
      APPEND ls_xml TO lt_xml.
      CLEAR ls_xml.


*      IF signature_type IS NOT INITIAL.
*        APPEND '<PackageServiceOptions>' TO lt_xml.
*        IF ( shipto_country EQ from_country )
*        OR ( shipto_country EQ 'PR' AND from_country EQ 'US' )
*        OR ( shipto_country EQ 'US' AND from_country EQ 'PR' ).
*          APPEND '<DeliveryConfirmation>' TO lt_xml.
*          APPEND '<DCISType>2</DCISType>' TO lt_xml.
*          APPEND ls_xml TO lt_xml.
*          APPEND '</DeliveryConfirmation>' TO lt_xml.
*        ENDIF.
*        APPEND '</PackageServiceOptions>' TO lt_xml.
*     ENDIF.
       APPEND '<PackageServiceOptions>' TO lt_xml.
        IF ( shipto_country EQ from_country )
        OR ( shipto_country EQ 'PR' AND from_country EQ 'US' )
        OR ( shipto_country EQ 'US' AND from_country EQ 'PR' ).
        IF signature_type IS NOT INITIAL.
           APPEND '<DeliveryConfirmation>' TO lt_xml.
          APPEND '<DCISType>2</DCISType>' TO lt_xml.
          APPEND ls_xml TO lt_xml.
          APPEND '</DeliveryConfirmation>' TO lt_xml.
        ENDIF.
        IF COD_AMOUNT IS NOT INITIAL.
         APPEND '<COD>' TO lt_xml.
           concatenate '<CODFundsCode>' '8' '</CODFundsCode>' INTO ls_xml.
           APPEND ls_xml TO lt_xml.
            APPEND '<CODAmount>' TO lt_xml.
            CONCATENATE '<CurrencyCode>' ls_carrierconfig-currencyunit '</CurrencyCode>' INTO ls_xml.
            APPEND ls_xml TO lt_xml.
            CONCATENATE '<MonetaryValue>' cod_amount '</MonetaryValue>' INTO ls_xml.
            APPEND ls_xml TO lt_xml.
            APPEND '</CODAmount>' TO lt_xml.
          APPEND '</COD>' TO lt_xml.
        ENDIF.
**        IF insurance_amount IS NOT INITIAL.
**         APPEND '<DeclaredValue>' TO lt_xml.
**           CONCATENATE '<CurrencyCode>' ls_carrierconfig-currencyunit '</CurrencyCode>' INTO ls_xml.
**            APPEND ls_xml TO lt_xml.
**            CONCATENATE '<MonetaryValue>' insurance_amount '</MonetaryValue>' INTO ls_xml.
**            APPEND ls_xml TO lt_xml.
**         APPEND '</DeclaredValue>' TO lt_xml.
**        ENDIF.
        ENDIF.
       APPEND '</PackageServiceOptions>' TO lt_xml.

     APPEND '</Package>' TO lt_xml.
      APPEND ls_xml TO lt_xml.
    ENDDO.
  ENDLOOP.

  APPEND '<ShipmentServiceOptions>' TO lt_xml.
  IF saturday_flag IS NOT INITIAL.
    APPEND '<SaturdayDelivery></SaturdayDelivery>' TO lt_xml.
    lv_special_option = 'SAT'.
  ENDIF.

  IF signature_type IS NOT INITIAL.
    IF ( shipto_country EQ from_country )
    OR ( shipto_country EQ 'PR' AND from_country EQ 'US' )
    OR ( shipto_country EQ 'US' AND from_country EQ 'PR' ).
    ELSE.
      APPEND '<DeliveryConfirmation>' TO lt_xml.
      APPEND '<DCISType>1</DCISType>' TO lt_xml.  "'1' (delivery confirmation), '2' (signature required), or '3' (adult
      APPEND ls_xml TO lt_xml.
      APPEND '</DeliveryConfirmation>' TO lt_xml.
    ENDIF.
  ENDIF.

**  COD amount possible for total shipments only EU origins.
*  IF COD_AMOUNT IS NOT INITIAL.
*   APPEND '<COD>' TO lt_xml.
**    concatenate '<CODCode>' '3' '</CODCode>' INTO ls_xml.
**     APPEND ls_xml TO lt_xml.
*     concatenate '<CODFundsCode>' '1' '</CODFundsCode>' INTO ls_xml.
*     APPEND ls_xml TO lt_xml.
*      APPEND '<CODAmount>' TO lt_xml.
**      CONCATENATE '<CurrencyCode>' ls_carrierconfig-currencyunit '</CurrencyCode>' INTO ls_xml.
**      APPEND ls_xml TO lt_xml.
**      CONCATENATE '<CODAmount>' COD_AMOUNT '</CODAmount>' INTO ls_xml.
**      APPEND ls_xml TO lt_xml.
*      CONCATENATE '<MonetaryValue>' cod_amount '</MonetaryValue>' INTO ls_xml.
*      APPEND ls_xml TO lt_xml.
*      APPEND '</CODAmount>' TO lt_xml.
*    APPEND '</COD>' TO lt_xml.
*  ENDIF.

   APPEND '</ShipmentServiceOptions>' TO lt_xml.

 CONCATENATE  '<RateInformation><NegotiatedRatesIndicator>' '</NegotiatedRatesIndicator></RateInformation>'
     INTO ls_xml.
  APPEND ls_xml TO lt_xml.

 CONCATENATE '</Shipment>'
  '</RatingServiceSelectionRequest>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.

  LOOP AT lt_xml INTO ls_xml.
    CONCATENATE ws_req ls_xml INTO ws_req.
  ENDLOOP.


  DATA txlen TYPE string  .
  req_len = STRLEN( ws_req ).
  MOVE:  req_len  TO txlen .

*
*CALL METHOD CL_GUI_FRONTEND_SERVICES=>GUI_DOWNLOAD
*  EXPORTING
**    BIN_FILESIZE              =
*    FILENAME                  = 'C:\Shipping\ecs\Request_Rate_ups.xml'
**    FILETYPE                  = 'ASC'
**    APPEND                    = SPACE
**    WRITE_FIELD_SEPARATOR     = SPACE
**    HEADER                    = '00'
**    TRUNC_TRAILING_BLANKS     = SPACE
**    WRITE_LF                  = 'X'
**    COL_SELECT                = SPACE
**    COL_SELECT_MASK           = SPACE
**    DAT_MODE                  = SPACE
**    CONFIRM_OVERWRITE         = SPACE
**    NO_AUTH_CHECK             = SPACE
**    CODEPAGE                  = SPACE
**    IGNORE_CERR               = ABAP_TRUE
**    REPLACEMENT               = '#'
**    WRITE_BOM                 = SPACE
**    TRUNC_TRAILING_BLANKS_EOL = 'X'
**    WK1_N_FORMAT              = SPACE
**    WK1_N_SIZE                = SPACE
**    WK1_T_FORMAT              = SPACE
**    WK1_T_SIZE                = SPACE
**  IMPORTING
**    FILELENGTH                =
*  CHANGING
*    DATA_TAB                  = lt_xml
**  EXCEPTIONS
**    FILE_WRITE_ERROR          = 1
**    NO_BATCH                  = 2
**    GUI_REFUSE_FILETRANSFER   = 3
**    INVALID_TYPE              = 4
**    NO_AUTHORITY              = 5
**    UNKNOWN_ERROR             = 6
**    HEADER_NOT_ALLOWED        = 7
**    SEPARATOR_NOT_ALLOWED     = 8
**    FILESIZE_NOT_ALLOWED      = 9
**    HEADER_TOO_LONG           = 10
**    DP_ERROR_CREATE           = 11
**    DP_ERROR_SEND             = 12
**    DP_ERROR_WRITE            = 13
**    UNKNOWN_DP_ERROR          = 14
**    ACCESS_DENIED             = 15
**    DP_OUT_OF_MEMORY          = 16
**    DISK_FULL                 = 17
**    DP_TIMEOUT                = 18
**    FILE_NOT_FOUND            = 19
**    DATAPROVIDER_EXCEPTION    = 20
**    CONTROL_FLUSH_ERROR       = 21
**    NOT_SUPPORTED_BY_GUI      = 22
**    ERROR_NO_GUI              = 23
**    others                    = 24
*        .
*IF SY-SUBRC <> 0.
** MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
**            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*ENDIF.



  CALL METHOD cl_http_client=>create_by_destination
    EXPORTING
      destination              = 'UPS_RS'
    IMPORTING
      client                   = http_client
    EXCEPTIONS
      argument_not_found       = 1
      destination_not_found    = 2
      destination_no_authority = 3
      plugin_not_active        = 4
      internal_error           = 5
      OTHERS                   = 6.
*  IF sy-subrc <> 0.
*    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
*               WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
*  ENDIF.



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

  ws_resp = http_client->response->get_cdata( ).
  resp_len = STRLEN( ws_resp ).

  cl_trex_char_utility=>convert_to_utf8( EXPORTING im_char_string = ws_resp
                                         IMPORTING ex_utf8_string = resp_xstring ).




*data test_tab1 type table of string.
*append ws_resp to test_tab1.
*
*CALL METHOD CL_GUI_FRONTEND_SERVICES=>GUI_DOWNLOAD
*  EXPORTING
**    BIN_FILESIZE              =
*    FILENAME                  = 'C:\Shipping\ecs\Responce_Rate_ups.xml'
**    FILETYPE                  = 'ASC'
**    APPEND                    = SPACE
**    WRITE_FIELD_SEPARATOR     = SPACE
**    HEADER                    = '00'
**    TRUNC_TRAILING_BLANKS     = SPACE
**    WRITE_LF                  = 'X'
**    COL_SELECT                = SPACE
**    COL_SELECT_MASK           = SPACE
**    DAT_MODE                  = SPACE
**    CONFIRM_OVERWRITE         = SPACE
**    NO_AUTH_CHECK             = SPACE
**    CODEPAGE                  = SPACE
**    IGNORE_CERR               = ABAP_TRUE
**    REPLACEMENT               = '#'
**    WRITE_BOM                 = SPACE
**    TRUNC_TRAILING_BLANKS_EOL = 'X'
**    WK1_N_FORMAT              = SPACE
**    WK1_N_SIZE                = SPACE
**    WK1_T_FORMAT              = SPACE
**    WK1_T_SIZE                = SPACE
**  IMPORTING
**    FILELENGTH                =
*  CHANGING
*    DATA_TAB                  = test_tab1
**  EXCEPTIONS
**    FILE_WRITE_ERROR          = 1
**    NO_BATCH                  = 2
**    GUI_REFUSE_FILETRANSFER   = 3
**    INVALID_TYPE              = 4
**    NO_AUTHORITY              = 5
**    UNKNOWN_ERROR             = 6
**    HEADER_NOT_ALLOWED        = 7
**    SEPARATOR_NOT_ALLOWED     = 8
**    FILESIZE_NOT_ALLOWED      = 9
**    HEADER_TOO_LONG           = 10
**    DP_ERROR_CREATE           = 11
**    DP_ERROR_SEND             = 12
**    DP_ERROR_WRITE            = 13
**    UNKNOWN_DP_ERROR          = 14
**    ACCESS_DENIED             = 15
**    DP_OUT_OF_MEMORY          = 16
**    DISK_FULL                 = 17
**    DP_TIMEOUT                = 18
**    FILE_NOT_FOUND            = 19
**    DATAPROVIDER_EXCEPTION    = 20
**    CONTROL_FLUSH_ERROR       = 21
**    NOT_SUPPORTED_BY_GUI      = 22
**    ERROR_NO_GUI              = 23
**    others                    = 24
*        .
*IF SY-SUBRC <> 0.
** MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
**            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*ENDIF.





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
    PERFORM  process_ups_parse_xml TABLES rates_ups USING l_document .
  ENDIF."

  LOOP AT rates_ups INTO ls_rates_ups.
    all_rates-plant = packages-plant.
    all_rates-brgew = total_weight."ups_total_weight.
    all_rates-carriertype = 'UPS'.
    all_rates-freight = ls_rates_ups-freight.
    all_rates-discount = ls_rates_ups-discount.
    all_rates-DELIVERYDATE = ls_rates_ups-days.
    all_rates-DESCRIPTION = ls_rates_ups-service.
    SELECT SINGLE lifnr INTO all_rates-lifnr FROM /PWEAVER/CCONFIG WHERE carriertype = 'UPS'
       AND servicetype = ls_rates_ups-service.
    IF sy-subrc = 0.
      APPEND all_rates.
    ENDIF.
  ENDLOOP.


  DATA: markup(10) TYPE c,
          lv_freight(10) TYPE p DECIMALS 2,
          lv_cfreight(10) TYPE c.

  SELECT SINGLE customer_freight FROM /pweaver/fuel INTO markup
                WHERE carriertype = 'UPS'.

  LOOP AT all_rates WHERE  carriertype = 'UPS'.
    lv_cfreight = all_rates-freight * markup.
    CONDENSE lv_cfreight.
    lv_freight = lv_cfreight.
    lv_cfreight = lv_freight.
    CONDENSE lv_cfreight.
    all_rates-freight = all_rates-freight + lv_cfreight.
    MODIFY all_rates INDEX sy-tabix.
  ENDLOOP.
*  ** Srart : Check timestamp for domestic or international services.
*  IF shipto_country EQ 'US'.
*    **Start :Read timestamp for ups ground.
IF ALL_RATES[] IS NOT INITIAL.
  DATA XFLAG TYPE C.
*    READ TABLE ALL_RATES WITH KEY PARTNER = 'UG'.
   READ TABLE ALL_RATES WITH KEY DESCRIPTION = '03'.
    IF SY-SUBRC EQ 0.
      XFLAG = 'X'.
    ELSE.
       READ TABLE ALL_RATES WITH KEY DESCRIPTION = '08'.
       IF SY-SUBRC EQ 0.
         XFLAG = 'X'.
       ENDIF.
    ENDIF.
  IF XFLAG = 'X'.
     CLEAR: lt_xml, ls_xml.
     CLEAR: ws_req,ws_resp.
     CLEAR: temp1,temp2.
     CLEAR: req_len,resp_len.
     CLEAR : rates_ups, ls_rates_ups,ls_carrierconfig.
     CLEAR : resp_xstring.
     CLEAR :  weight,ups_total_weight.

 SELECT SINGLE * FROM /PWEAVER/CCONFIG INTO ls_carrierconfig WHERE plant = plant
                                                              and   carriertype = 'UPS'
                                                              and  rate_shop = 'X'.
  REFRESH lt_xml.
  ls_xml = '<?xml version=''1.0''?>'.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<AccessRequest xml:lang=''en-US''>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<AccessLicenseNumber>' ls_carrierconfig-licenseno '</AccessLicenseNumber>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<UserId>' ls_carrierconfig-userid '</UserId>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<Password>' ls_carrierconfig-password '</Password>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  ls_xml = '</AccessRequest>'.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<?xml version=''1.0''?>'
  '<TimeInTransitRequest xml:lang=''en-US''>'
    '<Request>'
      '<TransactionReference>'
        '<CustomerContext>US</CustomerContext>'
       '<XpciVersion>1.0001</XpciVersion>'
      '</TransactionReference>'
      '<RequestAction>TimeInTransit</RequestAction>'
    '</Request>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<TransitFrom>'
     '<AddressArtifactFormat>'
       '<PoliticalDivision2></PoliticalDivision2>'
        '<PoliticalDivision1>' from_state '</PoliticalDivision1>'
         '<CountryCode>' from_country '</CountryCode>'
          '<PostcodePrimaryLow>' from_pOSTALCODE '</PostcodePrimaryLow>'
    '</AddressArtifactFormat>'
     '</TransitFrom>' INTO ls_xml.
    append ls_xml to lt_xml.

  CONCATENATE '<TransitTo>'
        '<AddressArtifactFormat>'
        '<PoliticalDivision1>' shipto_state '</PoliticalDivision1>'
        '<CountryCode>' shipto_country '</CountryCode>'
        '<PostcodePrimaryLow>' shipto_postalcode '</PostcodePrimaryLow>'
*        '<StateProvinceCode>' shipto_state '</StateProvinceCode>'
        '</AddressArtifactFormat>'
        '</TransitTo>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  LOOP AT packages.
    PERFORM move_num_to_char_weight USING packages-brgew CHANGING weight.

    IF packages-length  IS INITIAL.
      packages-length  = '1'.
      packages-width  = '1'.
      packages-height  = '1'.
    ENDIF.

    DO packages-qty TIMES.
      ups_total_weight = ups_total_weight + packages-brgew.
*      CONCATENATE
*       '<ShipmentWeight>'
*            '<UnitOfMeasurement>'
*            '<Code>KGS</Code>'
*            '<Description>Kilograms</Description>'
*            '</UnitOfMeasurement>'
*            '<Weight>' weight '</Weight>'
*            '</ShipmentWeight>' INTO ls_xml.
*      APPEND ls_xml TO lt_xml.
    ENDDO.
  ENDLOOP.
  CONDENSE ups_total_weight.
   CONCATENATE
       '<ShipmentWeight>'
            '<UnitOfMeasurement>'
            '<Code>KGS</Code>'
            '<Description>Kilograms</Description>'
            '</UnitOfMeasurement>'
            '<Weight>' weight '</Weight>'
            '</ShipmentWeight>' INTO ls_xml.
      APPEND ls_xml TO lt_xml.
  CONCATENATE     '<TotalPackagesInShipment>' ups_total_weight '</TotalPackagesInShipment>'INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  IF shipto_country NE 'US'.
  CONCATENATE '<InvoiceLineTotal>'
         '<CurrencyCode>USD</CurrencyCode>'
         '<MonetaryValue>345</MonetaryValue>'
         '</InvoiceLineTotal>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  ls_xml = '<DocumentsOnlyIndicator/>'.
  APPEND ls_xml TO lt_xml.
  ENDIF.
   CONCATENATE '<PickupDate>' SY-DATUM '</PickupDate>'
             '</TimeInTransitRequest>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  LOOP AT lt_xml INTO ls_xml.
    CONCATENATE ws_req ls_xml INTO ws_req.
  ENDLOOP.
   req_len = STRLEN( ws_req ).
  MOVE:  req_len  TO txlen .
  data time_test_tab type table of string.
append ws_req to time_test_tab.
  CALL METHOD cl_http_client=>create_by_destination
    EXPORTING
      destination              = 'UPS_TT'
    IMPORTING
      client                   = http_client
    EXCEPTIONS
      argument_not_found       = 1
      destination_not_found    = 2
      destination_no_authority = 3
      plugin_not_active        = 4
      internal_error           = 5
      OTHERS                   = 6.
  IF sy-subrc <> 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
               WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
  ENDIF.
  data time_test_tab1 type table of string.
append ws_req to time_test_tab1.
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

  ws_resp = http_client->response->get_cdata( ).
  resp_len = STRLEN( ws_resp ).
  CALL FUNCTION 'TREX_TEXT_TO_UTF8'
              EXPORTING
                TEXT                   = ws_resp
             IMPORTING
               BUFFER                 = resp_xstring
             EXCEPTIONS
               CONVERSION_ERROR       = 1
               OTHERS                 = 2
                      .
            IF SY-SUBRC <> 0.
               MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
                   WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
            ENDIF.
            data test_tab2 type table of string.
append ws_resp to test_tab2.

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
  IF l_parser->parse( ) NE 0.
    IF l_parser->num_errors( ) NE 0.
*      DATA: parseerror TYPE REF TO if_ixml_parse_error,
*      str TYPE string,
*      i TYPE i,
*      count TYPE i,
*      index TYPE i.
 clear: count,index,str ,parseerror.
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
   IF l_parser->is_dom_generating( ) EQ 'X'.
   PERFORM process_ups_timetransit_dom  TABLES rates_ups_timetransit USING l_document plant .
  ENDIF."
  LOOP AT rates_ups_timetransit INTO ls_rates_ups.
* READ TABLE ALL_RATES WITH KEY PARTNER = LS_RATES_UPS-SERVICE.
  IF LS_RATES_UPS-SERVICE EQ 'GND'.
*    READ TABLE ALL_RATES WITH KEY PARTNER = 'UG'.
    READ TABLE ALL_RATES WITH KEY DESCRIPTION = '03'.
     IF SY-SUBRC EQ 0.
      ALL_RATES-DELIVERYDATE = LS_RATES_UPS-DAYS.
      MODIFY ALL_RATES INDEX SY-TABIX.
     ENDIF.
  ENDIF.

 ENDLOOP.
  ENDIF.
ENDIF.




*
*
*
*
*

ENDFUNCTION.
