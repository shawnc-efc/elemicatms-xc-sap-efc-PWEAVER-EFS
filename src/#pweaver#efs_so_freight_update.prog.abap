*&---------------------------------------------------------------------*
*&  Include           /PWEAVER/EFS_SO_FREIGHT_UPDATE
*&---------------------------------------------------------------------*


  IF  ( sy-tcode = 'VA01' OR sy-tcode = 'VA02' ) or CALL_BAPI = 'X' .
    IF sy-ucomm = 'KKO1' OR sy-ucomm = 'SICH'  or call_bapi = 'X'
     OR  ( sy-ucomm = 'T\06' AND sy-dynnr = '5002' ).

      data: lv_TEMP_pw_rateshop type c,
            lv_pw_vbap_lines type i,
            LS_PW_VBAP TYPE VBAP.

      lv_TEMP_pw_rateshop = 'X'.
*      if call_bapi = 'X'.
*        DESCRIBE TABLE XVBAP LINES LV_PW_VBAP_LINES.
*        READ TABLE XVBAP INTO Ls_PW_VBAP INDEX LV_PW_VBAP_LINES.
*        IF VBAP-POSNR <> LS_PW_VBAP-POSNR.
*          CLEAR lv_TEMP_pw_rateshop.
*          ENDIF.
*       endif.
       if lv_TEMP_pw_rateshop = 'X'.



      DATA: temp_pw_vbap TYPE vbap.
      CLEAR temp_pw_vbap.
      DATA: lv_pw_rateshop TYPE /PWEAVER/CCONFIG-rate_shop.
      DATA:  fkonvkom TYPE  konvkom,
               ls_pw_xkomv TYPE komv,
               ls_pw_temp_xkomv type komv,
         fkonvkomx TYPE konvkomx.
      DATA: ls_pw_komt1 TYPE komt1.
      DATA: ls_pw_t683s TYPE t683s,
            ls_pw_t685 TYPE t685,
            ls_pw_t685a TYPE t685a.
      DATA: ls_pw_komk TYPE komk.

      DATA: ls_pw_payment TYPE /PWEAVER/PAYTERM.
      DATA: lv_pw_inco1 TYPE vbkd-inco1 .

 DATA: ls_pw_xvbpa TYPE   vbpavb.
          DATA: lt_rates  TYPE STANDARD TABLE OF /PWEAVER/RATEITEMS,
          lt_all_rates TYPE STANDARD TABLE OF /PWEAVER/RATEITEMS,
         ls_rates  TYPE /PWEAVER/RATEITEMS,
         ls_all_rates TYPE /PWEAVER/RATEITEMS.
DATA:
         lv_pw_kdkg1 TYPE vbkd-kdkg1,
         lv_pw_werks TYPE lips-werks.

      SELECT SINGLE * FROM /pweaver/payterm INTO ls_pw_payment WHERE inco = vbkd-inco1.
      READ TABLE xvbap INTO temp_pw_vbap INDEX 1.
      if lv_pw_werks is initial.
        lv_pw_werks = temp_pw_vbap-werks.
        endif.
      IF vbap-posnr = temp_pw_vbap-posnr .
        SELECT SINGLE rate_shop FROM /pweaver/cconfig INTO lv_pw_rateshop WHERE plant = lv_pw_werks
                                                                          AND rate_shop = 'X'.
        IF ls_pw_payment-paymentcode = 'SENDER'.
          IF lv_pw_rateshop = 'X'.
clear ls_pw_xvbpa.
 READ TABLE xvbpa INTO ls_pw_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.
      CALL FUNCTION '/PWEAVER/EFS_READ_SALES_ORDER'
  EXPORTING
        shipto_party      = KUWEV
        pw_vbak           = vbak
        vbkd              = vbkd
        CARRIERcode       = ls_PW_xvbpa-lifnr
     TABLES
       lt_items           = xvbap
       lt_rate            = lt_rates
       all_rates           = lt_all_rates.



