FUNCTION /pweaver/fedex_rateshop.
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
*"     VALUE(REFERENCE) TYPE  LIKP-VBELN OPTIONAL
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
*"     VALUE(TOTAL_WEIGHT1) OPTIONAL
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
*        LT_XML1 TYPE TABLE OF STRING,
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
          discount_freight TYPE string,
          END OF typ_rates_ups.

  DATA: rlength TYPE i,
        txlen TYPE string  .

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
  DATA: weight(15) TYPE c,
        total_weight(15) TYPE c.

  DATA: BEGIN OF ls_service,
          name(4) TYPE c,
       END OF ls_service.

  DATA: packagecount(10) TYPE c.
  DATA: package_xml LIKE ls_xml.
  DATA : lt_packs TYPE TABLE OF string,
        lv_special_option TYPE STRING.

  DATA: lt_service LIKE STANDARD TABLE OF ls_service.
  SELECT SINGLE * FROM /pweaver/cconfig INTO ls_carrierconfig WHERE carriertype = 'FEDEX'
                                                              AND plant = plant
                                                              and rate_shop = 'X'.

CHECK SY-SUBRC = 0.
  APPEND '<?xml version="1.0" encoding="utf-8"?>' TO lt_xml.
  APPEND '<SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:SOAP-ENC="http://schemas.xmlsoap.org/soap/encoding/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">'
  TO lt_xml.
  APPEND '<SOAP-ENV:Body>' TO lt_xml.
  APPEND '<RateRequest xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.
  APPEND  '<WebAuthenticationDetail xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.
  APPEND '<CspCredential>' TO lt_xml.
  CONCATENATE '<Key>' ls_carrierconfig-cspuserid '</Key>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<Password>' ls_carrierconfig-csppassword '</Password>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  APPEND '</CspCredential>' TO lt_xml.
  APPEND '<UserCredential>' TO lt_xml.
  CONCATENATE '<Key>' ls_carrierconfig-userid '</Key>' INTO ls_xml.  "LS_CARRIERCONFIG-USERID
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<Password>' ls_carrierconfig-password '</Password>' INTO ls_xml. "LS_CARRIERCONFIG-PASSWORD
  APPEND ls_xml TO lt_xml.
  APPEND '</UserCredential>' TO lt_xml.
  APPEND '</WebAuthenticationDetail>' TO lt_xml.

  APPEND '<ClientDetail xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.
  CONCATENATE '<AccountNumber>' ls_carrierconfig-accountnumber '</AccountNumber>' INTO ls_xml. "LS_CARRIERCONFIG-ACCOUNTNUMBER
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<MeterNumber>' ls_carrierconfig-metnumber '</MeterNumber>' INTO ls_xml. "LS_CARRIERCONFIG-METNUMBER
  APPEND ls_xml TO lt_xml.
  APPEND '</ClientDetail>'  TO lt_xml.

  APPEND '<TransactionDetail xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.
  APPEND '<CustomerTransactionId>*** Rate Request v7 using VB.NET ***</CustomerTransactionId>' TO lt_xml.
  APPEND '</TransactionDetail>' TO lt_xml.

  APPEND '<Version xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.
  APPEND '<ServiceId>crs</ServiceId>' TO lt_xml.
  APPEND '<Major>7</Major>' TO lt_xml.
  APPEND '<Intermediate>0</Intermediate>' TO lt_xml.
  APPEND '<Minor>0</Minor>' TO lt_xml.
  APPEND '</Version>' TO lt_xml.
