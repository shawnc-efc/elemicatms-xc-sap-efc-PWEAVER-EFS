FUNCTION /pweaver/efs_rateshop_carriers.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(SHIPTO_PCODE) LIKE  T001W-PSTLZ OPTIONAL
*"     VALUE(SHIPFROM_PCODE) LIKE  T001W-PSTLZ OPTIONAL
*"     VALUE(SHIPTO_COUNTRY) LIKE  KNA1-LAND1 OPTIONAL
*"     VALUE(SHIPFROM_COUNTRY) LIKE  KNA1-LAND1 OPTIONAL
*"     VALUE(SHIPTO_STATE) LIKE  KNA1-REGIO OPTIONAL
*"     VALUE(SHIPFROM_STATE) TYPE  KNA1-REGIO OPTIONAL
*"     VALUE(REFERENCE) TYPE  LIKP-VBELN OPTIONAL
*"     VALUE(PLANT) TYPE  WERKS_D OPTIONAL
*"     VALUE(SHIPTO_CITY) OPTIONAL
*"     VALUE(SHIPFROM_CITY) OPTIONAL
*"     VALUE(VSBED) TYPE  VSBED OPTIONAL
*"     VALUE(CARRIERCODE) TYPE  LFA1-LIFNR OPTIONAL
*"     VALUE(VENDOR) TYPE  LFA1-LIFNR OPTIONAL
*"     VALUE(KDKG1) TYPE  VBKD-KDKG1 OPTIONAL
*"     VALUE(WAERK) TYPE  VBAK-WAERK OPTIONAL
*"     VALUE(LTLCLASS) OPTIONAL
*"     VALUE(SIGNATURE_TYPE) OPTIONAL
*"     VALUE(SATURDAY_FLAG) OPTIONAL
*"     VALUE(COD_AMOUNT) OPTIONAL
*"     VALUE(RESIDENTIAL_FLAG) OPTIONAL
*"     VALUE(INSURANCE_AMOUNT) OPTIONAL
*"  EXPORTING
*"     VALUE(UPS_ERROR) TYPE  CHAR75
*"     VALUE(FEDEX_ERROR) TYPE  CHAR75
*"     VALUE(LTL_ERROR) TYPE  CHAR75
*"     VALUE(DHL_ERROR) TYPE  CHAR75
*"  TABLES
*"      ALL_RATES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      PACKAGES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      LT_RATE STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"----------------------------------------------------------------------

  DATA: plant_rates TYPE STANDARD TABLE OF /pweaver/rateitems
         WITH HEADER LINE.

  DATA: ltl_weight(30) TYPE c.
  DATA total_weight TYPE mara-brgew.
  DATA: package_index TYPE sy-tabix.
  DATA: min_weight TYPE /pweaver/rateitems-brgew VALUE '1'.
  DATA: lv_pw_carriertype TYPE /pweaver/cconfig-carriertype.
  IF NOT packages[] IS INITIAL.

    LOOP AT packages.
      package_index = sy-tabix.
      IF packages-brgew IS INITIAL OR packages-brgew < 1.
        packages-brgew = 1.
        MODIFY packages INDEX package_index TRANSPORTING brgew.
      ENDIF.
      ltl_weight = ltl_weight + ( packages-qty * packages-brgew ).
      total_weight = total_weight + ( packages-qty * packages-brgew ).
      CONDENSE ltl_weight.
    ENDLOOP.


