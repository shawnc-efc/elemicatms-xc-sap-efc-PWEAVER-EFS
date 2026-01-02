FUNCTION /PWEAVER/PUROLATOR_RATESHOP.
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
*"     VALUE(RESIDENTIAL) OPTIONAL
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
  DATA: weight(5) TYPE c,
        ups_total_weight(5) TYPE c.

  DATA:  lv_req_filename   TYPE string,
          lv_res_filename   TYPE string,
          lv_xml_str        TYPE string,
          lv_xml_xstr       TYPE xstring,
          lv_nodename       TYPE string.

  TYPES: BEGIN OF ty_xml_response,
             service      TYPE string,
             error        TYPE string,
             freight      TYPE string,
             discfreight  TYPE string,
             dateestimate TYPE string,
      END OF ty_xml_response.

  DATA: lt_xml_response   TYPE TABLE OF ty_xml_response,
          ls_xml_response   LIKE LINE OF lt_xml_response.

  DATA :

         lt_request        TYPE TABLE OF string,
         lt_response       TYPE TABLE OF string.

  DATA:
       lo_ixml          TYPE REF TO if_ixml,
       lo_streamfactory TYPE REF TO if_ixml_stream_factory,
       lo_parser        TYPE REF TO if_ixml_parser,
       lo_istream       TYPE REF TO if_ixml_istream,
       lo_document      TYPE REF TO if_ixml_document,
       lo_iterator      TYPE REF TO if_ixml_node_iterator,
       lo_node          TYPE REF TO if_ixml_node,
       lo_nodes         TYPE REF TO if_ixml_node_collection.


  SELECT SINGLE * FROM /pweaver/cconfig INTO ls_carrierconfig
    WHERE
      plant       = plant AND
      carriertype = 'PUROLATOR'.

  CHECK sy-subrc = 0.
*
*  SELECT servtype FROM zcscarrierconfig INTO TABLE lt_service
*    WHERE
*        plant       = plant AND
*        carriertype = 'PUROLATOR'.
  DATA: lv_adrnr TYPE adrc-addrnumber,
        ls_adrc TYPE adrc.
  SELECT SINGLE adrnr FROM tvst INTO lv_adrnr
    WHERE
      vstel =  ls_carrierconfig-plant.

  SELECT SINGLE * FROM adrc INTO ls_adrc
    WHERE
      addrnumber = lv_adrnr.

  APPEND '<PurolatorFreightRequest>' TO lt_request.
  CONCATENATE '<LicenceKey>' ls_carrierconfig-licenseno '</LicenceKey>' INTO ls_xml.
  APPEND ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<Password>' ls_carrierconfig-password '</Password>' INTO ls_xml.
  APPEND ls_xml TO lt_request. CLEAR ls_xml.

  APPEND '<Payer>SENDER</Payer>' TO lt_request. CLEAR ls_xml.

  CONCATENATE '<AccountNumber>' ls_carrierconfig-accountnumber '</AccountNumber>' INTO ls_xml.
  APPEND ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<BillingAccountNumber>' ls_carrierconfig-accountnumber '</BillingAccountNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
*Ship From Address
  CONCATENATE '<ShipFromCompany>' ls_adrc-name1 '</ShipFromCompany>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromContact>' ls_adrc-name2 '</ShipFromContact>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromStreetNumber>' '2785' '</ShipFromStreetNumber>' INTO ls_xml." '50'
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromStreetName>' 'Skymark Avenue' '</ShipFromStreetName>' INTO ls_xml. " 'Vogell Road'
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromAddress1>'  '</ShipFromAddress1>' INTO ls_xml. " ls_adrc-street
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromAddress2>'  '</ShipFromAddress2>' INTO ls_xml. " ls_adrc-street
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromCity>' 'MISSISSAUGA' '</ShipFromCity>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromState>' ls_adrc-region '</ShipFromState>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromCountry>' ls_adrc-country '</ShipFromCountry>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromZipcode>' ls_adrc-post_code1 '</ShipFromZipcode>' INTO ls_xml. " ls_adrc-post_code1
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromPhoneCountryCode>' '' '</ShipFromPhoneCountryCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromPhoneAreaCode>'  '' '</ShipFromPhoneAreaCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromPhoneNumber>'  '' '</ShipFromPhoneNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromPhoneExt>' '' '</ShipFromPhoneExt>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromFaxCountryCode>' '' '</ShipFromFaxCountryCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromFaxAreaCode>' '' '</ShipFromFaxAreaCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromFaxNumber>' '' '</ShipFromFaxNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromFaxExt>' '' '</ShipFromFaxExt>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipFromEmail>' '' '</ShipFromEmail>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<SenderTaxNumber>' '' '</SenderTaxNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

