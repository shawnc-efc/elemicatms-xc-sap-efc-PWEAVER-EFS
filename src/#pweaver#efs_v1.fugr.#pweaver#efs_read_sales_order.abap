FUNCTION /pweaver/efs_read_sales_order.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(SHIPTO_PARTY) TYPE  KUWEV OPTIONAL
*"     VALUE(TCODE) TYPE  SY-TCODE OPTIONAL
*"     VALUE(VBKD) TYPE  VBKD OPTIONAL
*"     VALUE(CARRIERCODE) TYPE  LFA1-LIFNR OPTIONAL
*"     VALUE(WAERK) TYPE  VBAK-WAERK OPTIONAL
*"     VALUE(PW_VBAK) TYPE  VBAK OPTIONAL
*"     VALUE(ORDER_WEIGHT) TYPE  RV45A-BTGEW OPTIONAL
*"     VALUE(ORDER_UNIT) TYPE  RV45A-GEWEI OPTIONAL
*"  EXPORTING
*"     VALUE(WEIGHTUNIT)
*"  TABLES
*"      LT_ITEMS STRUCTURE  VBAP OPTIONAL
*"      LT_RATE STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      ALL_RATES STRUCTURE  /PWEAVER/RATEITEMS OPTIONAL
*"      LT_VBPA STRUCTURE  VBPAVB OPTIONAL
*"----------------------------------------------------------------------


  DATA :
          kbetr LIKE komv-kbetr,
          err_message(20) TYPE c,
          err_status(10) TYPE c.
  DATA:  t_temp TYPE p DECIMALS 2,
        t_temp1 TYPE  p DECIMALS 2.

  DATA: pub_rate TYPE char10,
        dis_rate TYPE char10,
        pub_service TYPE char10.

  DATA: plant_rates TYPE STANDARD TABLE OF /pweaver/rateitems WITH HEADER LINE.
  DATA :shipfrom_pcode TYPE t001w-pstlz,
        shipfrom_country TYPE t001w-land1,
        shipfrom_city TYPE t001w-ort01,
        shipfrom_state TYPE t001w-regio,
        shipto_pcode   TYPE kna1-pstlz,
        shipto_zipcode TYPE kna1-pstlz,
        shipto_country TYPE kna1-land1,
        shipto_state TYPE kna1-regio,
        kunwe TYPE komk-kunwe,
        lv_zone TYPE char10,
        weight(10) TYPE c,
        hundredweight(10) TYPE c,
        decimal(5) TYPE c,
        brgew(10) TYPE c,
        lv_brgew(10) TYPE c,
        ltl_weight(10) TYPE c,
        lv_ltl_weight(10) TYPE c,
        lv_qty TYPE vbap-kwmeng,
        value TYPE komv-kwert,
        pub_value TYPE komv-kwert,
        temp_value TYPE komv-kwert,
        ratef TYPE f,
