FUNCTION /PWEAVER/LTL_RATESHOP.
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
*"     VALUE(LTL_WEIGHT) OPTIONAL
*"     VALUE(LTLWEIGHT) OPTIONAL
*"     VALUE(LTL_CLASS) OPTIONAL
*"  TABLES
*"      ALL_RATES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      PACKAGES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"----------------------------------------------------------------------
*
* DATA : LT_XML TYPE TABLE OF STRING,
**        LT_XML1 TYPE TABLE OF STRING,
*             LS_XML TYPE STRING.
*
*  DATA : WS_REQ TYPE STRING,
*         WS_RESP TYPE STRING.
*
*  DATA : TEMP1 TYPE STRING,
*         TEMP2 TYPE STRING.
*
*  DATA :  REQ_LEN TYPE I,
*          RESP_LEN TYPE I.
*
*  TYPES : BEGIN OF TYP_RATES_UPS,
*          SERVICE TYPE STRING,
*          FREIGHT TYPE STRING,
*          DISCOUNT_FREIGHT TYPE STRING,
*          END OF TYP_RATES_UPS.
*
*  DATA: RLENGTH TYPE I,
*        TXLEN TYPE STRING  .
*
*  DATA : RATES_UPS TYPE STANDARD TABLE OF TYP_RATES_UPS.
*  DATA: LS_RATES_UPS TYPE TYP_RATES_UPS.
*  DATA: LS_CARRIERCONFIG TYPE /PWEAVER/CCONFIG.
*  DATA: HTTP_CLIENT TYPE REF TO IF_HTTP_CLIENT .
*
*  DATA: L_IXML          TYPE REF TO IF_IXML,
*        L_STREAMFACTORY TYPE REF TO IF_IXML_STREAM_FACTORY,
*        L_PARSER        TYPE REF TO IF_IXML_PARSER,
*        L_ISTREAM       TYPE REF TO IF_IXML_ISTREAM,
*        L_DOCUMENT      TYPE REF TO IF_IXML_DOCUMENT.
*
*  DATA : RESP_XSTRING TYPE XSTRING.
*  DATA: WEIGHT(5) TYPE C,
*        TOTAL_WEIGHT(15) TYPE C.
*
*  DATA: BEGIN OF LS_SERVICE,
*          NAME(4) TYPE C,
*       END OF LS_SERVICE.
*
*  DATA: PACKAGECOUNT(10) TYPE C.
*  DATA: PACKAGE_XML LIKE LS_XML.
*  DATA : LT_PACKS TYPE TABLE OF STRING.
*
*  DATA: LT_SERVICE LIKE STANDARD TABLE OF LS_SERVICE.
*  SELECT SINGLE * FROM /PWEAVER/CCONFIG INTO LS_CARRIERCONFIG WHERE CARRIERTYPE = 'FEDEX'
*                                                              AND PLANT = PLANT.
*
*
* APPEND '<?xml version="1.0" encoding="utf-8"?>' TO LT_XML.
*  APPEND '<SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:SOAP-ENC="http://schemas.xmlsoap.org/soap/encoding/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">'
*  TO LT_XML.
*  APPEND '<SOAP-ENV:Body>' TO LT_XML.
*  APPEND '<RateRequest xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*  APPEND  '<WebAuthenticationDetail xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*  APPEND '<CspCredential>' TO LT_XML.
*  CONCATENATE '<Key>' LS_CARRIERCONFIG-CSPUSERID '</Key>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE '<Password>' LS_CARRIERCONFIG-CSPPASSWORD '</Password>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  APPEND '</CspCredential>' TO LT_XML.
*  APPEND '<UserCredential>' TO LT_XML.
*  CONCATENATE '<Key>' LS_CARRIERCONFIG-userid '</Key>' INTO LS_XML.  "LS_CARRIERCONFIG-USERID
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE '<Password>' LS_CARRIERCONFIG-password '</Password>' INTO LS_XML. "LS_CARRIERCONFIG-PASSWORD
*  APPEND LS_XML TO LT_XML.
*  APPEND '</UserCredential>' TO LT_XML.
*  APPEND '</WebAuthenticationDetail>' TO LT_XML.
*
*  APPEND '<ClientDetail xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*  CONCATENATE '<AccountNumber>' ls_carrierconfig-accountnumber '</AccountNumber>' INTO LS_XML. "LS_CARRIERCONFIG-ACCOUNTNUMBER
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE '<MeterNumber>' ls_carrierconfig-metnumber '</MeterNumber>' INTO LS_XML. "LS_CARRIERCONFIG-METNUMBER
*  APPEND LS_XML TO LT_XML.
*  APPEND '</ClientDetail>'  TO LT_XML.
*
*  APPEND '<TransactionDetail xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*  APPEND '<CustomerTransactionId>*** Rate Request v7 using VB.NET ***</CustomerTransactionId>' TO LT_XML.
*  APPEND '</TransactionDetail>' TO LT_XML.
*
*  APPEND '<Version xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*  APPEND '<ServiceId>crs</ServiceId>' TO LT_XML.
*  APPEND '<Major>7</Major>' TO LT_XML.
*  APPEND '<Intermediate>0</Intermediate>' TO LT_XML.
*  APPEND '<Minor>0</Minor>' TO LT_XML.
*  APPEND '</Version>' TO LT_XML.
*
*  APPEND '<ReturnTransitAndCommit xmlns="http://fedex.com/ws/rate/v7">true</ReturnTransitAndCommit>' TO LT_XML.
*  APPEND '<RequestedShipment xmlns="http://fedex.com/ws/rate/v7">' TO LT_XML.
*
*
*data: temp_weight type p decimals 2.
* DATA: temp_dimension(15) TYPE c.
*  DATA: length(5),width(5),height(5).
*
*  LOOP AT PACKAGES.
*    temp_weight = packages-brgew.
*    weight = temp_weight.
*    condense weight.
*    SPLIT PACKAGES-dimensions AT 'X' INTO length temp_dimension.
*    SPLIT temp_dimension AT 'X' INTO width height.
*
*    IF LENGTH  IS INITIAL.
*      lENGTH  = '1'.
*      WIDTH  = '1'.
*      HEIGHT  = '1'.
*    ENDIF.
*
*
*    DO PACKAGES-QTY TIMES.
*      PACKAGECOUNT = PACKAGECOUNT + 1.
*      CONDENSE PACKAGECOUNT.
*      TOTAL_WEIGHT = TOTAL_WEIGHT + WEIGHT.
*      CONDENSE TOTAL_WEIGHT.
*
*      APPEND  '<RequestedPackageLineItems>' TO LT_PACKS.
*      CONCATENATE '<SequenceNumber>' PACKAGECOUNT '</SequenceNumber>' INTO PACKAGE_XML.
*      APPEND PACKAGE_XML TO LT_PACKS.
*      APPEND '<Weight>' TO LT_PACKS.
*      APPEND '<Units>LB</Units>' TO LT_PACKS.
*      CONCATENATE '<Value>' WEIGHT '</Value>' INTO PACKAGE_XML.
*      APPEND PACKAGE_XML TO LT_PACKS.
*      APPEND '</Weight>' TO LT_PACKS.
*      APPEND '</RequestedPackageLineItems>' TO LT_PACKS.
*
*    ENDDO.
*  ENDLOOP.
*
*
*  APPEND   '<TotalWeight>' TO LT_XML.
*  APPEND '<Units>LB</Units>' TO LT_XML.
*  CONCATENATE '<Value>' TOTAL_WEIGHT '</Value>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  APPEND '</TotalWeight>' TO LT_XML.
*
*
*  APPEND '<Shipper>' TO LT_XML.
*  APPEND '<Contact>' TO LT_XML.
*  APPEND '<CompanyName />' TO LT_XML.
*  APPEND '<PhoneNumber />' TO LT_XML.
*  APPEND '</Contact>' TO LT_XML.
*  APPEND '<Address>' TO LT_XML.
*  APPEND '<StreetLines />' TO LT_XML.
*  APPEND '<City />' TO LT_XML.
*  CONCATENATE  '<StateOrProvinceCode>' FROM_STATE '</StateOrProvinceCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE  '<PostalCode>' FROM_PostalCODE '</PostalCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE '<CountryCode>' FROM_COUNTRY '</CountryCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  APPEND '</Address>' TO LT_XML.
*  APPEND '</Shipper>' TO   LT_XML.
*
*  APPEND '<Recipient>' TO LT_XML.
*  APPEND '<Contact>' TO LT_XML.
*  APPEND '<CompanyName />' TO LT_XML.
*  APPEND '<PhoneNumber />' TO LT_XML.
*  APPEND '</Contact>' TO LT_XML.
*  APPEND '<Address>' TO LT_XML.
*  APPEND '<StreetLines />' TO LT_XML.
*  APPEND '<City />' TO LT_XML.
*  CONCATENATE  '<StateOrProvinceCode>' SHIPTO_STATE '</StateOrProvinceCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE  '<PostalCode>' SHIPTO_PostalCODE '</PostalCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  CONCATENATE '<CountryCode>' SHIPTO_COUNTRY '</CountryCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  APPEND '</Address>' TO LT_XML.
*  APPEND '</Recipient>' TO   LT_XML.
*
*  APPEND   '<ShippingChargesPayment>' TO LT_XML.
*  APPEND   '<Payor>' TO LT_XML.
*  CONCATENATE '<AccountNumber>' LS_CARRIERCONFIG-ACCOUNTNUMBER '</AccountNumber>' INTO LS_XML. "108007494
*  APPEND LS_XML TO LT_XML.
*
*  CONCATENATE '<CountryCode>' FROM_COUNTRY '</CountryCode>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*  APPEND  '</Payor>' TO LT_XML.
*  APPEND  '</ShippingChargesPayment>'   TO LT_XML.
*
*  APPEND  '<SpecialServicesRequested>' TO LT_XML.
**  APPEND  '<SpecialServiceTypes>COD</SpecialServiceTypes>' TO LT_XML.
**  APPEND  '<SpecialServiceTypes>EMAIL_NOTIFICATION</SpecialServiceTypes>' TO LT_XML.
**  APPEND  '<CodDetail>' TO LT_XML.
**  APPEND  '<CollectionType>ANY</CollectionType>' TO LT_XML.
**  APPEND  '</CodDetail>' TO LT_XML.
**  APPEND  '<CodCollectionAmount>' TO LT_XML.
**  APPEND  '<Currency>USD</Currency>' TO LT_XML.
**  APPEND  '<Amount>100</Amount>' TO LT_XML.
**  APPEND  '</CodCollectionAmount>' TO LT_XML.
*  APPEND  '</SpecialServicesRequested>  ' TO LT_XML.
*
*  APPEND '<RateRequestTypes>LIST</RateRequestTypes>' TO LT_XML.
*
*  CONCATENATE '<PackageCount>' PACKAGECOUNT '</PackageCount>' INTO LS_XML.
*  APPEND LS_XML TO LT_XML.
*
*  APPEND '<PackageDetail>INDIVIDUAL_PACKAGES</PackageDetail>' TO LT_XML.
*
*  APPEND LINES OF LT_PACKS TO LT_XML.
*
*  APPEND '</RequestedShipment>' TO LT_XML.
*
*
*  APPEND '</RateRequest>' TO LT_XML.
*
*  APPEND '</SOAP-ENV:Body>' TO LT_XML.
*  APPEND '</SOAP-ENV:Envelope>  ' TO LT_XML.
***  APPEND '<?xml version="1.0" encoding="utf-8"?>' to lt_xml.
*** APPEND
***'<RateRequest xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">'
***  to lt_xml.
***
***
***  CONCATENATE
*** '<WebAuthenticationDetail xmlns="http://fedex.com/ws/rate/v7">'
****   '<CspCredential>'
****     '<Key>' LS_CARRIERCONFIG-CSPUSERID '</Key>'
****     '<Password>' LS_CARRIERCONFIG-CSPPASSWORD '</Password>'
****   '</CspCredential>'
****   '<UserCredential>'
****     '<Key>' LS_CARRIERCONFIG-USERID '</Key>'
****     '<Password>' LS_CARRIERCONFIG-PASSWORD '</Password>'
****   '</UserCredential>'
*** '<CspCredential><Key>XxjJ4Q6Oq7LDKAKI</Key><Password>WxN0qZC4qD5u7RKi8TYyCpxDF</Password></CspCredential>'
***   '<UserCredential><Key>yoXTy2SgVICQL8lv</Key><Password>TqfCN9qmWfdPBtOzOSuQOQGaO</Password></UserCredential>'
*** '</WebAuthenticationDetail>'
***  '<ClientDetail xmlns="http://fedex.com/ws/rate/v7">'
****    '<AccountNumber>' LS_CARRIERCONFIG-ACCOUNTNUMBER '</AccountNumber>'
**** '<MeterNumber>' LS_CARRIERCONFIG-METNUMBER '</MeterNumber>'
***'<AccountNumber>108007494</AccountNumber><MeterNumber>101962144</MeterNumber>'
*** '</ClientDetail>'
*** INTO LS_XML.
***  APPEND LS_XML TO LT_XML.
***
***  CONCATENATE
***  '<TransactionDetail xmlns="http://fedex.com/ws/rate/v7">'
***      '<CustomerTransactionId>*** Rate Request v7 using VB.NET ***</CustomerTransactionId>'
***    '</TransactionDetail>'
***    '<Version xmlns="http://fedex.com/ws/rate/v7">'
***      '<ServiceId>crs</ServiceId>'
***      '<Major>7</Major>'
***      '<Intermediate>0</Intermediate>'
***      '<Minor>0</Minor>'
***    '</Version>'
***    '<ReturnTransitAndCommit xmlns="http://fedex.com/ws/rate/v7">true</ReturnTransitAndCommit>'
***    '<RequestedShipment xmlns="http://fedex.com/ws/rate/v7">'
***    INTO LS_XML.
***  APPEND LS_XML TO LT_XML.
***
***
***
***  DATA: PACKAGECOUNT(10) TYPE C.
***  DATA: PACKAGE_XML LIKE LS_XML.
***  LOOP AT PACKAGES.
***    PERFORM MOVE_NUM_TO_CHAR_WEIGHT USING PACKAGES-BRGEW CHANGING WEIGHT.
***
***    IF PACKAGES-LENGTH  IS INITIAL.
***      PACKAGES-LENGTH  = '1'.
***      PACKAGES-WIDTH  = '1'.
***      PACKAGES-HEIGHT  = '1'.
***    ENDIF.
***
***
***    DO PACKAGES-QTY TIMES.
***      PACKAGECOUNT = PACKAGECOUNT + 1.
***      CONDENSE PACKAGECOUNT.
***      TOTAL_WEIGHT = TOTAL_WEIGHT + WEIGHT.
***      CONCATENATE
***
***    '<RequestedPackageLineItems>'
***      '<SequenceNumber>' PACKAGECOUNT '</SequenceNumber>'
***      '<Weight>'
***        '<Units>LB</Units>'
***        '<Value>' WEIGHT '</Value>'
***      '</Weight>'
***    '</RequestedPackageLineItems>'
***      INTO PACKAGE_XML.
***
***    ENDDO.
***  ENDLOOP.
***
***
***
***  CONCATENATE
***  '<TotalWeight>'
***        '<Units>' 'LB' '</Units>'
***        '<Value>' TOTAL_WEIGHT '</Value>'
***      '</TotalWeight>'
***       '</RequestedShipment>'
***  '</RateRequest>'
***      INTO LS_XML.
***  APPEND LS_XML TO LT_XML.
***
***  CONCATENATE
***
***     '<Shipper>'
***       '<Contact>'
***         '<CompanyName />'
***         '<PhoneNumber />'
***       '</Contact>'
***       '<Address>'
***         '<StreetLines />'
***         '<City />'
***         '<StateOrProvinceCode>' SHIPFROM_STATE '</StateOrProvinceCode>'
***         '<PostalCode>' SHIPFROM_PCODE '</PostalCode>'
***         '<CountryCode>' SHIPFROM_COUNTRY '</CountryCode>'
***       '</Address>'
***     '</Shipper>'
***     '<Recipient>'
***       '<Contact>'
***         '<CompanyName />'
***         '<PhoneNumber />'
***       '</Contact>'
***       '<Address>'
***         '<StreetLines />'
***         '<City />'
***         '<StateOrProvinceCode>' SHIPTO_STATE '</StateOrProvinceCode>'
***         '<PostalCode>' SHIPTO_PCODE '</PostalCode>'
***         '<CountryCode>' SHIPTO_COUNTRY '</CountryCode>'
***       '</Address>'
***     '</Recipient>'
***     '<ShippingChargesPayment>'
***       '<Payor>'
****         '<AccountNumber>' LS_CARRIERCONFIG-ACCOUNTNUMBER '</AccountNumber>'
***'<AccountNumber>108007494</AccountNumber>'
***         '<CountryCode>' SHIPFROM_COUNTRY '</CountryCode>'
***       '</Payor>'
***     '</ShippingChargesPayment>'
***     '<RateRequestTypes>ACCOUNT</RateRequestTypes>'
***      '<PackageCount>' PACKAGECOUNT '</PackageCount>'
***     '<PackageDetail>INDIVIDUAL_PACKAGES</PackageDetail>'
***    INTO LS_XML.
***  APPEND LS_XML TO LT_XML.
***
***
***  APPEND PACKAGE_XML TO LT_XML.
***
***  APPEND '</RequestedShipment></RateRequest>' TO LT_XML.
***
***
**  CLEAR WS_REQ.
**  refresh lt_xml.
*CALL FUNCTION 'GUI_DOWNLOAD'
*   EXPORTING
**       BIN_FILESIZE                    =
*     FILENAME                        = 'C:\FedEx_Rate_ReQUEST.xml'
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
*
**  CALL FUNCTION 'GUI_UPLOAD'
**    EXPORTING
**      FILENAME                      = 'C:\Req_RATE.XML'
**    FILETYPE                      = 'ASC'
**    HAS_FIELD_SEPARATOR           = ' '
**    HEADER_LENGTH                 = 0
**    READ_BY_LINE                  = 'X'
**    DAT_MODE                      = ' '
**    CODEPAGE                      = ' '
**    IGNORE_CERR                   = ABAP_TRUE
**    REPLACEMENT                   = '#'
**    CHECK_BOM                     = ' '
**    VIRUS_SCAN_PROFILE            =
**    NO_AUTH_CHECK                 = ' '
**  IMPORTING
**    FILELENGTH                    =
**    HEADER                        =
**    TABLES
**      DATA_TAB                      = LT_XML
**   EXCEPTIONS
**     FILE_OPEN_ERROR               = 1
**     FILE_READ_ERROR               = 2
**     NO_BATCH                      = 3
**     GUI_REFUSE_FILETRANSFER       = 4
**     INVALID_TYPE                  = 5
**     NO_AUTHORITY                  = 6
**     UNKNOWN_ERROR                 = 7
**     BAD_DATA_FORMAT               = 8
**     HEADER_NOT_ALLOWED            = 9
**     SEPARATOR_NOT_ALLOWED         = 10
**     HEADER_TOO_LONG               = 11
**     UNKNOWN_DP_ERROR              = 12
**     ACCESS_DENIED                 = 13
**     DP_OUT_OF_MEMORY              = 14
**     DISK_FULL                     = 15
**     DP_TIMEOUT                    = 16
**     OTHERS                        = 17
**            .
**  IF SY-SUBRC <> 0.
** MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
**         WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
**  ENDIF.
*
*
*  LOOP AT LT_XML INTO LS_XML.
*    CONCATENATE WS_REQ LS_XML INTO WS_REQ.
*  ENDLOOP.
*
*  REQ_LEN = STRLEN( WS_REQ ).
*  MOVE:  REQ_LEN  TO TXLEN .
*
*
*
*  CALL METHOD CL_HTTP_CLIENT=>CREATE
*    EXPORTING
*      HOST    = 'gateway.fedex.com'
*      SERVICE = '443'
*      SCHEME  = '2'
*    IMPORTING
*      CLIENT  = HTTP_CLIENT.
*  IF SY-SUBRC <> 0.
*    MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*               WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*  ENDIF.
*
*  HTTP_CLIENT->PROPERTYTYPE_LOGON_POPUP = HTTP_CLIENT->CO_DISABLED.
*
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_HEADER_FIELD
*    EXPORTING
*      NAME  = '~request_method'
*      VALUE = 'POST'.
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_HEADER_FIELD
*    EXPORTING
*      NAME  = '~server_protocol'
*      VALUE = 'HTTP/1.1'.
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_HEADER_FIELD
*    EXPORTING
*      NAME  = '~request_uri'
*      VALUE = '/web-services'.
*
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_HEADER_FIELD
*    EXPORTING
*      NAME  = 'Content-Type'
*      VALUE = 'application/x-www-form-urlencoded; charset=utf-8'.
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_HEADER_FIELD
*    EXPORTING
*      NAME  = 'Content-Length'
*      VALUE = TXLEN.
*
*  CALL METHOD HTTP_CLIENT->REQUEST->SET_CDATA
*    EXPORTING
*      DATA   = WS_REQ
*      OFFSET = 0
*      LENGTH = REQ_LEN.
*
*  CALL METHOD HTTP_CLIENT->SEND
*    EXCEPTIONS
*      HTTP_COMMUNICATION_FAILURE = 1
*      HTTP_INVALID_STATE         = 2.
*
*  CALL METHOD HTTP_CLIENT->RECEIVE
*    EXCEPTIONS
*      HTTP_COMMUNICATION_FAILURE = 1
*      HTTP_INVALID_STATE         = 2
*      HTTP_PROCESSING_FAILED     = 3.
*
*  CLEAR WS_RESP.
*
*  WS_RESP = HTTP_CLIENT->RESPONSE->GET_CDATA( ).
*
*  REFRESH LT_XML.
*
*  APPEND WS_RESP TO LT_XML.
*
*  CALL FUNCTION 'GUI_DOWNLOAD'
*   EXPORTING
**       BIN_FILESIZE                    =
*     FILENAME                        = 'C:\Clients\FedEx_Rate_Response.xml'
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
*
*  RESP_LEN = STRLEN( WS_RESP ).
*
*  CL_TREX_CHAR_UTILITY=>CONVERT_TO_UTF8( EXPORTING IM_CHAR_STRING = WS_RESP
*                                         IMPORTING EX_UTF8_STRING = RESP_XSTRING ).
*
*
** Creating the main iXML factory
*
*  CALL METHOD CL_IXML=>CREATE
**  EXPORTING
**    TYPE   = 0
*    RECEIVING
*      RVAL   = L_IXML.
*
** Creating a stream factory
*
*  CALL METHOD L_IXML->CREATE_STREAM_FACTORY
*    RECEIVING
*      RVAL = L_STREAMFACTORY.
*
** Create a stream
*
*  CALL METHOD L_STREAMFACTORY->CREATE_ISTREAM_XSTRING
*    EXPORTING
*      STRING = RESP_XSTRING
*    RECEIVING
*      RVAL   = L_ISTREAM.
*
** Creating a document
*
*  CALL METHOD L_IXML->CREATE_DOCUMENT
*    RECEIVING
*      RVAL = L_DOCUMENT.
*
** Create a Parser
*
*  CALL METHOD L_IXML->CREATE_PARSER
*    EXPORTING
*      DOCUMENT       = L_DOCUMENT
*      ISTREAM        = L_ISTREAM
*      STREAM_FACTORY = L_STREAMFACTORY
*    RECEIVING
*      RVAL           = L_PARSER.
*
** If Parsing Failes
*  IF L_PARSER->PARSE( ) NE 0.
*    IF L_PARSER->NUM_ERRORS( ) NE 0.
*      DATA: PARSEERROR TYPE REF TO IF_IXML_PARSE_ERROR,
*      STR TYPE STRING,
*      I TYPE I,
*      COUNT TYPE I,
*      INDEX TYPE I.
*
*      COUNT = L_PARSER->NUM_ERRORS( ).
**      WRITE: count, ' parse errors have occured:'.
*      INDEX = 0.
*      WHILE INDEX < COUNT.
*        PARSEERROR = L_PARSER->GET_ERROR( INDEX = INDEX ).
*        I = PARSEERROR->GET_LINE( ).
**        WRITE: 'line: ', i.
*        I = PARSEERROR->GET_COLUMN( ).
**        WRITE: 'column: ', i.
*        STR = PARSEERROR->GET_REASON( ).
**        WRITE: str.
*        INDEX = INDEX + 1.
*      ENDWHILE.
*    ENDIF.
*  ENDIF.
*
** Process the document
*  IF L_PARSER->IS_DOM_GENERATING( ) EQ 'X'.
*    REFRESH RATES_UPS.
**    PERFORM PROCESS_FEDEX_DOM  TABLES RATES_UPS USING L_DOCUMENT WEIGHT SHIPTO_COUNTRY.
*  ENDIF."
*
*  CLEAR TOTAL_WEIGHT.
*  TOTAL_WEIGHT = PACKAGES-QTY * WEIGHT.
*data lv_lifnr type lfa1-lifnr.
*
*  LOOP AT RATES_UPS INTO LS_RATES_UPS.
*    select single lifnr from /PWEAVER/CCONFIG into lv_lifnr where servicetype = LS_RATES_UPS-SERVICE.
*    READ TABLE ALL_RATES WITH KEY lifnr = Lv_lifnr.
*    IF SY-SUBRC <> 0.
*      ALL_RATES-plant = PACKAGES-plant.
*      ALL_RATES-CARRIERTYPE = 'FEDEX'.
*      ALL_RATES-BRGEW = TOTAL_WEIGHT.
*      ALL_RATES-FREIGHT = LS_RATES_UPS-FREIGHT.
*      ALL_RATES-DISCOUNT = LS_RATES_UPS-DISCOUNT_FREIGHT.
*      ALL_RATES-LIFNR = lv_lifnr.
*      select single description from /PWEAVER/CCONFIG into  ALL_RATES-DESCRIPTION where servicetype = LS_RATES_UPS-SERVICE.
*      APPEND ALL_RATES.
*    ELSE.
*      ALL_RATES-PLANT = PLANT.
*      ALL_RATES-CARRIERTYPE = 'FEDEX'.
*      ALL_RATES-BRGEW = TOTAL_WEIGHT + ALL_RATES-BRGEW.
*      ALL_RATES-FREIGHT = LS_RATES_UPS-FREIGHT + ALL_RATES-FREIGHT.
*       ALL_RATES-DISCOUNT = LS_RATES_UPS-DISCOUNT_FREIGHT + ALL_RATES-DISCOUNT.
*      ALL_RATES-LIFNR = lv_lifnr.
*      select single description from /PWEAVER/CCONFIG into  ALL_RATES-DESCRIPTION where servicetype = LS_RATES_UPS-SERVICE.
*      MODIFY ALL_RATES INDEX SY-TABIX.
*    ENDIF.
*
*  ENDLOOP.
*
*  DATA: MARKUP(10) TYPE C,
*         LV_FREIGHT(10) TYPE P DECIMALS 2,
*         LV_CFREIGHT(10) TYPE C.
*
*  SELECT SINGLE CUSTOMER_FREIGHT FROM /PWEAVER/FUEL INTO MARKUP
*                WHERE CARRIERTYPE = 'FEDEX'.
*
*  LOOP AT ALL_RATES WHERE CARRIERTYPE = 'FEDEX'.
*    LV_CFREIGHT = ALL_RATES-FREIGHT * MARKUP.
*    CONDENSE LV_CFREIGHT.
*    LV_FREIGHT = LV_CFREIGHT.
*    LV_CFREIGHT = LV_FREIGHT.
*    CONDENSE LV_CFREIGHT.
*    ALL_RATES-FREIGHT = ALL_RATES-FREIGHT + LV_CFREIGHT.
*    MODIFY ALL_RATES INDEX SY-TABIX.
*    CLEAR MARKUP.
*
*  ENDLOOP.
DATA : "LS_NMFC TYPE /PWEAVER/NMFC,
         NMFC TYPE STRING,
         LTLDESCRIPTION TYPE STRING,
         ltlclass TYPE STRING,
         PRICE TYPE STRING,
         discount_price TYPE STRING.