* lv_pw_carriertype = ls_pw_carrierconfig-carriertype.

    DATA: lv_pw_lifnr TYPE /pweaver/cconfig-lifnr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = carriercode
      IMPORTING
        output = lv_pw_lifnr.

    SELECT SINGLE carriertype FROM /pweaver/cconfig INTO lv_pw_carriertype
                                                     WHERE lifnr = lv_pw_lifnr
                                                      AND plant = plant.

    IF NOT carriercode IS INITIAL AND  lv_pw_carriertype = 'UPS'.

      DATA: gs_shipto  TYPE /pweaver/ecsaddress,
            gs_shipper TYPE /pweaver/ecsaddress.

      gs_shipto-postalcode   = shipto_pcode.
      gs_shipper-postalcode   = shipfrom_pcode.
      gs_shipto-country  = shipto_country.
      gs_shipper-country = shipfrom_country.
      gs_shipto-state  = shipto_state.
      gs_shipper-state   = shipfrom_state.
      gs_shipto-city   = shipto_city.
      gs_shipper-city    = shipfrom_city.


      CALL FUNCTION '/PWEAVER/EFS_GLOBAL'
        EXPORTING
          shipper                 = gs_shipper
          shipto                  = gs_shipto
          carrierconfig           = lv_pw_carriertype
        TABLES
          packages                = packages
          all_rates               = all_rates
        EXCEPTIONS
          shipurl_not_found       = 1
          carrierconfig_not_found = 2
          product_not_found       = 3
          invalid_communication   = 4
          invalid_xserver         = 5
          invalid_filename        = 6
          OTHERS                  = 7.
      IF sy-subrc <> 0.
* Implement suitable error handling here
      ENDIF.

*      CALL FUNCTION '/PWEAVER/UPS_RATESHOP'
*        EXPORTING
*          shipto_postalcode     = shipto_pcode
*          from_postalcode   = shipfrom_pcode
*          shipto_country   = shipto_country
*          from_country = shipfrom_country
*          shipto_state     = shipto_state
*          from_state   = shipfrom_state
*          plant            = plant
**          kdkg1            = kdkg1
*          shipto_city      = shipto_city
*          from_city    = shipfrom_city
*          saturday_flag = saturday_flag
*          signature_type = signature_type
*          cod_amount   = cod_amount
*          residential_flag = residential_flag
*          insurance_amount  = insurance_amount
**        IMPORTING
**          ups_error        = ups_error
*        TABLES
*          all_rates        = all_rates
*          packages         = packages.

    ELSEIF NOT carriercode IS INITIAL AND lv_pw_carriertype = 'FEDEX'.
      CALL FUNCTION '/PWEAVER/FEDEX_RATESHOP'
        EXPORTING
          shipto_postalcode = shipto_pcode
          from_postalcode   = shipfrom_pcode
          shipto_country    = shipto_country
          from_country      = shipfrom_country
          shipto_state      = shipto_state
          from_state        = shipfrom_state
          plant             = plant
*         kdkg1             = kdkg1
          shipto_city       = shipto_city
          from_city         = shipfrom_city
          saturday_flag     = saturday_flag
          signature_type    = signature_type
          cod_amount        = cod_amount
          residential_flag  = residential_flag
          insurance_amount  = insurance_amount
*        IMPORTING
*         ups_error         = ups_error
        TABLES
          all_rates         = all_rates
          packages          = packages.
    ELSEIF NOT carriercode IS INITIAL AND lv_pw_carriertype = 'TNT'.
      CALL FUNCTION '/PWEAVER/TNT_RATESHOP'
        EXPORTING
          shipto_postalcode = shipto_pcode
          from_postalcode   = shipfrom_pcode
          shipto_country    = shipto_country
          from_country      = shipfrom_country
          shipto_state      = shipto_state
          from_state        = shipfrom_state
          plant             = plant
*         kdkg1             = kdkg1
          shipto_city       = shipto_city
          from_city         = shipfrom_city
*        IMPORTING
*         ups_error         = ups_error
        TABLES
          all_rates         = all_rates
          packages          = packages.
    ELSEIF NOT carriercode IS INITIAL AND lv_pw_carriertype = 'LTL' AND shipfrom_country = 'US'.
      CALL FUNCTION '/PWEAVER/LTL_RATESHOP'
        EXPORTING
          ltl_weight        = ltl_weight
          shipto_postalcode = shipto_pcode
          from_postalcode   = shipfrom_pcode
          shipto_state      = shipto_state
          shipto_country    = shipto_country
          from_country      = shipfrom_country
