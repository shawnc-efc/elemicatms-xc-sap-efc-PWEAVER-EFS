*&---------------------------------------------------------------------*
*&  Include           /PWEAVER/EFS_TAB_I01
*&---------------------------------------------------------------------*



MODULE RATESHOP INPUT.
  CASE SY-UCOMM.
    WHEN 'RATESHOP' OR 'UPSRATESHOP'.

refresh: zz_pw_lt_rates, zz_pw_lt_all_rates.
REFRESH zz_pw_lt_rateshop.
*zz_pw_carrier = vbak-vsbed.
*
*select single vtext into zz_pw_carrier_description from TVSBt where spras = 'EN'
*                                                             AND VSBED = VBAK-VSBED.
READ TABLE xvbpa INTO zz_ls_xvbpa WITH KEY parvw = 'SP'.

CALL FUNCTION '/PWEAVER/EFS_READ_SALES_ORDER'
  EXPORTING
        shipto_party      = KUWEV
        pw_vbak           = vbak
        vbkd              = vbkd
*        CARRIERcode       = zz_ls_xvbpa-lifnr
     TABLES
       lt_items           = xvbap
       lt_rate            = zz_pw_lt_rates
       all_rates           = zz_pw_lt_all_rates.

if sy-ucomm = 'RATESHOP'.
  delete  zz_pw_lt_all_rates where carriertype = 'UPS'.
  ELSEIF sy-ucomm = 'UPSRATESHOP'.
    delete  zz_pw_lt_all_rates where carriertype <> 'UPS'.
   ENDIF.
FCODE = 'T\13'.

IF  zz_ls_xvbpa-lifnr IS NOT INITIAL.
  read table zz_pw_lt_all_rates into zz_pw_ls_all_rates WITH KEY LIFNR =  zz_ls_xvbpa-lifnr.
if sy-subrc = 0.
  append zz_pw_ls_all_rates to zz_pw_lt_rates.
 endif.
  ELSE.
SORT zz_pw_lt_all_rates  by freight ascending.
read table zz_pw_lt_all_rates into zz_pw_ls_all_rates index 1.
if sy-subrc = 0.
  append zz_pw_ls_all_rates to zz_pw_lt_rates.
 endif.
 ENDIF.

  loop at zz_pw_lt_all_rates into zz_pw_ls_all_rates .
     move-corresponding zz_pw_ls_all_rates to zz_pw_ls_rateshop.
     read table zz_pw_lt_rates into zz_pw_ls_rates with key plant = zz_pw_ls_all_rates-plant
                                                            lifnr = zz_pw_ls_all_rates-LIFNR.
     if sy-subrc = 0.
      zz_pw_ls_rateshop-line_color =  'C510'.
      zz_pw_ls_rateshop-check =  'X'.
*      VBAK-VSBED = zz_pw_ls_rateshop-partner.
      zz_pw_carrier = zz_pw_ls_rateshop-lifnr.
      READ TABLE xvbpa INTO zz_ls_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.
      if sy-subrc = 0.
        SELECT SINGLE * FROM lfa1 INTO zz_ls_lfa1 WHERE lifnr = zz_pw_carrier.
        IF sy-subrc = 0.
          DATA  zz_lf_tabix TYPE I.
          IF zz_ls_xvbpa-lifnr <> zz_pw_carrier.
            zz_lf_tabix = sy-tabix.
** Check whether the forwarding agent is CHANGED manually from the line item
** If the parter function is Changed, dont do anything
            READ TABLE yvbpa INTO zz_ls_yvbpa WITH KEY posnr = '000000' parvw = 'SP' .
            IF sy-subrc <> 0.
              zz_ls_partner-vbeln = vbak-vbeln.
              zz_ls_partner-posnr = '000000'.
              zz_ls_partner-parvw = 'SP'.
              zz_ls_partner-lifnr = zz_ls_lfa1-lifnr.
              zz_ls_partner-adrnr = zz_ls_lfa1-adrnr .
              zz_ls_partner-land1 = zz_ls_lfa1-land1.
              zz_ls_partner-adrda = 'D'.

              IF zz_ls_xvbpa-updkz = ' ' AND t180-trtyp EQ charv.
*   Save original version of LS_XVBPA to YVBPA
                zz_ls_yvbpa = zz_ls_xvbpa.
                APPEND zz_ls_yvbpa TO yvbpa.
                zz_ls_xvbpa-updkz = charu.
              ENDIF.

* Transfer changes back to table XVBPA
              MOVE-CORRESPONDING zz_ls_partner TO zz_ls_xvbpa.
              MODIFY xvbpa FROM zz_ls_xvbpa INDEX zz_lf_tabix.
              else.
                zz_ls_yvbpa-lifnr = zz_ls_lfa1-lifnr.
                 MODIFY yvbpa FROM zz_ls_yvbpa INDEX sy-tabix.
                zz_ls_xvbpa-lifnr = zz_ls_lfa1-lifnr.
                MODIFY xvbpa FROM zz_ls_xvbpa INDEX zz_lf_tabix.
            ENDIF.
          ENDIF.
          endif.
        ELSE.
