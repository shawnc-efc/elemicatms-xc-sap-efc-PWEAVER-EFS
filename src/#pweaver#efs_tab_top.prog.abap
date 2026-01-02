*&---------------------------------------------------------------------*
*&  Include           /PWEAVER/EFS_TAB_TOP
*&---------------------------------------------------------------------*


CLASS zz_pw_event_receiver DEFINITION DEFERRED.

DATA: zz_event_receiver TYPE REF TO zz_pw_event_receiver .

DATA:   zz_pw_lt_rates  TYPE STANDARD TABLE OF /pweaver/rateitems,
        zz_pw_lt_all_rates TYPE STANDARD TABLE OF /pweaver/rateitems WITH HEADER LINE,
        zz_pw_ls_rates  TYPE /pweaver/rateitems,
        zz_pw_ls_all_rates TYPE /pweaver/rateitems,
        zz_pw_carrier_description(40) TYPE c,
        zz_pw_carrier TYPE lfa1-lifnr.

DATA: BEGIN OF zz_pw_ls_rateshop,
       check(1)  TYPE c,
       plant TYPE  /pweaver/rateitems-plant,
       brgew TYPE  /pweaver/rateitems-brgew,
       weightunit(5) TYPE c,
       freight TYPE  /pweaver/rateitems-freight,
       discount TYPE /pweaver/rateitems-discount,
       currencyunit(5) TYPE c,
       lifnr TYPE  /pweaver/rateitems-lifnr,
       vsbed TYPE vbak-vsbed,
       bezei(40)   TYPE c,
       line_color(4) TYPE c,
    END OF zz_pw_ls_rateshop.


DATA: zz_pw_lt_rateshop LIKE TABLE OF zz_pw_ls_rateshop WITH HEADER LINE.


DATA zz_pw_ls_fcat TYPE lvc_s_fcat .
DATA:  zz_pw_g_max TYPE i VALUE 100,
   zz_pw_g_repid LIKE sy-repid,
   zz_pw_gs_layout   TYPE lvc_s_layo,
   zz_pw_rateshop   TYPE scrfname VALUE 'RATESHOP_CTL',
   zz_pw_grid1  TYPE REF TO cl_gui_alv_grid,
   zz_pw_custom_container TYPE REF TO cl_gui_custom_container,
   zz_pw_gt_field_catalog TYPE slis_t_fieldcat_alv.
DATA zz_pw_gt_fieldcat TYPE lvc_t_fcat .

DATA: zz_ls_partner  LIKE vbpa,
          zz_ls_xvbpa LIKE xvbpa,
          zz_ls_yvbpa LIKE yvbpa.
DATA: zz_ls_lfa1 TYPE lfa1.

DATA: zz_ls_pw_old_adrc TYPE adrc,
      zz_ls_pw_new_adrc TYPE adrc.

DATA:  zz_objecttype TYPE swo_objtyp,
      zz_objectkey TYPE swo_typeid.
DATA: zz_fes_address_type TYPE  szad_field-addr_type,
    zz_fes_addr1 TYPE  addr1_val,
    zz_fes_addr2 TYPE  addr2_val,
    zz_fes_addr3 TYPE  addr3_val,
    zz_lvs_old_address_format TYPE vbadr.

DATA:   zz_lv_validation_status       TYPE string,
             zz_validation_status          TYPE string,
             zz_et_change_log              TYPE TABLE OF string,
             zz_ls_changelog              TYPE string,
             zz_lv_is_different            TYPE string,
             zz_e_residential TYPE string.

DATA :  zz_changelog1 TYPE string,
              zz_changelog2 TYPE string,
              zz_changelog3 TYPE string,
              zz_changelog4 TYPE string,
              zz_changelog5 TYPE string.

*----------------------------------------------------------------------*
*       CLASS lcl_event_receiver DEFINITION
*----------------------------------------------------------------------*
*
*----------------------------------------------------------------------*
CLASS zz_pw_event_receiver DEFINITION.

  PUBLIC SECTION.
    METHODS:
*Double-click control
zz_pw_handle_double_click
FOR EVENT double_click OF cl_gui_alv_grid
IMPORTING e_row e_column.

ENDCLASS.                    "lcl_event_receiver DEFINITION


*----------------------------------------------------------------------*
*       CLASS lcl_event_receiver IMPLEMENTATION
*----------------------------------------------------------------------*
*
*----------------------------------------------------------------------*
CLASS zz_pw_event_receiver IMPLEMENTATION.
  METHOD zz_pw_handle_double_click.

      DATA : zz_lf_tabix TYPE i,
                zz_carrier_index TYPE i.
    READ TABLE zz_pw_lt_rateshop INTO zz_pw_ls_rateshop INDEX e_row .
    IF sy-subrc = 0 .
*  vbak-vsbed = zz_pw_ls_rateshop-partner.
      zz_pw_carrier = zz_pw_ls_rateshop-lifnr.

      SELECT SINGLE description FROM /pweaver/cconfig INTO zz_pw_carrier_description WHERE lifnr = zz_pw_ls_rateshop-lifnr.
      DATA: zz_pw_status(100) TYPE c.
      CONCATENATE 'Carrier set to ' zz_pw_carrier_description INTO zz_pw_status SEPARATED BY space.

      LOOP AT zz_pw_lt_rateshop INTO zz_pw_ls_rateshop.
         zz_carrier_index = sy-tabix.
        IF zz_pw_ls_rateshop-lifnr = zz_pw_carrier.
          zz_pw_ls_rateshop-line_color =  'C510'.

          READ TABLE xvbpa INTO zz_ls_xvbpa WITH KEY posnr = '000000' parvw = 'SP'.
          IF sy-subrc = 0.

            SELECT SINGLE * FROM lfa1 INTO zz_ls_lfa1 WHERE lifnr = zz_pw_carrier.
            IF sy-subrc = 0.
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
                ELSE.
                  zz_ls_yvbpa-lifnr = zz_ls_lfa1-lifnr.
                  MODIFY yvbpa FROM zz_ls_yvbpa INDEX sy-tabix.
                  zz_ls_xvbpa-lifnr = zz_ls_lfa1-lifnr.
                  MODIFY xvbpa FROM zz_ls_xvbpa INDEX zz_lf_tabix.
                ENDIF.
              ENDIF.
            ENDIF.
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
              zz_ls_xvbpa-name1 = zz_ls_lfa1-name1.
              zz_ls_xvbpa-nrart = 'LI'.
              APPEND zz_ls_xvbpa TO xvbpa.
            ENDIF.
          ENDIF.
        ELSE.
          CLEAR zz_pw_ls_rateshop-line_color .
        ENDIF.
        MODIFY zz_pw_lt_rateshop FROM zz_pw_ls_rateshop INDEX     zz_carrier_index.
      ENDLOOP.

      MESSAGE i000(/pweaver/ecs) WITH zz_pw_status.
      CALL METHOD zz_pw_grid1->refresh_table_display.
    ENDIF.

  ENDMETHOD.                    "handle_hotspot_click
ENDCLASS.                    "lcl_event_receiver IMPLEMENTATION