**   If no ltl carrier is selected or maintained for OP Shipping condition
**   then choose the cheapest LTL carrier based on the freight.
SORT lt_all_rates BY freight ASCENDING.
if ls_PW_xvbpa-lifnr is not initial.
  READ TABLE lt_all_rates INTO LS_RATES with key lifnr = ls_PW_xvbpa-lifnr.
        IF sy-subrc = 0.
           APPEND ls_rates TO lt_rates.
        ENDIF.
  else.
        READ TABLE lt_all_rates INTO LS_RATES index 1.
        IF sy-subrc = 0.
           APPEND ls_rates TO lt_rates.
        ENDIF.
      endif.
      endif.



            READ TABLE lt_rates INTO ls_rates INDEX 1.
              IF sy-subrc = 0 and ls_pw_payment-freight = 'N'.
               clear ls_rates-freight.
               modify lt_rates from ls_rates index sy-tabix TRANSPORTING freight.
              ENDIF.


        IF NOT xkomv[] IS INITIAL.
read table xkomv into ls_pw_temp_xkomv index 1.
          READ TABLE xkomv INTO ls_pw_xkomv WITH KEY kposn = '000000' kschl = 'ZPUB' .
          IF sy-subrc <> 0.

            READ TABLE tkomk INTO ls_pw_komk INDEX 1.
            SELECT SINGLE * INTO  ls_pw_t683s FROM t683s WHERE kvewe = 'A'
                                                  AND   kappl = ls_pw_komk-kappl
                                                  AND   kalsm = ls_pw_komk-kalsm
                                                  AND   kschl = 'ZPUB'.
            IF sy-subrc = 0.
              SELECT SINGLE * FROM t685 INTO ls_pw_t685 WHERE kvewe = 'A'
                                          AND   kappl = ls_pw_komk-kappl
                                         AND   kschl = ls_pw_t683s-kschl.

              SELECT SINGLE * FROM t685a INTO ls_pw_t685a WHERE kappl = ls_pw_komk-kappl
                                                          AND   kschl = ls_pw_t683s-kschl.

              MOVE-CORRESPONDING ls_pw_t685 TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_t685a TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_t683s  TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_komt1 TO  ls_pw_xkomv.

              ls_pw_xkomv-kdatu      = ls_pw_komk-prsdt.
              ls_pw_xkomv-waers     = ls_pw_komk-waerk.
              ls_pw_xkomv-zaehk        = '01'.
              ls_pw_xkomv-zaeko = '01'.
              ls_pw_xkomv-kherk      = 'C'. " Manually entered "