*      RATE TYPE KOMV-KWERT,
        postalcode(3) TYPE c..
  DATA: lskomv TYPE komv_index.

  DATA: rweight TYPE komp-brgew .

  DATA: posnr(6) TYPE n,
       lv_posnr TYPE vbap-posnr.

  DATA: ls_items TYPE vbap,
        lt_temp_items TYPE TABLE OF vbap.

  DATA: packages TYPE STANDARD TABLE OF /pweaver/rateitems WITH HEADER LINE.
  TYPES: BEGIN OF items_type,
          matnr TYPE vbap-matnr,
          werks TYPE vbap-werks,
          kwmeng TYPE vbap-kwmeng,
          brgew TYPE vbap-brgew,
          volum TYPE vbap-volum,
          voleh TYPE vbap-voleh,
          posnr TYPE vbap-posnr,
          mfrgr TYPE vbap-mfrgr,
          laeng TYPE marm-laeng,
          breit TYPE marm-breit,
          hoehe TYPE marm-hoehe,
          remain_qty TYPE vbap-kwmeng,
          remain_weight TYPE vbap-brgew,
        END OF items_type.

  DATA: items_tab TYPE STANDARD TABLE OF items_type,
        items_line TYPE items_type,
        item_line TYPE items_type,
        ls_rate TYPE /pweaver/rateitems,
        ls_all_rates TYPE /pweaver/rateitems.

  DATA: ls_partner  LIKE vbpa,
        ls_xvbpa LIKE vbpavb,
        ls_yvbpa LIKE vbpavb,
        ls_xvbkd LIKE vbkdvb,
        ls_yvbkd LIKE vbkdvb,
         ls_vbak  LIKE vbak,
         ls_vbap  LIKE vbap,
        lf_tabix LIKE sy-tabix,
        lv_kunwe TYPE vbpa-kunnr.

  DATA: lv_service TYPE /pweaver/rateitems-vsbed,
        lv_partner TYPE /pweaver/rateitems-lifnr,
        header_service TYPE /pweaver/rateitems-vsart.
  DATA: ls_komv TYPE komv.



  DATA: BEGIN OF ls_plant,
        werks TYPE /pweaver/rateitems-plant,
        END OF ls_plant.

  DATA: lt_plant LIKE STANDARD TABLE OF ls_plant.

  DATA: lv_fuel_surcharge TYPE /pweaver/fuel-fuel_surcharge.

  DATA: lv_freight TYPE p DECIMALS 2.

  DATA:   tot_volum TYPE vbap-volum.
  DATA: lv_additional_weight TYPE i.

  REFRESH : lt_rate,all_rates.
  CLEAR: ls_rate,lv_service.
  DATA xkwert LIKE komv-kwert.
  DATA: lt_marm TYPE STANDARD TABLE OF marm,
        ls_marm TYPE marm.

  DATA: ls_vbpa TYPE   vbpavb.
  DATA: lv_carton_calc TYPE c.
  DATA: lv_pw_weightunit TYPE t006-msehi,
        lv_pw_currencyunit TYPE tcurr-tcurr.
  READ TABLE lt_vbpa INTO ls_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.
  IF sy-subrc = 0.
    carriercode = ls_xvbpa-lifnr.
  ENDIF.


  DATA ls_carrierconfig TYPE /pweaver/cconfig.

**Get the items into temporary work area.
  lt_temp_items[] = lt_items[].

  SORT lt_temp_items BY matnr.
  READ TABLE lt_temp_items INTO ls_items INDEX 1.

** Check whether freight shopping is active for thep  printship id or the plant

  SELECT SINGLE *  INTO ls_carrierconfig
                     FROM /pweaver/cconfig WHERE plant = ls_items-werks
                                           AND rate_shop = 'X'.

  CHECK NOT ls_carrierconfig IS INITIAL.

** Get the default weight unit and currency unit used in the printshop id/plant country
  lv_pw_weightunit = ls_carrierconfig-weightunit.
  lv_pw_currencyunit = ls_carrierconfig-currencyunit.
  DATA: pw_sap_weightunit TYPE t006-msehi.

** Cariers use a different unit carrier - KGS SAP - KG  & Carrer - LBS  SAP - LB
  IF lv_pw_weightunit = 'KGS'.
    pw_sap_weightunit = 'KG'.
  ELSEIF lv_pw_weightunit = 'LBS'.
    pw_sap_weightunit = 'LB'.
  ELSE.
    pw_sap_weightunit = lv_pw_weightunit.
  ENDIF.

**  This value is used to detemine how to caluculate the no.of cartons
**  Either based on the total weight divided/ 25 KG or by using alternate unit of measure

*  lv_carton_calc = ls_carrierconfig-cartoncalc.

**Get posnr, gross weight , plant for each line item of the sales order into items_tab.

**    Convert the line items into cartons for plants where carton is the factor
  LOOP AT lt_temp_items INTO ls_items WHERE NOT kwmeng IS INITIAL.
    items_line-posnr = ls_items-posnr.
    items_line-matnr = ls_items-matnr.
    CLEAR ls_marm.
*      Get the UOMs,weight,length,width,height from the material master
    SELECT SINGLE * INTO ls_marm FROM marm WHERE matnr = ls_items-matnr
                                           AND meinh = ls_items-vrkme.
    IF sy-subrc = 0.