*         ship_date         = sy-datum
          plant             = plant
          ltl_class         = ltlclass
          from_city         = shipfrom_city
          shipto_city       = shipto_city
          from_state        = shipfrom_state
*         kdkg1             = kdkg1
        TABLES
          all_rates         = all_rates
          packages          = packages.
**      ******************start******************
*        CALL FUNCTION '/PWEAVER/BAPI_WS_RATE_SHOP_LTL'
*     EXPORTING
*       shipfrom_pcode        = shipfrom_pcode
*       state                 = shipto_state
*       shipto_pcode          = shipto_pcode
*       ltl_weight            = ltl_weight
*       plant                 = plant
**        TOT_VOLUM             =
*       ltl_carriercode       = /pweaver/cconfig-lifnr
*       shipto_country        = shipto_country
*       ltlclass              = ltlclass
**        LTL_PACKAGES          =
**         CLASS                 =
**     IMPORTING
**       price                 = price
**       discount_price        = discount_price
**      TABLES
*    TABLES
*          all_rates        = all_rates
*          packages         = packages.

*        LT_RATE               =
*      *********************end*********************
*      CALL FUNCTION '/PWEAVER/LTL_RATESHOP'
*        EXPORTING
*          ltl_weight       = ltl_weight
*          shipto_pcode     = shipto_pcode
*          shipfrom_pcode   = shipfrom_pcode
*          shipto_state     = shipto_state
*          shipto_country   = shipto_country
*          shipfrom_country = shipfrom_country
**          ship_date        = sy-datum
*          plant            = plant
**          ltl_class        = '85'
*          shipfrom_city    = shipfrom_city
*          shipto_city      = shipto_city
*          shipfrom_state   = shipfrom_state
**          kdkg1            = kdkg1
*        TABLES
*          all_rates        = all_rates.


    ELSEIF NOT carriercode IS INITIAL AND lv_pw_carriertype = 'DHL'.
      CALL FUNCTION '/PWEAVER/DHL_RATESHOP'
        EXPORTING
          shipto_postalcode = shipto_pcode
          from_postalcode   = shipfrom_pcode
          shipto_country    = shipto_country
          from_country      = shipfrom_country
          shipto_state      = shipto_state
          from_state        = shipfrom_state
          plant             = plant
*         kdkg1             = kdkg1
          shipto_city       = shipto_city
          from_city         = shipfrom_city
        IMPORTING
          dhl_error         = dhl_error
        TABLES
          all_rates         = all_rates
          packages          = packages.

    ELSEIF carriercode IS INITIAL.
      SELECT SINGLE * FROM /pweaver/cconfig INTO @DATA(carrierconfig)
                                        WHERE carriertype = 'UPS'
*                                             AND lifnr = lv_pw_lifnr
                                          AND plant = @plant.
      gs_shipto-postalcode   = shipto_pcode.
      gs_shipper-postalcode   = shipfrom_pcode.
      gs_shipto-country  = shipto_country.
      gs_shipper-country = shipfrom_country.
      gs_shipto-state  = shipto_state.
      gs_shipper-state   = shipfrom_state.
      gs_shipto-city   = shipto_city.
      gs_shipper-city    = shipfrom_city.

      CALL FUNCTION '/PWEAVER/EFS_GLOBAL'
        EXPORTING
          shipper                 = gs_shipper
          shipto                  = gs_shipto
          carrierconfig           = carrierconfig
        TABLES
          packages                = packages
          all_rates               = all_rates
        EXCEPTIONS
          shipurl_not_found       = 1
          carrierconfig_not_found = 2
          product_not_found       = 3
          invalid_communication   = 4
          invalid_xserver         = 5
          invalid_filename        = 6
          OTHERS                  = 7.
      IF sy-subrc <> 0.
* Implement suitable error handling here
      ENDIF.