*          ls_pw_xkomv-kmanu = 'C'. "Manual entry has priority" Check whether required
              ls_pw_xkomv-kmprs      = 'X'. "Condition changed manually"
              ls_pw_xkomv-ksteu = 'C'. "Changed manually"
              ls_pw_xkomv-updkz = 'I'.
              ls_pw_xkomv-mandt = sy-mandt.
              CLEAR: ls_pw_xkomv-knumh, ls_pw_xkomv-kwaeh.

              READ TABLE lt_rates INTO ls_rates INDEX 1.
              IF sy-subrc = 0.
                ls_pw_xkomv-kbetr = ls_rates-freight.
              ENDIF.
                    if not ls_pw_temp_xkomv-knumv is INITIAL.
             ls_pw_xkomv-knumv = ls_pw_temp_xkomv-knumv.
              endif.
              DATA: pw_xkomv_index TYPE sy-tabix.
              pw_xkomv_index = 1.
              INSERT ls_pw_xkomv  INTO xkomv  INDEX pw_xkomv_index.
            ENDIF.
          ELSE.
            pw_xkomv_index = sy-tabix.
            READ TABLE lt_rates INTO ls_rates INDEX 1.
            IF sy-subrc = 0 AND ls_rates-freight <> ls_pw_xkomv-kbetr.
              ls_pw_xkomv-kbetr = ls_rates-freight.
                 ls_pw_xkomv-kwert = ls_rates-freight.
              MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
              elseif   ls_pw_payment-paymentcode <> 'SENDER'.
                clear  ls_pw_xkomv-kbetr.
              MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
            ENDIF.
          ENDIF.

          READ TABLE xkomv INTO ls_pw_xkomv WITH KEY kposn = '000000' kschl = 'ZDIS' .
          IF sy-subrc <> 0.

            READ TABLE tkomk INTO ls_pw_komk INDEX 1.
            SELECT SINGLE * INTO  ls_pw_t683s FROM t683s WHERE kvewe = 'A'
                                                  AND   kappl = ls_pw_komk-kappl
                                                  AND   kalsm = ls_pw_komk-kalsm
                                                  AND   kschl = 'ZDIS'.
            IF sy-subrc = 0.
              SELECT SINGLE * FROM t685 INTO ls_pw_t685 WHERE kvewe = 'A'
                                          AND   kappl = ls_pw_komk-kappl
                                          AND   kschl = ls_pw_t683s-kschl.

              SELECT SINGLE * FROM t685a INTO ls_pw_t685a WHERE kappl = ls_pw_komk-kappl
                                                          AND   kschl = ls_pw_t683s-kschl.

              MOVE-CORRESPONDING ls_pw_t685 TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_t685a TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_t683s  TO ls_pw_komt1.
              MOVE-CORRESPONDING ls_pw_komt1 TO  ls_pw_xkomv.

              ls_pw_xkomv-kdatu      = ls_pw_komk-prsdt.
              ls_pw_xkomv-waers     = ls_pw_komk-waerk.
              ls_pw_xkomv-zaehk        = '01'.
              ls_pw_xkomv-zaeko = '01'.
              ls_pw_xkomv-kherk      = 'C'. " Manually entered "
*          ls_pw_xkomv-kmanu = 'C'. "Manual entry has priority" Check whether required
              ls_pw_xkomv-kmprs      = 'X'. "Condition changed manually"
              ls_pw_xkomv-ksteu = 'C'. "Changed manually"
              ls_pw_xkomv-updkz = 'I'.
              ls_pw_xkomv-mandt = sy-mandt.
              CLEAR: ls_pw_xkomv-knumh, ls_pw_xkomv-kwaeh.

              READ TABLE lt_rates INTO ls_rates INDEX 1.
              IF sy-subrc = 0.
                ls_pw_xkomv-kbetr = ls_rates-discount.
              ENDIF.
               if not ls_pw_temp_xkomv-knumv is INITIAL.
             ls_pw_xkomv-knumv = ls_pw_temp_xkomv-knumv.
              endif.
              pw_xkomv_index = 1.
              INSERT ls_pw_xkomv  INTO xkomv  INDEX pw_xkomv_index.
            ENDIF.
          ELSE.
            pw_xkomv_index = sy-tabix.
            READ TABLE lt_rates INTO ls_rates INDEX 1.
            IF sy-subrc = 0 AND ls_rates-DISCOUNT <> ls_pw_xkomv-kbetr.
              ls_pw_xkomv-kbetr = ls_rates-discount.
              MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
              elseif   ls_pw_payment-paymentcode <> 'SENDER'.
                clear  ls_pw_xkomv-kbetr.
              MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
            ENDIF.
          ENDIF.


        ENDIF.
     ENDIF.
ELSE.
  READ TABLE xkomv INTO ls_pw_xkomv WITH KEY kposn = '000000' kschl = 'ZPUB' .
  IF sy-subrc = 0.
     pw_xkomv_index = sy-tabix.
     clear  ls_pw_xkomv-kbetr.
     MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
    endif.
 READ TABLE xkomv INTO ls_pw_xkomv WITH KEY kposn = '000000' kschl = 'ZDIS' .
   IF sy-subrc = 0.
     pw_xkomv_index = sy-tabix.
     clear  ls_pw_xkomv-kbetr.
     MODIFY xkomv FROM ls_pw_xkomv INDEX pw_xkomv_index.
    endif.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDIF.

*}   INSERT