*******************
*  APPEND '<ReturnTransitAndCommit>true</ReturnTransitAndCommit>' TO lt_xml.
*  APPEND '<CarrierCodes>FXFR</CarrierCodes>' TO lt_xml.
**************************
  APPEND '<ReturnTransitAndCommit xmlns="http://fedex.com/ws/rate/v7">true</ReturnTransitAndCommit>' TO lt_xml.
  APPEND '<RequestedShipment xmlns="http://fedex.com/ws/rate/v7">' TO lt_xml.


  DATA: temp_weight(15) TYPE p DECIMALS 2.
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
      packagecount = packagecount + 1.
      CONDENSE packagecount.
      total_weight = total_weight + weight.
      CONDENSE total_weight.

      APPEND  '<RequestedPackageLineItems>' TO lt_packs.
      CONCATENATE '<SequenceNumber>' packagecount '</SequenceNumber>' INTO package_xml.
      APPEND package_xml TO lt_packs.
      CONCATENATE '<GroupNumber>' packagecount '</GroupNumber>' INTO package_xml.
       APPEND package_xml TO lt_packs.
       APPEND '<GroupPackageCount>1</GroupPackageCount>' TO lt_packs.
      APPEND '<Weight>' TO lt_packs.
      APPEND '<Units>LB</Units>' TO lt_packs.
      CONCATENATE '<Value>' weight '</Value>' INTO package_xml.
      APPEND package_xml TO lt_packs.
      APPEND '</Weight>' TO lt_packs.
      APPEND '<Dimensions>' TO lt_packs.
      CONCATENATE '<Length>' length '</Length>' INTO  package_xml.
      APPEND package_xml TO lt_packs.
      CONCATENATE '<Width>' width '</Width>' INTO  package_xml.
      APPEND package_xml TO lt_packs.
      CONCATENATE '<Height>' height '</Height>' INTO  package_xml.
      APPEND package_xml TO lt_packs.
      APPEND '<Units>IN</Units>' TO lt_packs.
      APPEND '</Dimensions>' TO lt_packs.
   IF signature_type IS NOT INITIAL.
      APPEND  '<SpecialServicesRequested>' TO lt_packs.
      CONCATENATE '<SpecialServiceTypes>' 'SIGNATURE_OPTION' '</SpecialServiceTypes>' INTO package_xml.
      APPEND package_xml TO lt_packs.
      APPEND '<SignatureOptionDetail>' TO lt_packs.
      APPEND '<OptionType>DIRECT</OptionType>' TO lt_packs.
      APPEND '</SignatureOptionDetail>' TO lt_packs.
      APPEND  '</SpecialServicesRequested>  ' TO lt_packs.
    ENDIF.
      APPEND '</RequestedPackageLineItems>' TO lt_packs.
    ENDDO.
  ENDLOOP.

  APPEND   '<TotalWeight>' TO lt_xml.
  APPEND '<Units>LB</Units>' TO lt_xml.
  CONCATENATE '<Value>' total_weight '</Value>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  APPEND '</TotalWeight>' TO lt_xml.

  APPEND '<Shipper>' TO lt_xml.
  APPEND '<Contact>' TO lt_xml.
  APPEND '<CompanyName />' TO lt_xml.
  APPEND '<PhoneNumber />' TO lt_xml.
  APPEND '</Contact>' TO lt_xml.
  APPEND '<Address>' TO lt_xml.
  APPEND '<StreetLines />' TO lt_xml.
  APPEND '<City />' TO lt_xml.
  CONCATENATE  '<StateOrProvinceCode>' from_state '</StateOrProvinceCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE  '<PostalCode>' from_postalcode '</PostalCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<CountryCode>' from_country '</CountryCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  APPEND '</Address>' TO lt_xml.
  APPEND '</Shipper>' TO   lt_xml.

  APPEND '<Recipient>' TO lt_xml.
  APPEND '<Contact>' TO lt_xml.
  APPEND '<CompanyName />' TO lt_xml.
  APPEND '<PhoneNumber />' TO lt_xml.
  APPEND '</Contact>' TO lt_xml.
  APPEND '<Address>' TO lt_xml.
  APPEND '<StreetLines />' TO lt_xml.
  APPEND '<City />' TO lt_xml.
  CONCATENATE  '<StateOrProvinceCode>' shipto_state '</StateOrProvinceCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE  '<PostalCode>' shipto_postalcode '</PostalCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  CONCATENATE '<CountryCode>' shipto_country '</CountryCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  IF residential_flag IS NOT INITIAL OR ls_carrierconfig-servicetype CS 'GROUND_HOME_DELIVERY' .
    APPEND '<Residential>true</Residential>' TO lt_xml.
*      lv_special_option = 'RES'.
  ENDIF.
  APPEND '</Address>' TO lt_xml.
  APPEND '</Recipient>' TO   lt_xml.

  APPEND   '<ShippingChargesPayment>' TO lt_xml.
  APPEND   '<Payor>' TO lt_xml.
  CONCATENATE '<AccountNumber>' ls_carrierconfig-accountnumber '</AccountNumber>' INTO ls_xml."108007494
  APPEND ls_xml TO lt_xml.

  CONCATENATE '<CountryCode>' from_country '</CountryCode>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  APPEND  '</Payor>' TO lt_xml.
  APPEND  '</ShippingChargesPayment>'   TO lt_xml.

  APPEND  '<SpecialServicesRequested>' TO lt_xml.

*  APPEND  '<SpecialServiceTypes>APPOINTMENT_DELIVERY</SpecialServiceTypes>' TO lt_xml.
 IF COD_AMOUNT IS NOT INITIAL.
  APPEND  '<SpecialServiceTypes>COD</SpecialServiceTypes>' TO LT_XML.