*      CALL FUNCTION '/PWEAVER/UPS_RATESHOP'
*        EXPORTING
*          shipto_postalcode = shipto_pcode
*          from_postalcode   = shipfrom_pcode
*          shipto_country    = shipto_country
*          from_country      = shipfrom_country
*          shipto_state      = shipto_state
*          from_state        = shipfrom_state
*          plant             = plant
**         kdkg1             = kdkg1
*          shipto_city       = shipto_city
*          from_city         = shipfrom_city
*          total_weight      = total_weight
*          saturday_flag     = saturday_flag
*          signature_type    = signature_type
*          cod_amount        = cod_amount
*          residential_flag  = residential_flag
*          insurance_amount  = insurance_amount
**        IMPORTING
**         ups_error         = ups_error
*        TABLES
*          all_rates         = all_rates
*          packages          = packages.

      CALL FUNCTION '/PWEAVER/FEDEX_RATESHOP'
        EXPORTING
          shipto_postalcode = shipto_pcode
          from_postalcode   = shipfrom_pcode
          shipto_country    = shipto_country
          from_country      = shipfrom_country
          shipto_state      = shipto_state
          from_state        = shipfrom_state
          plant             = plant
*         kdkg1             = kdkg1
          shipto_city       = shipto_city
          from_city         = shipfrom_city
          total_weight1     = total_weight
          saturday_flag     = saturday_flag
          signature_type    = signature_type
          cod_amount        = cod_amount
          residential_flag  = residential_flag
          insurance_amount  = insurance_amount
*        IMPORTING
*         ups_error         = ups_error
        TABLES
          all_rates         = all_rates
          packages          = packages.
      IF shipfrom_country = 'US'.
        CALL FUNCTION '/PWEAVER/LTL_RATESHOP'
          EXPORTING
            ltl_weight        = ltl_weight
            shipto_postalcode = shipto_pcode
            from_postalcode   = shipfrom_pcode
            shipto_state      = shipto_state
            shipto_country    = shipto_country
            from_country      = shipfrom_country
*           ship_date         = sy-datum
            plant             = plant
            ltl_class         = ltlclass
            from_city         = shipfrom_city
            shipto_city       = shipto_city
            from_state        = shipfrom_state
*           kdkg1             = kdkg1
          TABLES
            all_rates         = all_rates
            packages          = packages.

      ENDIF.

*    CALL FUNCTION '/PWEAVER/BAPI_WS_RATE_SHOP_LTL'
*     EXPORTING
*       shipfrom_pcode        = shipfrom_pcode
*       state                 = shipto_state
*       shipto_pcode          = shipto_pcode
*       ltl_weight            = ltl_weight
*       plant                 = plant
**        TOT_VOLUM             =
*       ltl_carriercode       = /pweaver/cconfig-lifnr
*       shipto_country        = shipto_country
*       ltlclass              = ltlclass
**        LTL_PACKAGES          =
**         CLASS                 =
**     IMPORTING
**       price                 = price
**       discount_price        = discount_price
**      TABLES
*    TABLES
*          all_rates        = all_rates
*          packages         = packages.

** CALL FUNCTION '/PWEAVER/DHL_RATESHOP'
**        EXPORTING
**          SHIPTO_POSTALCODE     = shipto_pcode
**          from_postalcode   = shipfrom_pcode
**          shipto_country   = shipto_country
**          from_country = shipfrom_country
**          shipto_state     = shipto_state
**          from_state   = shipfrom_state
**          plant            = plant
***          kdkg1            = kdkg1
**          shipto_city      = shipto_city
**          from_city    = shipfrom_city
**         IMPORTING
**          dhl_error = dhl_error
**        TABLES
**          all_rates        = all_rates
**          packages         = packages.

*
*         CALL FUNCTION '/PWEAVER/TNT_RATESHOP'
*        EXPORTING
*            shipto_postalcode     = shipto_pcode
*          from_postalcode   = shipfrom_pcode
*          shipto_country   = shipto_country
*          from_country = shipfrom_country
*          shipto_state     = shipto_state
*          from_state   = shipfrom_state
*          plant            = plant
**          kdkg1            = kdkg1
*          shipto_city      = shipto_city
*          from_city    = shipfrom_city
*        IMPORTING
*          ups_error        = ups_error
*        TABLES
*          all_rates        = all_rates
*          packages         = packages.

