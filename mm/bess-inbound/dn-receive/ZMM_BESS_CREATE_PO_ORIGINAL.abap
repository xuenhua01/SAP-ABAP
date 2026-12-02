FUNCTION zmm_bess_create_po.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IV_REQUEST) TYPE  STRING
*"  EXPORTING
*"     VALUE(EV_RESPONSE) TYPE  STRING
*"----------------------------------------------------------------------
*" 改前原逻辑（生产机）。不读不写 PACKAGE_MATNR / PACKAGE_PO_NUMBER，
*" 不写 STATUS / MESSAGE 到 ZCNMMT0060。成功固定 S / Success。
*" 由当前带 >>> [NEW] 的版本去掉全部新增块还原。2026-11-24。
*"----------------------------------------------------------------------
  DATA: ls_req           TYPE zcnmms0106,
        ls_resp          TYPE zcnmms0107,
        ls_header        LIKE LINE OF ls_req-header,
        ls_item          LIKE LINE OF ls_header-item,
        ls_serial        LIKE LINE OF ls_item-by01i,
        ls_zcnmmt0060    TYPE zcnmmt0060,
        ls_zcnmmt0060_i  TYPE zcnmmt0060_i,
        ls_zmmt0031      TYPE zmmt0031,
        lt_zcnmmt0060    TYPE STANDARD TABLE OF zcnmmt0060,
        lt_zcnmmt0060_i  TYPE STANDARD TABLE OF zcnmmt0060_i,
        lv_str1          TYPE string,
        lv_str2          TYPE string,
        lv_like          TYPE string,
        lv_pspid         TYPE ps_pspid,
        lv_off           TYPE i,
        lv_datum         TYPE syst_datum,
        lv_uzeit         TYPE syst_uzeit,
        lv_uname         TYPE syst_uname,
        lr_cx            TYPE REF TO cx_root,
        lv_line          TYPE zcnmmt0060_i-line.

  TRY.
      /ui2/cl_json=>deserialize(
        EXPORTING
          json        = iv_request
          pretty_name = /ui2/cl_json=>pretty_mode-camel_case
        CHANGING
          data        = ls_req ).
    CATCH cx_root INTO lr_cx.
      ls_resp-status  = 'E'.
      ls_resp-message = lr_cx->get_text( ).
      ev_response = /ui2/cl_json=>serialize(
                      EXPORTING
                        data        = ls_resp
                        pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
  ENDTRY.

  IF ls_req IS NOT INITIAL.
    lv_datum = sy-datum.
    lv_uzeit = sy-uzeit.
    lv_uname = sy-uname.

    LOOP AT ls_req-header INTO ls_header.

      LOOP AT ls_header-item INTO ls_item.
        CLEAR: ls_zcnmmt0060, lv_str1, lv_str2, lv_like, lv_pspid, ls_zmmt0031.

        ls_zcnmmt0060-vbeln = ls_header-vbeln.
        ls_zcnmmt0060-bukrs = ls_header-bukrs.

        ls_zcnmmt0060-posnr = ls_item-posnr.
        ls_zcnmmt0060-matnr = ls_item-matnr.

        SPLIT ls_item-pspid AT '/' INTO lv_str1 lv_str2.

        IF lv_str1 IS NOT INITIAL.
          SELECT SINGLE * FROM zmmt0031
            INTO ls_zmmt0031
            WHERE project = lv_str1.
          IF sy-subrc = 0.
            CONCATENATE '%' lv_str1 '%' INTO lv_like.

            SELECT pspid FROM proj UP TO 1 ROWS
              INTO ls_zcnmmt0060-pspid
              WHERE pspid LIKE lv_like
                AND vbukr = ls_zmmt0031-bukrs_ly.
            ENDSELECT.

            IF strlen( lv_str2 ) >= 2.
              SELECT pspid FROM proj UP TO 1 ROWS
                INTO lv_pspid
                WHERE pspid LIKE lv_like
                  AND vbukr = ls_zmmt0031-bukrs_qy.
              ENDSELECT.
              IF lv_pspid IS NOT INITIAL.
                lv_off = strlen( lv_str2 ) - 2.
                CONCATENATE lv_pspid '-01-' lv_str2+lv_off(2)
                       INTO ls_zcnmmt0060-ps_psp_pnr.
              ENDIF.
            ENDIF.
          ENDIF.
        ENDIF.

        IF ls_zcnmmt0060-pspid IS INITIAL.
          ls_zcnmmt0060-pspid = lv_str1.
        ENDIF.
        IF ls_zcnmmt0060-ps_psp_pnr IS INITIAL.
          ls_zcnmmt0060-ps_psp_pnr = lv_str2.
        ENDIF.

        ls_zcnmmt0060-lfimg  = ls_item-kwmeng.
        ls_zcnmmt0060-lgort  = ls_item-lgort.
        ls_zcnmmt0060-kbetr  = ls_item-kbetr.
        ls_zcnmmt0060-konwa  = ls_item-konwa.
        ls_zcnmmt0060-kpein  = ls_item-kpein.
        ls_zcnmmt0060-kmein  = ls_item-kmein.
        ls_zcnmmt0060-zdatum = lv_datum.
        ls_zcnmmt0060-zuzeit = lv_uzeit.
        ls_zcnmmt0060-zuname = lv_uname.

        APPEND ls_zcnmmt0060 TO lt_zcnmmt0060.

        CLEAR lv_line.
        LOOP AT ls_item-by01i INTO ls_serial.
          lv_line = lv_line + 1.
          CLEAR ls_zcnmmt0060_i.
          ls_zcnmmt0060_i-vbeln = ls_zcnmmt0060-vbeln.
          ls_zcnmmt0060_i-posnr = ls_zcnmmt0060-posnr.
          ls_zcnmmt0060_i-line  = lv_line.
          ls_zcnmmt0060_i-sernr = ls_serial-sernr.
          APPEND ls_zcnmmt0060_i TO lt_zcnmmt0060_i.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.

    IF lt_zcnmmt0060 IS NOT INITIAL.
      MODIFY zcnmmt0060 FROM TABLE lt_zcnmmt0060.
      IF sy-subrc = 0.
        COMMIT WORK AND WAIT.
        IF lt_zcnmmt0060_i IS NOT INITIAL.
          MODIFY zcnmmt0060_i FROM TABLE lt_zcnmmt0060_i.
          IF sy-subrc = 0.
            COMMIT WORK AND WAIT.
            ls_resp-status  = 'S'.
            ls_resp-message = 'Success'.
          ELSE.
            ROLLBACK WORK.
            ls_resp-status  = 'E'.
            ls_resp-message = 'Updata add-on table(zcnmmt0060_i) failed'.
          ENDIF.
        ELSE.
          ls_resp-status  = 'S'.
          ls_resp-message = 'Success'.
        ENDIF.
      ELSE.
        ROLLBACK WORK.
        ls_resp-status  = 'E'.
        ls_resp-message = 'Updata add-on table(zcnmmt0060) failed'.
      ENDIF.
    ELSE.
      ls_resp-status  = 'E'.
      ls_resp-message = 'No data updated'.
    ENDIF.
  ELSE.
    ls_resp-status  = 'E'.
    ls_resp-message = 'No data'.
  ENDIF.

  IF ls_resp IS NOT INITIAL.
    ev_response = /ui2/cl_json=>serialize(
                    EXPORTING
                      data        = ls_resp
                      pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
  ENDIF.

ENDFUNCTION.