*  APPEND  '<SpecialServiceTypes>EMAIL_NOTIFICATION</SpecialServiceTypes>' TO LT_XML.
  APPEND  '<CodDetail>' TO LT_XML.
  APPEND  '<CollectionType>ANY</CollectionType>' TO LT_XML.
  APPEND  '</CodDetail>' TO LT_XML.
  APPEND  '<CodCollectionAmount>' TO LT_XML.
  APPEND  '<Currency>USD</Currency>' TO LT_XML.
   concatenate '<Amount>'   COD_AMOUNT '</Amount>' INTO ls_xml.
    APPEND ls_xml TO lt_xml.
*  APPEND  '<Amount>100</Amount>' TO LT_XML.
  APPEND  '</CodCollectionAmount>' TO LT_XML.
 ENDIF.

   IF saturday_flag IS NOT INITIAL.
    APPEND '<SpecialServiceTypes>SATURDAY_DELIVERY</SpecialServiceTypes>' TO lt_xml.
    lv_special_option = 'SAT'.
  ENDIF.



  APPEND  '</SpecialServicesRequested>  ' TO lt_xml.

  APPEND '<RateRequestTypes>LIST</RateRequestTypes>' TO lt_xml.

  CONCATENATE '<PackageCount>' packagecount '</PackageCount>' INTO ls_xml.
  APPEND ls_xml TO lt_xml.
  APPEND '<PackageDetail>INDIVIDUAL_PACKAGES</PackageDetail>' TO lt_xml.
  APPEND LINES OF lt_packs TO lt_xml.

*********************
*   APPEND '<HomeDeliveryPremiumDetail>' TO lt_xml.
*   APPEND '<HomeDeliveryPremiumType>APPOINTMENT</HomeDeliveryPremiumType>' TO lt_xml.
*   APPEND  '<Date>2013-03-05</Date>' TO lt_xml.
*   APPEND '<PhoneNumber>9999999999</PhoneNumber>' TO lt_xml.
*   APPEND  '</HomeDeliveryPremiumDetail>' TO lt_xml.
*********************************


***************
* IF insurance_amount IS NOT INITIAL.
*   CONCATENATE '<TotalInsuredValue>' insurance_amount '</TotalInsuredValue>' INTO ls_xml.
*   APPEND ls_xml TO lt_xml.
* ENDIF.
*  IF insurance_amount IS NOT INITIAL.
*    APPEND '<DeclaredValue>' TO lt_xml.
*    CONCATENATE '<Currency>' 'USD' '</Currency>' INTO ls_xml.
*    APPEND ls_xml TO lt_xml. CLEAR LS_XML.
*     CONCATENATE '<Amount>' insurance_amount '</Amount>' INTO ls_xml.
*    APPEND ls_xml TO lt_xml.
*     APPEND '</DeclaredValue>' TO lt_xml.
*  ENDIF.

  APPEND '</RequestedShipment>' TO lt_xml.
  APPEND '</RateRequest>' TO lt_xml.
  APPEND '</SOAP-ENV:Body>' TO lt_xml.
  APPEND '</SOAP-ENV:Envelope>  ' TO lt_xml.

  LOOP AT lt_xml INTO ls_xml.
    CONCATENATE ws_req ls_xml INTO ws_req.
  ENDLOOP.
*
*CALL FUNCTION 'GUI_DOWNLOAD'
*   EXPORTING
**       BIN_FILESIZE                    =
*     FILENAME                        = 'C:\Clients\FedEx_Rate_ReQUEST_1.xml'
*     FILETYPE                        = 'ASC'
**       APPEND                          = ' '
**       WRITE_FIELD_SEPARATOR           = ' '
**       HEADER                          = '00'
**       TRUNC_TRAILING_BLANKS           = ' '
*      WRITE_LF                        = 'X'
**       COL_SELECT                      = ' '
**       COL_SELECT_MASK                 = ' '
**       DAT_MODE                        = ' '
**       CONFIRM_OVERWRITE               = ' '
**       NO_AUTH_CHECK                   = ' '
**       CODEPAGE                        = ' '
**       IGNORE_CERR                     = ABAP_TRUE
**       REPLACEMENT                     = '#'
**       WRITE_BOM                       = ' '
**       TRUNC_TRAILING_BLANKS_EOL       = 'X'
**       WK1_N_FORMAT                    = ' '
**       WK1_N_SIZE                      = ' '
**       WK1_T_FORMAT                    = ' '
**       WK1_T_SIZE                      = ' '
**     IMPORTING
**       FILELENGTH                      =
*   TABLES
*     DATA_TAB                        = LT_XML
**       FIELDNAMES                      =
*  EXCEPTIONS
*    FILE_WRITE_ERROR                = 1
*    NO_BATCH                        = 2
*    GUI_REFUSE_FILETRANSFER         = 3
*    INVALID_TYPE                    = 4
*    NO_AUTHORITY                    = 5
*    UNKNOWN_ERROR                   = 6
*    HEADER_NOT_ALLOWED              = 7
*    SEPARATOR_NOT_ALLOWED           = 8
*    FILESIZE_NOT_ALLOWED            = 9
*    HEADER_TOO_LONG                 = 10
*    DP_ERROR_CREATE                 = 11
*    DP_ERROR_SEND                   = 12
*    DP_ERROR_WRITE                  = 13
*    UNKNOWN_DP_ERROR                = 14
*    ACCESS_DENIED                   = 15
*    DP_OUT_OF_MEMORY                = 16
*    DISK_FULL                       = 17
*    DP_TIMEOUT                      = 18
*    FILE_NOT_FOUND                  = 19
*    DATAPROVIDER_EXCEPTION          = 20
*    CONTROL_FLUSH_ERROR             = 21
*    OTHERS                          = 22
*           .
*  IF SY-SUBRC <> 0.
*    MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*  ENDIF.