*  Divide the total weight of each line by the qty of the line item to get the weight of 1 package
      ls_marm-brgew = ls_items-brgew / ls_items-kwmeng.
      DATA: pw_temp_qty(10) TYPE c.
      IF sy-subrc = 0 AND NOT ls_marm-brgew IS INITIAL.
        items_line-laeng = ls_marm-laeng.
        items_line-breit = ls_marm-breit.
        items_line-hoehe = ls_marm-hoehe.

** If the material weight unit is same as the plant unit
        IF ls_marm-gewei = pw_sap_weightunit.
          ls_items-brgew = ls_marm-brgew.
        ELSE.
**    Convert the weight to plant unit from other units  of measure
          xkwert = ls_marm-brgew.
          CALL FUNCTION 'UNIT_CONVERSION_SIMPLE'
            EXPORTING
              input    = xkwert
              unit_in  = ls_items-gewei
              unit_out = pw_sap_weightunit
            IMPORTING
              output   = xkwert
            EXCEPTIONS
              OTHERS   = 1.
          IF NOT xkwert IS INITIAL.
*            xkwert = ls_marm-brgew * xkwert .
            ls_items-brgew =  xkwert.
          ELSE.
            ls_items-brgew = 1 / 100.
          ENDIF.
        ENDIF.
        IF ls_marm-brgew  IS INITIAL.
          items_line-laeng = 1.
          items_line-breit = 1.
          items_line-hoehe = 1.
          ls_items-brgew  = 1.
        ENDIF.
*        ls_items-brgew = ls_marm-brgew.
      ELSEIF ls_marm-brgew  IS INITIAL.
        items_line-laeng = 1.
        items_line-breit = 1.
        items_line-hoehe = 1.
        ls_items-brgew  = 1.
      ENDIF.
    ELSE.
      items_line-laeng = 1.
      items_line-breit = 1.
      items_line-hoehe = 1.
      ls_items-brgew  = 1.
    ENDIF.
    items_line-werks = ls_items-werks.
    items_line-brgew = ls_items-brgew.
    items_line-kwmeng = ls_items-kwmeng.
    items_line-mfrgr   = ls_items-mfrgr.
    pw_temp_qty = CEIL( ls_items-kwmeng ).

** If the carton calcualtion for plant is based on unit of measure
    IF ls_items-vrkme = 'KAR' OR ls_items-vrkme = 'CV' OR ls_items-vrkme = 'KI'.
      pw_temp_qty = CEIL( ls_items-kwmeng ).
    ELSE.
      SELECT * FROM marm INTO TABLE lt_marm WHERE matnr = ls_items-matnr.
      LOOP AT  lt_marm INTO ls_marm WHERE matnr = ls_items-matnr
                                     AND ( meinh = 'CS' OR meinh = 'KAR' OR meinh = 'KI' ).
        pw_temp_qty = ls_items-kwmeng DIV ls_marm-umrez.
        IF pw_temp_qty > 0.
          items_line-brgew = ls_marm-umrez * ls_items-brgew.
        ENDIF.
        items_line-remain_qty = ls_items-kwmeng MOD ls_marm-umrez.
        items_line-remain_qty = CEIL( items_line-remain_qty ).
        items_line-remain_weight = ls_items-brgew.
      ENDLOOP.
    ENDIF.
    items_line-kwmeng = pw_temp_qty.
    items_line-werks = ls_items-werks.
    APPEND items_line TO items_tab.
    CLEAR items_line.
  ENDLOOP.

  CLEAR  lv_additional_weight .
*sort lt_plant by werks.
*delete adjacent duplicates from lt_plant.
**Loop through the itmes_tab and get the posnr for the first occurance of the each plant from the line items
**Sum up the gross weights of  the line tiems per plant to find the best rate and service for the corresponding plant.

  DATA: lv_rateshop_flag TYPE /pweaver/cconfig-rate_shop.
  CLEAR lv_rateshop_flag.

  SORT items_tab BY werks matnr.

  DATA: pack_qty TYPE vbap-klmeng,
        pack_weight TYPE mara-brgew.


  LOOP AT items_tab INTO item_line.

    items_line = item_line.
    lv_posnr = items_line-posnr.
    AT NEW matnr.
      CLEAR: pack_qty, pack_weight.
      posnr = lv_posnr.
    ENDAT.
    pack_qty = pack_qty + items_line-remain_qty.
    IF NOT items_line-remain_weight IS INITIAL.
      pack_weight = items_line-remain_weight.
    ENDIF.



    packages-qty  =  CEIL( items_line-kwmeng ) .
