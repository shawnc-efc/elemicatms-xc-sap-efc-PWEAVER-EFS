*&---------------------------------------------------------------------*
*&  Include           /PWEAVER/EFS_SO_UPDATE_CARRIER
*&---------------------------------------------------------------------*



* For Sales Order

IF fcode <> 'LOES'.

  IF sy-tcode = 'VA01' OR sy-tcode = 'VA02' OR CALL_BAPI = 'X'.



*if sy-tcode = 'VA01' or sy-tcode = 'VA02'.
    DATA: ls_partner  LIKE vbpa,
          ls_xvbpa LIKE xvbpa,
          ls_yvbpa LIKE yvbpa,
           ls_vbak  LIKE vbak,
           ls_vbap  LIKE vbap,
          lf_tabix LIKE sy-tabix,
          lv_brgew TYPE vbap-brgew,
          lv_kunwe TYPE vbpa-kunnr.
    DATA: lt_rates  TYPE STANDARD TABLE OF /pweaver/rateitems,
          lt_all_rates TYPE STANDARD TABLE OF /pweaver/rateitems,
         ls_rates  TYPE /pweaver/rateitems,
         ls_all_rates TYPE /pweaver/rateitems.

    DATA: lv_vsart TYPE vbkd-vsart.
    DATA: ls_xvbkd LIKE xvbkd,
          ls_yvbkd LIKE yvbkd,
          lv_service TYPE lfa1-lifnr.
    DATA g_exit(1)        TYPE c.
    DATA: ls_lfa1 TYPE lfa1.

    DATA: bestrateid(30) TYPE c,
          allratesid(30) TYPE c.

    DATA: ls_komv TYPE komv.
    CLEAR lv_brgew.

     DATA: ls_pw_payment TYPE /pweaver/payterm.
      DATA: lv_pw_inco1 TYPE vbkd-inco1,
            lv_pw_rateshop type c .



*      SELECT SINGLE inco1 FROM vbkd INTO lv_pw_inco1 WHERE vbeln = vbak-vbeln AND posnr = '000000'.
      SELECT SINGLE * FROM /pweaver/payterm INTO ls_pw_payment WHERE inco = vbkd-inco1.
 DATA: temp_pw_vbap TYPE vbap.
 READ TABLE xvbap INTO temp_pw_vbap INDEX 1.

    SELECT SINGLE rate_shop FROM /pweaver/cconfig INTO lv_pw_rateshop WHERE plant = temp_pw_vbap-werks
                                                                          AND rate_shop = 'Y'.

        IF ls_pw_payment-paymentcode = 'SENDER'.
          IF lv_pw_rateshop = 'Y'.
 DATA: ls_pw_xvbpa TYPE   vbpavb.
clear ls_pw_xvbpa.
 READ TABLE xvbpa INTO ls_pw_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.

    CALL FUNCTION '/PWEAVER/EFS_READ_SALES_ORDER'
  EXPORTING
        shipto_party      = KUWEV
        pw_vbak           = vbak
        vbkd              = vbkd
        CARRIERcode       = zz_ls_xvbpa-lifnr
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
      endif.

***Update Partner Function (Forwarding Agent )for each line item .
*      LOOP AT xvbap INTO ls_vbap.
**Get the Partner for the line items based on the plant
        LOOP AT lt_rates INTO ls_rates. " WHERE werks = ls_vbap-werks.
*          select single carriertype into lv_sortl from zcscarrierconfig where lifnr = ls_rates-vsart.
          READ TABLE xvbpa INTO ls_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.
          IF sy-subrc = 0.
            vbak-vsbed = ls_rates-vsbed.
            SELECT SINGLE * FROM lfa1 INTO ls_lfa1 WHERE lifnr = ls_rates-lifnr.
            IF sy-subrc = 0.
              IF ls_xvbpa-lifnr <> ls_lfa1-lifnr.
                lf_tabix = sy-tabix.
** Check whether the forwarding agent is CHANGED manually from the line item
** If the parter function is Changed, dont do anything
                READ TABLE yvbpa INTO ls_yvbpa WITH KEY posnr = '000000' parvw = 'SP' .
                IF sy-subrc <> 0.
                  ls_partner-vbeln = vbak-vbeln.
                  ls_partner-posnr = ls_vbap-posnr.
                  ls_partner-parvw = 'SP'.
                  ls_partner-lifnr = ls_lfa1-lifnr.
                  ls_partner-adrnr = ls_lfa1-adrnr .
                  ls_partner-land1 = ls_lfa1-land1.
                  ls_partner-adrda = 'D'.

                  IF ls_xvbpa-updkz = ' ' AND t180-trtyp EQ charv.
*   Save original version of LS_XVBPA to YVBPA
                    ls_yvbpa = ls_xvbpa.
                    APPEND ls_yvbpa TO yvbpa.
                    ls_xvbpa-updkz = charu.
                  ENDIF.

* Transfer changes back to table XVBPA
                  MOVE-CORRESPONDING ls_partner TO ls_xvbpa.
                  MODIFY xvbpa FROM ls_xvbpa INDEX lf_tabix.
                ENDIF.
              ENDIF.
            ENDIF.
          ELSE.

** New entry must be created
** Check whether the forwarding agent is deleted manually from the line item
** If the parter function is deleted, dont do anything
*            vbak-vsbed = ls_rates-vsbed.
            SELECT SINGLE * FROM lfa1 INTO ls_lfa1 WHERE lifnr = ls_rates-lifnr.
            IF sy-subrc = 0.
              ls_partner-vbeln = vbak-vbeln.
              ls_partner-posnr = ls_vbap-posnr.
              ls_partner-parvw = 'SP'.
              ls_partner-lifnr = ls_lfa1-lifnr.
              ls_partner-adrnr = ls_lfa1-adrnr .
              ls_partner-land1 = ls_lfa1-land1.
              ls_partner-adrda = 'D'.

              MOVE-CORRESPONDING ls_partner TO ls_xvbpa.
              ls_xvbpa-updkz = chari.
              APPEND ls_xvbpa TO xvbpa.
            ENDIF.

          ENDIF.

        ENDLOOP.
*      ENDLOOP.


      ENDIF.

    ENDIF.