** New entry must be created
** Check whether the forwarding agent is deleted manually from the line item
** If the parter function is deleted, dont do anything
          SELECT SINGLE * FROM lfa1 INTO zz_ls_lfa1 WHERE lifnr = zz_pw_carrier.
          IF sy-subrc = 0.
            zz_ls_partner-vbeln = vbak-vbeln.
            zz_ls_partner-posnr = '000000'.
            zz_ls_partner-parvw = 'SP'.
            zz_ls_partner-lifnr = zz_ls_lfa1-lifnr.
            zz_ls_partner-adrnr = zz_ls_lfa1-adrnr .
            zz_ls_partner-land1 = zz_ls_lfa1-land1.
            zz_ls_partner-adrda = 'D'.
            MOVE-CORRESPONDING zz_ls_partner TO zz_ls_xvbpa.
            zz_ls_xvbpa-updkz = chari.
            zz_ls_xvbpa-NAME1 = zz_ls_lfa1-name1.
            zz_ls_xvbpa-NRART = 'LI'.
            APPEND zz_ls_xvbpa TO xvbpa.
          ENDIF.
        ENDIF.
        else.
      clear:  zz_pw_ls_rateshop-line_color, zz_pw_ls_rateshop-check .
     endif.


      CLEAR zz_pw_ls_rateshop-bezei.
  select single DESCRIPTION from /pweaver/cconfig into zz_pw_ls_rateshop-BEZEI
   where LIFNR = zz_pw_ls_rateshop-lifnr.

  append zz_pw_ls_rateshop to zz_pw_lt_rateshop.
  endloop.


  if zz_pw_custom_container is initial.
  create object zz_pw_custom_container
        exporting
            container_name = zz_pw_rateshop
        exceptions
            cntl_error = 1
            cntl_system_error = 2
            create_error = 3
            lifetime_error = 4
            lifetime_dynpro_dynpro_link = 5.
    if sy-subrc ne 0.
* add your handling, for example
      call function 'POPUP_TO_INFORM'
           exporting
                titel = zz_pw_g_repid
                txt2  = sy-subrc
                txt1  = 'The control could not be created'(510).
    endif.
* create an instance of alv control
    create object zz_pw_grid1
         exporting i_parent = zz_pw_custom_container.


*
refresh zz_pw_gt_fieldcat.
*DATA ls_fcat type lvc_s_fcat .
zz_pw_ls_fcat-fieldname = 'PLANT' .
*ls_fcat-inttype = 'C' .
zz_pw_ls_fcat-outputlen = '10' .
zz_pw_ls_fcat-coltext = 'Plant' .
zz_pw_ls_fcat-seltext = 'Plant' .
APPEND zz_pw_ls_fcat to zz_pw_gt_fieldcat .
CLEAR zz_pw_ls_fcat .

zz_pw_ls_fcat-fieldname = 'BRGEW' .
*ls_fcat-inttype = 'C' .
zz_pw_ls_fcat-outputlen = '15' .
zz_pw_ls_fcat-coltext = 'Weight' .
zz_pw_ls_fcat-seltext = 'Weight' .
APPEND zz_pw_ls_fcat to zz_pw_gt_fieldcat .
CLEAR zz_pw_ls_fcat .

zz_pw_ls_fcat-fieldname = 'FREIGHT' .
*ls_fcat-inttype = 'C' .
zz_pw_ls_fcat-outputlen = '15' .
zz_pw_ls_fcat-coltext = 'Published Freight' .
zz_pw_ls_fcat-seltext = 'Published Freight' .
APPEND zz_pw_ls_fcat to zz_pw_gt_fieldcat .
CLEAR zz_pw_ls_fcat .

zz_pw_ls_fcat-fieldname = 'PARTNER' .
*ls_fcat-inttype = 'C' .
zz_pw_ls_fcat-outputlen = '15' .
zz_pw_ls_fcat-coltext = 'Carrier Service' .
zz_pw_ls_fcat-seltext = 'Carrier Service' .
APPEND zz_pw_ls_fcat to zz_pw_gt_fieldcat .
CLEAR zz_pw_ls_fcat .

zz_pw_ls_fcat-fieldname = 'BEZEI' .
*ls_fcat-inttype = 'C' .
zz_pw_ls_fcat-outputlen = '40' .
zz_pw_ls_fcat-coltext = 'Description' .
zz_pw_ls_fcat-seltext =  'Description' .
APPEND zz_pw_ls_fcat to zz_pw_gt_fieldcat .
CLEAR zz_pw_ls_fcat .

    zz_pw_gs_layout-grid_title = 'EFS - Enterprise Freight Shopping'.
    zz_pw_gs_layout-info_fname = 'LINE_COLOR'.

    call method zz_pw_grid1->set_table_for_first_display
         exporting
                   is_layout        = zz_pw_gs_layout

         changing  it_outtab        = zz_pw_lt_rateshop[]
                   it_fieldcatalog = zz_pw_gt_fieldcat.

 create object zz_event_receiver.
 set handler zz_event_receiver->zz_pw_handle_double_click for zz_pw_grid1.
ELSE.

call method zz_pw_grid1->refresh_table_display.
ENDIF.


ENDCASE.
  ENDMODULE.