* Receiver

*  SELECT SINGLE * FROM adrc INTO ls_adrc
*    WHERE
*      addrnumber = shipto_party-adrnr.

  CONCATENATE '<ShipToCompany>' shipto_company  '</ShipToCompany>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToContact>' SHIPTO_contact '</ShipToContact>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToStreetNumber>'  '</ShipToStreetNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToStreetName>' SHIPTO_address1 '</ShipToStreetName>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToAddress1>' SHIPTO_address1 '</ShipToAddress1>' INTO ls_xml.  "ls_adrc-street
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToAddress2>'  '</ShipToAddress2>' INTO ls_xml.  " ls_adrc-street
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToCity>' SHIPTO_city '</ShipToCity>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToState>' SHIPTO_STATE '</ShipToState>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToCountry>' SHIPTO_COUNTRY '</ShipToCountry>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToZipcode>' SHIPTO_POSTALCODE '</ShipToZipcode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<ShipToPhoneCountryCode>' '' '</ShipToPhoneCountryCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToPhoneAreaCode>' '' '</ShipToPhoneAreaCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToPhoneNumber>' '' '</ShipToPhoneNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToPhoneExt>' '' '</ShipToPhoneExt>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToFaxCountryCode>' '' '</ShipToFaxCountryCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToFaxAreaCode>' '' '</ShipToFaxAreaCode>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToFaxNumber>' '' '</ShipToFaxNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToFaxExt>' '' '</ShipToFaxExt>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ShipToEmail>' '' '</ShipToEmail>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ReceiverTaxNumber>' '' '</ReceiverTaxNumber>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.


  CONCATENATE '<Service>' ls_carrierconfig-servicetype '</Service>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  CONCATENATE '<ServiceDescription>' ls_carrierconfig-servicetype '</ServiceDescription>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

  DATA: lv_packages       TYPE string,
        lv_total_weight_c TYPE string.
  DATA ls_packages TYPE /PWEAVER/rate.
  lv_packages = LINES( packages ).
  LOOP AT packages INTO ls_packages.
*    PERFORM move_num_to_char_weight USING packages-brgew CHANGING weight.
    lv_total_weight_c = lv_total_weight_c + weight.
  ENDLOOP.
  CONCATENATE '<NumberOfPackages>' lv_packages '</NumberOfPackages>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<TotalWeight>' lv_total_weight_c '</TotalWeight>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<TotalWeightUnits>' 'LB' '</TotalWeightUnits>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

if residential = 'X'.
  CONCATENATE '<ResidentialSignatureDomestic>' 'TRUE' '</ResidentialSignatureDomestic>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
  else.
  CONCATENATE '<ResidentialSignatureDomestic>' 'FALSE' '</ResidentialSignatureDomestic>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.
endif.
  CONCATENATE '<DangerousGoods>' 'false' '</DangerousGoods>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

  CONCATENATE '<Reference1>' '' '</Reference1>' INTO ls_xml.
  APPEND  ls_xml TO lt_request. CLEAR ls_xml.

*  CONCATENATE       '</Address>'
*       '</ShipTo>' into ls_xml.
*  append ls_xml to lt_xml.