*  DATA txlen TYPE string  .
  req_len = STRLEN( ws_req ).
  MOVE:  req_len  TO txlen .


  CALL METHOD cl_http_client=>create
    EXPORTING
*      host    = 'gateway.fedex.com'
      host    = 'ws.fedex.com' "FedEx gateway changes
      service = '443'
      scheme  = '2'
    IMPORTING
      client  = http_client.
  IF sy-subrc <> 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
               WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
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
*      value = '/web-services/'
      value = '/web-services/track'.   "FedEx WS url update


  CALL METHOD http_client->request->set_header_field
    EXPORTING
      name  = 'Content-Type'
      value = 'application/x-www-form-urlencoded; charset=utf-8'.
*      value = 'text/xml;charset=UTF-8'.    "FedEx WS url update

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
    REFRESH rates_ups.
    PERFORM  PROCESS_WSDL_FEDEX_DOM    TABLES RATES_UPS USING L_DOCUMENT WEIGHT SHIPTO_COUNTRY.
  ENDIF."

*  CLEAR total_weight.
*  total_weight = packages-qty * weight.
  DATA lv_lifnr TYPE lfa1-lifnr.

  LOOP AT rates_ups INTO ls_rates_ups.
    SELECT SINGLE lifnr FROM /pweaver/cconfig INTO lv_lifnr WHERE servicetype = ls_rates_ups-service.
    READ TABLE all_rates WITH KEY lifnr = lv_lifnr.
    IF sy-subrc <> 0.
      all_rates-plant = packages-plant.
      all_rates-carriertype = 'FEDEX'.
      all_rates-brgew =  total_weight1. "total_weight .
      all_rates-freight = ls_rates_ups-freight.
      all_rates-discount = ls_rates_ups-discount_freight.
      all_rates-lifnr = lv_lifnr.
      SELECT SINGLE description FROM /pweaver/cconfig INTO  all_rates-description WHERE servicetype = ls_rates_ups-service.
      APPEND all_rates.
    ELSE.
      all_rates-plant = plant.
      all_rates-carriertype = 'FEDEX'.
      all_rates-brgew = total_weight1 + all_rates-brgew.
      all_rates-freight = ls_rates_ups-freight + all_rates-freight.
      all_rates-discount = ls_rates_ups-discount_freight + all_rates-discount.
      all_rates-lifnr = lv_lifnr.
      SELECT SINGLE description FROM /pweaver/cconfig INTO  all_rates-description WHERE servicetype = ls_rates_ups-service.
      MODIFY all_rates INDEX sy-tabix.
    ENDIF.

  ENDLOOP.

  DATA: markup(10) TYPE c,
         lv_freight(10) TYPE p DECIMALS 2,
         lv_cfreight(10) TYPE c.

  SELECT SINGLE customer_freight FROM /pweaver/fuel INTO markup
                WHERE carriertype = 'FEDEX'.

  LOOP AT all_rates WHERE carriertype = 'FEDEX'.
    lv_cfreight = all_rates-freight * markup.
    CONDENSE lv_cfreight.
    lv_freight = lv_cfreight.
    lv_cfreight = lv_freight.
    CONDENSE lv_cfreight.
    all_rates-freight = all_rates-freight + lv_cfreight.
    MODIFY all_rates INDEX sy-tabix.
    CLEAR markup.

  ENDLOOP.





ENDFUNCTION.