*LOOP at PACKAGES .
*  clear LTLDESCRIPTION.
*  SELECT SINGLE MFRGR FROM MARC  INTO LTLDESCRIPTION WHERE MATNR = PACKAGES-DESCRIPTION AND WERKS = PLANT.
*  IF SY-SUBRC = 0.
*    CLEAR LS_NMFC.
*    SELECT SINGLE *  FROM /PWEAVER/NMFC INTO LS_NMFC WHERE DESCRIPTION = LTLDESCRIPTION.
*     PACKAGES-PARTNER = LS_NMFC-CLASS.
*     MODIFY PACKAGES INDEX sy-tabix TRANSPORTING PARTNER .
*   ENDIF.
*ENDLOOP.
*READ TABLE PACKAGES WITH KEY PARTNER = ''.
*IF SY-SUBRC NE 0.
select SINGLE * from /pweaver/cconfig into CARRIERCONFIG where carriertyPE = 'LTL' AND PLANT EQ PLANT.
IF CARRIERCONFIG IS NOT INITIAL.

 CALL FUNCTION '/PWEAVER/BAPI_WS_RATE_SHOP_LTL'
     EXPORTING
       shipfrom_pcode        = from_postalcode
       state                 = SHIPTO_STATE
       shipto_pcode          = SHIPTO_POSTALCODE
       ltl_weight            = ltl_weight
       plant                 = plant
*        TOT_VOLUM             =
*       ltl_carriercode       = CARRIERCONFIG-lifnr
       shipto_country        = SHIPTO_COUNTRY
       ltlclass              = ltl_class
*        LTL_PACKAGES          =
*         CLASS                 =
*     IMPORTING
*       price                 = price
*       discount_price        = discount_price
      TABLES
        ALL_RATES             = ALL_RATES
*        LT_ITEMS              =
*        LT_RATE               =
        PACKAGES              = PACKAGES
              .
 ENDIF.
* ENDIF.




ENDFUNCTION.