*  LOOP AT packages.
*    PERFORM move_num_to_char_weight USING packages-brgew CHANGING weight.
*
*    IF packages-length  IS INITIAL.
*      packages-length  = '1'.
*      packages-width  = '1'.
*      packages-height  = '1'.
*    ENDIF.
*
*    DO packages-qty TIMES.
*      ups_total_weight = ups_total_weight + weight.
*      CONCATENATE
*       '<Package>'
*              '<Weight>' weight '</Weight>'
*              '<WeightUnits>' 'LB' '</WeightUnits>'
*             '<Length>' packages-length '</Length>'
*             '<Width>'  packages-width  '</Width>'
*             '<Height>'  packages-height  '</Height>'
*             '<UnitOfMeasurement><Code>IN</Code></UnitOfMeasurement>'
*             '</Package>' INTO ls_xml.
*      APPEND ls_xml TO lt_request.
*    ENDDO.
*  ENDLOOP.
*
*  APPEND '</PurolatorFreightRequest>' TO lt_request.
*  if sy-uname = 'LI2VAR'.
*
*      CONCATENATE '\\Client\C$\Shipping\ECS\Request\' 'PUROLATOR_FREIGHT_' sy-datum sy-uzeit '.xml' INTO lv_req_filename.
*
*    ELSE.
*  CONCATENATE 'C:\Shipping\ECS\Request\' 'PUROLATOR_FREIGHT_' sy-datum sy-uzeit '.xml' INTO lv_req_filename.
*ENDIF.
*  CALL METHOD cl_gui_frontend_services=>gui_download
*      EXPORTING
**    bin_filesize              =
*        filename                  = lv_req_filename
**    filetype                  = 'asc'
**    append                    = space
**    write_field_separator     = space
**    header                    = '00'
**    trunc_trailing_blanks     = space
**    write_lf                  = 'x'
**    col_select                = space
**    col_select_mask           = space
**    dat_mode                  = space
**    confirm_overwrite         = space
**    no_auth_check             = space
**    codepage                  = space
**    ignore_cerr               = abap_true
**    replacement               = '#'
**    write_bom                 = space
**    trunc_trailing_blanks_eol = 'x'
**    wk1_n_format              = space
**    wk1_n_size                = space
**    wk1_t_format              = space
**    wk1_t_size                = space
**  IMPORTING
**    filelength                =
*      CHANGING
*        data_tab                  = lt_request
*    EXCEPTIONS
*      file_write_error          = 1
*      no_batch                  = 2
*      gui_refuse_filetransfer   = 3
*      invalid_type              = 4
*      no_authority              = 5
*      unknown_error             = 6
*      header_not_allowed        = 7
*      separator_not_allowed     = 8
*      filesize_not_allowed      = 9
*      header_too_long           = 10
*      dp_error_create           = 11
*      dp_error_send             = 12
*      dp_error_write            = 13
*      unknown_dp_error          = 14
*      access_denied             = 15
*      dp_out_of_memory          = 16
*      disk_full                 = 17
*      dp_timeout                = 18
*      file_not_found            = 19
*      dataprovider_exception    = 20
*      control_flush_error       = 21
*      not_supported_by_gui      = 22
*      error_no_gui              = 23
*      OTHERS                    = 24
*            .
*  IF sy-subrc <> 0.
** MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
**            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
*  ENDIF.
*
*  lv_res_filename = lv_req_filename.
*  REPLACE 'Request' IN lv_res_filename WITH 'Response'.
*
*  DO 120 TIMES.
*
*    CALL METHOD cl_gui_frontend_services=>gui_upload
*      EXPORTING
*        filename                = lv_res_filename
**    filetype                = 'asc'
**    has_field_separator     = space
**    header_length           = 0
**    read_by_line            = 'x'
**    dat_mode                = space
**    codepage                = space
**    ignore_cerr             = abap_true
**    replacement             = '#'
**    virus_scan_profile      =
**  IMPORTING
**    filelength              =
**    header                  =
*      CHANGING
*        data_tab                = lt_response
*      EXCEPTIONS
*        file_open_error         = 1
*        file_read_error         = 2
*        no_batch                = 3
*        gui_refuse_filetransfer = 4
*        invalid_type            = 5
*        no_authority            = 6
*        unknown_error           = 7
*        bad_data_format         = 8
*        header_not_allowed      = 9
*        separator_not_allowed   = 10
*        header_too_long         = 11
*        unknown_dp_error        = 12
*        access_denied           = 13
*        dp_out_of_memory        = 14
*        disk_full               = 15
*        dp_timeout              = 16
*        not_supported_by_gui    = 17
*        error_no_gui            = 18
*        OTHERS                  = 19
*            .
*
*    IF sy-subrc = 0.
*      EXIT.
*      ELSE.
*        WAIT UP TO 3 SECONDS.
*    ENDIF.
*
*  ENDDO.
*
*  LOOP AT lt_response INTO ls_xml.
*    CONCATENATE lv_xml_str ls_xml INTO lv_xml_str.
*  ENDLOOP.
*
*  CHECK lt_response IS NOT INITIAL.
*
*  cl_trex_char_utility=>convert_to_utf8(
*     EXPORTING
*       im_char_string = lv_xml_str
*     IMPORTING
*       ex_utf8_string = lv_xml_xstr ).
*
*  lo_ixml          = cl_ixml=>create( ).
*  lo_streamfactory = lo_ixml->create_stream_factory( ).
*  lo_istream       = lo_streamfactory->create_istream_xstring( string = lv_xml_xstr ).
*  lo_document      = lo_ixml->create_document( ).
*  lo_parser        = lo_ixml->create_parser( document       = lo_document
*                                             istream        = lo_istream
*                                             stream_factory = lo_streamfactory ).
*  lo_parser->parse( ).
*  lo_node     ?= lo_document.
*  lo_iterator = lo_node->create_iterator( ).
*  lo_node     = lo_node->get_root( ).
*
*  WHILE lo_node IS NOT INITIAL.
*    lv_nodename = lo_node->get_name( ).
*    CASE lv_nodename.
*      WHEN 'Service'.
*        IF ls_xml_response IS NOT INITIAL.
*          APPEND ls_xml_response TO lt_xml_response. CLEAR ls_xml_response.
*        ENDIF.
*        ls_xml_response-service = lo_node->get_value( ).
*      WHEN 'Error'.
*        ls_xml_response-error = lo_node->get_value( ).
*        error = ls_xml_response-error.
*      WHEN 'Freight'.
*        ls_xml_response-freight = lo_node->get_value( ).
*      WHEN 'DiscountFreight'.
*        ls_xml_response-discfreight = lo_node->get_value( ).
*      WHEN 'ExpectedDeliveryDate'.
*        ls_xml_response-dateestimate = lo_node->get_value( ).
*    ENDCASE.
*    lo_node = lo_iterator->get_next( ).
*    IF lo_node IS INITIAL AND ls_xml_response IS NOT INITIAL.  " At Last
*      APPEND ls_xml_response TO lt_xml_response. CLEAR ls_xml_response.
*    ENDIF.
*  ENDWHILE.
*
*.
*  LOOP AT lt_xml_response INTO ls_xml_response.
*    all_rates-werks = packages-werks.
*    all_rates-brgew = ups_total_weight.
*    all_rates-rate = ls_xml_response-freight.
*    all_rates-carriertype = 'PUROLATOR'.
*    all_rates-freight = ls_xml_response-freight.
*    all_rates-ratetype = 'PUB'.
*    SELECT SINGLE lifnr INTO all_rates-partner FROM /pweaver/cconfig WHERE carriertype = 'PUROLATOR'
*       AND servicetype = ls_xml_response-service.
*    IF sy-subrc = 0.
*      APPEND all_rates.
*
**      IF NOT ls_xml_response-discfreight IS INITIAL.
**        all_rates-rate = ls_xml_response-discfreight .
**        all_rates-freight = ls_xml_response-discfreight .
**        all_rates-ratetype = 'DIS'.
**        APPEND all_rates.
**      ENDIF.
*    ENDIF.
*    CLEAR ls_xml_response.
*  ENDLOOP.
*
*
*




ENDFUNCTION.