*      CONDENSE packages-qty.
    packages-plant = items_line-werks.
    packages-brgew = items_line-brgew .
    packages-length = CEIL( items_line-laeng ).
    packages-width = CEIL( items_line-breit ).
    packages-height = CEIL( items_line-hoehe ).
    CONDENSE: packages-length, packages-width, packages-height.
*      PERFORM move_num_to_char_weight USING items_line-laeng CHANGING packages-length.
*      PERFORM move_num_to_char_weight USING items_line-breit CHANGING packages-width.
*      PERFORM move_num_to_char_weight USING items_line-hoehe CHANGING packages-height.
    CONDENSE: packages-length, packages-width, packages-height.
    IF items_line-kwmeng >= 1.
      APPEND packages.
    ENDIF.
    AT END OF matnr.
      IF pack_qty >= 1.
        SELECT SINGLE * FROM marm INTO ls_marm WHERE matnr = items_line-matnr
                                 AND ( meinh = 'CS' OR meinh = 'KAR' OR meinh = 'KI' ).
        IF sy-subrc = 0.
          packages-plant = items_line-werks.
          pw_temp_qty = pack_qty DIV ls_marm-umrez.
          packages-qty = CEIL( pw_temp_qty ).
          IF pw_temp_qty >= 1.
            packages-brgew =  ls_marm-brgew.
            packages-length = CEIL( items_line-laeng ).
            packages-width = CEIL( items_line-breit ).
            packages-height = CEIL( items_line-hoehe ).
            CONDENSE: packages-length, packages-width, packages-height.
            APPEND packages.
          ENDIF.
          IF pw_temp_qty < 1.
            pw_temp_qty = pack_qty MOD ls_marm-umrez.
            packages-brgew = pw_temp_qty * pack_weight.
            packages-qty = 1.
            packages-length = CEIL( items_line-laeng ).
            packages-width = CEIL( items_line-breit ).
            packages-height = CEIL( items_line-hoehe ).
            CONDENSE: packages-length, packages-width, packages-height.
            APPEND packages.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDAT.
  ENDLOOP.

  READ TABLE items_tab INTO items_line INDEX 1.

  REFRESH plant_rates.
  DATA: temp_tot_packages(5) TYPE c,
        lv_temp_packages(5) TYPE c.
  CLEAR temp_tot_packages.

  DATA: lv_pw_adrnr TYPE lfa1-adrnr.
  SELECT SINGLE pstlz regio land1 ort01 INTO (shipfrom_pcode , shipfrom_state, shipfrom_country, shipfrom_city) FROM t001w WHERE werks = ls_items-werks.
  shipto_pcode = shipto_party-pstlz .
  shipto_state = shipto_party-regio.
  shipto_country = shipto_party-land1.

  CALL FUNCTION '/PWEAVER/EFS_RATESHOP_CARRIERS'
   EXPORTING
     shipto_pcode           = shipto_party-pstlz
     shipfrom_pcode         = shipfrom_pcode
     shipto_country         = shipto_party-land1
     shipfrom_country       = shipfrom_country
     shipto_state           = shipto_party-regio
     shipfrom_state         = shipfrom_state
     plant                  = packages-plant
     shipto_city            = shipto_party-ort01
     shipfrom_city          = shipfrom_city
     vsbed                  = pw_vbak-vsbed
     carriercode            = carriercode
*     kdkg1                  = lv_pw_kdkg1
     waerk                  = waerk
   TABLES
     all_rates              = all_rates
     packages               = packages
*   LT_RATE                =
            .


  weightunit = lv_pw_weightunit.
  SORT all_rates BY freight ASCENDING.
  CLEAR: brgew,posnr,lv_service,lv_qty,lv_brgew,lv_additional_weight.
  CLEAR: ls_rate,t_temp,t_temp1,temp_value,pub_service, pub_rate.
  CLEAR: ltl_weight.
*      REFRESH: lt_pw_rates, lt_tmp_rates.

ENDFUNCTION.