*      IF shipfrom_country = 'US'.
*        CALL FUNCTION '/PWEAVER/LTL_RATESHOP'
*          EXPORTING
*            ltl_weight       = ltl_weight
*            shipto_postalcode     = shipto_pcode
*            from_postalcode   = shipfrom_pcode
*            shipto_state     = shipto_state
*            shipto_country   = shipto_country
*            from_country = shipfrom_country
*            ship_date        = sy-datum
*            plant            = plant
*            ltl_class        = '85'
*            from_city    = shipfrom_city
*            shipto_city      = shipto_city
*            from_state   = shipfrom_state
**            kdkg1            = kdkg1
*          TABLES
*            all_rates        = all_rates.
*      ENDIF.
*
*

    ENDIF.

    DELETE all_rates WHERE brgew <> ltl_weight.

    DATA: ls_rate TYPE /pweaver/rateitems.

    DATA: t_er         TYPE tcurr-ukurs,
          t_ff         TYPE tcurr-ffact,
          t_lf         TYPE tcurr-tfact,
          t_vfd        TYPE datum,
          ld_erate(12) TYPE c.
    DATA: lv_pw_currencyunit TYPE tcurr-fcurr.


    SELECT SINGLE currencyunit INTO lv_pw_currencyunit FROM /pweaver/cconfig
                                                        WHERE plant = plant
                                                           AND lifnr = lv_pw_lifnr.
    IF lv_pw_currencyunit IS INITIAL.
      SELECT SINGLE currencyunit INTO lv_pw_currencyunit FROM /pweaver/cconfig
                                                         WHERE plant = plant.
    ENDIF.
    IF waerk <> lv_pw_currencyunit.
      CALL FUNCTION 'READ_EXCHANGE_RATE'
        EXPORTING
*         CLIENT           = SY-MANDT
          date             = sy-datum
          foreign_currency = lv_pw_currencyunit
          local_currency   = waerk
          type_of_rate     = 'M'
*         EXACT_DATE       = ' '
        IMPORTING
          exchange_rate    = t_er
          foreign_factor   = t_ff
          local_factor     = t_lf
          valid_from_date  = t_vfd
*         DERIVED_RATE_TYPE       =
*         FIXED_RATE       =
*         OLDEST_RATE_FROM =
        EXCEPTIONS
          no_rate_found    = 1
          no_factors_found = 2
          no_spread_found  = 3
          derived_2_times  = 4
          overflow         = 5
          zero_rate        = 6
          OTHERS           = 7.
      IF sy-subrc EQ 0.
        IF t_er < 0.
          t_er = t_er * -1.
          ld_erate = 1 / t_er.
        ELSE.
          ld_erate = t_er / ( t_ff / t_lf ).
        ENDIF.
      ENDIF.
      DATA: freight_index TYPE sy-tabix.
**Conver the currency of the freight to the document currency
      IF NOT ld_erate IS INITIAL.
        LOOP AT all_rates INTO ls_rate .
          freight_index = sy-tabix.
**  Currency unit for non-integarted carrier is read from the custom table.
          IF ls_rate-waerk IS INITIAL.
            ls_rate-freight = ls_rate-freight * ld_erate.
            ls_rate-discount = ls_rate-discount * ld_erate.
*            ls_rate-rate = ls_rate-freight.
*            CONDENSE ls_rate-rate.
**        COnvert the currency unit of non-integrated carrier to document currenct
          ELSEIF ls_rate-waerk <> waerk.
          ENDIF.
          MODIFY all_rates FROM ls_rate INDEX freight_index TRANSPORTING freight discount.
        ENDLOOP.
      ENDIF.
    ENDIF.
    SORT all_rates BY freight.
  ENDIF.





ENDFUNCTION.
