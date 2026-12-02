*&---------------------------------------------------------------------*
*& Report ZCNMMR0029
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zcnmmr0029.

TABLES:
  ekpo.

DEFINE set_fieldcat1.
  CLEAR gs_fieldcat .
  gs_fieldcat-fieldname  = &1."内表的字段
  gs_fieldcat-scrtext_l  = &2."在ALV里面显示的名字
  gs_fieldcat-scrtext_m  = &2."在ALV里面显示的名字
  gs_fieldcat-scrtext_s  = &2."在ALV里面显示的名字
  gs_fieldcat-reptext    = &2."在ALV里面显示的名字

  APPEND gs_fieldcat TO gt_fieldcat .
END-OF-DEFINITION.

TYPES:
  BEGIN OF typ_alv,
    ebeln   TYPE zcnmmt0061-ebeln,
    vbeln   TYPE zcnmmt0061-vbeln,
    mblnr   TYPE zcnmmt0061-mblnr,
    mjahr   TYPE zcnmmt0061-mjahr,
    message TYPE zcnmmt0061-message,
  END OF typ_alv.

DATA:
  gt_zcnmmt0060   TYPE STANDARD TABLE OF zcnmmt0060,
  gs_zcnmmt0060   TYPE zcnmmt0060,
  gt_zcnmmt0060_i TYPE STANDARD TABLE OF zcnmmt0060_i,
  gs_zcnmmt0060_i TYPE zcnmmt0060_i,
  gt_zcnmmt0061   TYPE STANDARD TABLE OF zcnmmt0061,
  gs_zcnmmt0061   TYPE zcnmmt0061,
  gt_alv          TYPE STANDARD TABLE OF typ_alv,
  gs_alv          TYPE typ_alv,
  gt_fieldcat     TYPE lvc_t_fcat,
  gs_fieldcat     TYPE lvc_s_fcat,
  gs_layout       TYPE lvc_s_layo,
  lv_zdatum       TYPE sy-datum,
  lv_zuzeit       TYPE sy-uzeit,
  lv_zuname       TYPE sy-uname.

DATA:
  lv_mblnr   TYPE mblnr,
  lv_mjahr   TYPE mjahr,
  lv_zeile   TYPE zeile,
  lv_message TYPE char200.

DATA:
  lt_request TYPE TABLE OF bapideliciousrequest,
  ls_request TYPE bapideliciousrequest,
  lt_created TYPE TABLE OF bapideliciouscreateditems,
  ls_created TYPE bapideliciouscreateditems,
  lt_serial  TYPE TABLE OF bapiobdlvitmserno,
  ls_serial  TYPE bapiobdlvitmserno,
  lt_return  TYPE TABLE OF bapiret2,
  ls_return  TYPE bapiret2,
  lv_vbeln   TYPE vbeln_vl.

DATA:
  ls_vbsk      TYPE vbsk,
  lt_komdlgn   TYPE TABLE OF komdlgn,
  ls_komdlgn   TYPE komdlgn,
  lt_vbfs      TYPE TABLE OF vbfs,
*  lt_likp      TYPE TABLE OF likp,
  lt_lips      TYPE TABLE OF lips,
  lt_vbls      TYPE TABLE OF vbls,
  lt_spe_vbfs  TYPE TABLE OF /spe/vbfs,
  lv_vbeln_ibd TYPE vbeln_vl.

DATA:
  ls_vbkok LIKE vbkok,
  lv_error TYPE xfeld,
  lt_prott TYPE TABLE OF prott,
  ls_prott TYPE prott,
  lt_vbpok TYPE TABLE OF vbpok,
  ls_vbpok TYPE vbpok.

SELECT-OPTIONS:
  s_ebeln FOR ekpo-ebeln.

SELECT ekpo~ebeln,
       ekpo~ebelp,
       ekpo~menge,
       ekpo~meins,
       ekpo~werks,
       ekpo~lgort,
       ekpo~matnr,
       ekko~lifnr
  FROM ekko
 INNER JOIN ekpo
    ON ekpo~ebeln = ekko~ebeln
  INTO TABLE @DATA(gt_ekpo)
 WHERE ekko~ebeln IN @s_ebeln.

SORT gt_ekpo BY ebeln ebelp .

SELECT *
  FROM zcnmmt0060
  INTO TABLE gt_zcnmmt0060
 WHERE ebeln IN s_ebeln.

DATA(lt_zcnmmt0060) = gt_zcnmmt0060.
SORT lt_zcnmmt0060 BY vbeln ASCENDING
                      posnr ASCENDING.
IF lt_zcnmmt0060 IS NOT INITIAL.
  SELECT *
    FROM zcnmmt0060_i
    INTO TABLE gt_zcnmmt0060_i
     FOR ALL ENTRIES IN lt_zcnmmt0060
    WHERE vbeln = lt_zcnmmt0060-vbeln
     AND  posnr = lt_zcnmmt0060-posnr.
ENDIF.

lv_zdatum = sy-datum.
lv_zuzeit = sy-uzeit.
lv_zuname = sy-uname.

LOOP AT gt_ekpo INTO DATA(ls_ekpo).
  DATA(gs_ekpo) = ls_ekpo.
  CLEAR:
    lt_serial.

  CLEAR ls_request .
  ls_request-id                 = sy-tabix.
  ls_request-document_type      = 'B'.       "B = Purchase Order 采购订单
  ls_request-document_numb      = gs_ekpo-ebeln. "PO号 EBELN
  ls_request-document_item      = gs_ekpo-ebelp.    "PO行 EBELP
  ls_request-quantity_base__uom = gs_ekpo-menge.       "本次创建IBD数量（PO单位）
  ls_request-plant              = gs_ekpo-werks.   "工厂
  ls_request-stge_loc           = gs_ekpo-lgort.   "库存地点
  ls_request-delivery_date      = sy-datum.    "交货日期
  APPEND ls_request TO lt_request.

  AT END OF ebelp.
    LOOP AT gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060)
      WHERE ebeln = gs_ekpo-ebeln. "PO号.
      LOOP AT gt_zcnmmt0060_i INTO DATA(ls_zcnmmt0060_i)
        WHERE vbeln = ls_zcnmmt0060-vbeln
          AND posnr = ls_zcnmmt0060-posnr.

        CLEAR ls_serial.
        ls_serial-ref_doc    = ls_zcnmmt0060-ebeln.    "PO号 EBELN
        ls_serial-ref_doc_it = ls_zcnmmt0060-posnr.    "PO行 EBELP
        ls_serial-serialno   = ls_zcnmmt0060_i-sernr.

        APPEND ls_serial TO lt_serial.

      ENDLOOP.

    ENDLOOP.
    gs_zcnmmt0061-ebeln  = gs_ekpo-ebeln.
    gs_zcnmmt0061-ebelp  = gs_ekpo-ebelp.
    gs_zcnmmt0061-zdatum = lv_zdatum.
    gs_zcnmmt0061-zuzeit = lv_zuzeit.
    gs_zcnmmt0061-zuname = lv_zuname.

    gs_alv-ebeln  = gs_ekpo-ebeln.

    IF lt_request IS NOT INITIAL.

      CALL FUNCTION 'BAPI_DELIVERYPROCESSING_EXEC'
        TABLES
          request        = lt_request
          createditems   = lt_created
          return         = lt_return
          item_serial_no = lt_serial.

      LOOP AT lt_return  INTO ls_return WHERE type CA  'IEAX'.
        MESSAGE ID ls_return-id TYPE ls_return-type NUMBER ls_return-number
        INTO DATA(lv_msg)
        WITH ls_return-message_v1 ls_return-message_v2 ls_return-message_v3 ls_return-message_v4.
        lv_message = |{ lv_message }/{ lv_msg }|.
      ENDLOOP.

      IF sy-subrc EQ 0.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.

        gs_zcnmmt0061-message = lv_message.
        APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.

        gs_alv-message = lv_message.
        APPEND gs_alv TO gt_alv.
      ELSE.

        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.

        READ TABLE lt_created INTO ls_created INDEX 1 .
        IF sy-subrc = 0 .
          lv_vbeln_ibd = ls_created-document_numb.
        ENDIF.

        gs_zcnmmt0061-vbeln = lv_vbeln_ibd.
        gs_alv-vbeln        = lv_vbeln_ibd.

* ---- BDC: 通过 VL32N 更新交货单行项目生产日期 LIPS-HSDAT ----
        DATA lv_bdc_err TYPE char1.
        CLEAR lv_bdc_err.

        PERFORM frm_bdc_update_hsdat USING lv_vbeln_ibd
                                  CHANGING lv_bdc_err
                                           lv_message.

        IF lv_bdc_err IS NOT INITIAL.
          gs_zcnmmt0061-message = lv_message.
          APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
          gs_alv-message = lv_message.
          APPEND gs_alv TO gt_alv.
        ENDIF.
        " 获取lips 数据
        SELECT vbeln,
               posnr,
               matnr,
               werks,
               lgort,
               lfimg,
               meins,
               vgbel,
               vgpos
          FROM lips
          INTO TABLE @DATA(lt_lips_d)
          WHERE vbeln = @lv_vbeln_ibd.

        IF lt_lips_d IS NOT INITIAL .

          LOOP AT lt_lips_d INTO DATA(ls_lisp_d).
*            ls_item-material   = ls_lisp_d-matnr.    "物料
*            ls_item-plant      = ls_lisp_d-werks.    "工厂
*            ls_item-stge_loc   = ls_lisp_d-lgort.    "库存地点
*            ls_item-move_type  = '101'.            "移动类型
*            ls_item-mvt_ind    = 'B' .             "移动标识
*            ls_item-spec_stock = 'Q' .             "特殊库存
*            ls_item-entry_qnt  = ls_lisp_d-lfimg.    "收货数量
*            ls_item-entry_uom  = ls_lisp_d-meins.    "基本单位
*
*            " 基于入库交货单
*            ls_item-deliv_numb = ls_lisp_d-vbeln.    "IBD单号
*            ls_item-deliv_item = ls_lisp_d-posnr.    "IBD行项目
*
*            " 如果IBD来源于采购订单，补充PO信息
*            IF ls_lisp_d-vgbel IS NOT INITIAL.
*              ls_item-po_number = ls_lisp_d-vgbel.
*              ls_item-po_item   = ls_lisp_d-vgpos.
*            ENDIF.
*            APPEND ls_item TO lt_item.

*           HEADER
            ls_vbkok-vbeln_vl = ls_lisp_d-vbeln.
            ls_vbkok-wabuc = 'X'.
*           ITEM
            ls_vbpok-vbeln_vl = ls_lisp_d-vbeln.    "IBD单号
            ls_vbpok-posnr_vl = ls_lisp_d-posnr.    "IBD行项目
            ls_vbpok-vbeln    = ls_lisp_d-vbeln.    "IBD单号
            ls_vbpok-posnn    = ls_lisp_d-posnr.    "IBD行项目
            ls_vbpok-matnr    = ls_lisp_d-matnr.    "物料
            ls_vbpok-werks    = ls_lisp_d-werks.    "工厂
            ls_vbpok-lfimg    = ls_lisp_d-lfimg.    "收货数量
            ls_vbpok-meins    = ls_lisp_d-meins.    "基本单位
            ls_vbpok-hsdat    = sy-datum.           "生产日期
            APPEND ls_vbpok TO lt_vbpok .
            CLEAR ls_vbpok .
          ENDLOOP.
        ENDIF.

        IF lt_vbpok IS NOT INITIAL AND lv_bdc_err IS INITIAL.

*          CALL FUNCTION 'BAPI_GOODSMVT_CREATE'
*            EXPORTING
*              goodsmvt_header  = ls_header
*              goodsmvt_code    = ls_code
*            IMPORTING
*              materialdocument = lv_matdoc
*              matdocumentyear  = lv_year
*            TABLES
*              goodsmvt_item    = lt_item
*              return           = lt_return.
          CALL FUNCTION 'WS_DELIVERY_UPDATE'
            EXPORTING
              vbkok_wa                  = ls_vbkok
              update_picking            = 'X'
              commit                    = 'X'
              delivery                  = ls_vbkok-vbeln_vl
            IMPORTING
              ef_error_in_goods_issue_0 = lv_error
            TABLES
              prot                      = lt_prott
              vbpok_tab                 = lt_vbpok
            EXCEPTIONS
              error_message             = 1
              OTHERS                    = 2.
          IF sy-subrc <> 0  OR lv_error = 'X'.   "过账失败

            CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.

            LOOP AT lt_prott INTO ls_prott WHERE msgty CA 'EA'.
              MESSAGE ID ls_prott-msgid
                   TYPE ls_prott-msgty
                   NUMBER ls_prott-msgno
                   WITH ls_prott-msgv1 ls_prott-msgv2
                        ls_prott-msgv3 ls_prott-msgv4
                   INTO DATA(lv_msg_1).
              lv_message = |{ lv_message }{ lv_msg_1 }|.
            ENDLOOP.

            gs_zcnmmt0061-message = lv_message.
            APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.

            gs_alv-message = lv_message.
            APPEND gs_alv TO gt_alv.

          ELSE.
* 获取物料凭证
            CLEAR lv_mblnr.
            IMPORT lv_mblnr FROM MEMORY ID 'BORGR_MATDOC'.

            CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
              EXPORTING
                wait = 'X'.

            WAIT UP TO 2 SECONDS.

            IF lv_mblnr IS NOT INITIAL .
              SELECT SINGLE *
                FROM ekbe
                INTO @DATA(ls_ekbe)
               WHERE ( bwart = 'Z07' OR bwart = '101' )
                 AND vbeln_st = @ls_vbkok-vbeln_vl
                 AND belnr    = @lv_mblnr.
              IF sy-subrc = 0 .
                lv_mblnr = ls_ekbe-belnr .
                lv_mjahr = ls_ekbe-gjahr .
              ENDIF.
            ELSE .
              SELECT  *
              FROM ekbe
              INTO TABLE  @DATA(lt_ekbe)
              WHERE ( bwart = 'Z07' OR bwart = '101' )
                AND vbeln_st = @ls_vbkok-vbeln_vl.

              SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING .
              READ TABLE lt_ekbe INTO ls_ekbe INDEX 1 .
              IF sy-subrc = 0.
                lv_mblnr = ls_ekbe-belnr .
                lv_mjahr = ls_ekbe-gjahr .
                lv_zeile = ls_ekbe-buzei .
              ENDIF.
            ENDIF.

            gs_zcnmmt0061-mblnr = lv_mblnr.
            gs_zcnmmt0061-mjahr = lv_mjahr.
            gs_zcnmmt0061-zeile = lv_zeile.
            APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
            gs_alv-mblnr  = lv_mblnr.
            gs_alv-mjahr  = lv_mjahr.
            APPEND gs_alv TO gt_alv.

          ENDIF.

        ENDIF.

      ENDIF.

    ENDIF.
    CLEAR:
      lt_created,
      lt_request,
      lv_message,
      lt_return,
      ls_return,
      lv_mblnr,
      lv_zeile,
      lv_mjahr.
    CLEAR:
      ls_vbsk,
      lt_komdlgn,
      ls_komdlgn,
      lt_vbfs,
      lt_lips,
      lt_vbls,
      lt_spe_vbfs,
      lv_vbeln_ibd.
  ENDAT.

ENDLOOP.

IF gt_zcnmmt0061 IS NOT INITIAL.
  MODIFY zcnmmt0061 FROM TABLE gt_zcnmmt0061.
ENDIF.

CLEAR:
gs_layout.
gs_layout-zebra      = abap_true.
gs_layout-cwidth_opt = abap_true.

set_fieldcat1  'EBELN'      TEXT-t01.
set_fieldcat1  'VBELN'      TEXT-t05.
set_fieldcat1  'MBLNR'      TEXT-t02.
set_fieldcat1  'MJAHR'      TEXT-t03.
set_fieldcat1  'MESSAGE'    TEXT-t04.

CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
  EXPORTING
    i_callback_program = sy-repid
    is_layout_lvc      = gs_layout
    it_fieldcat_lvc    = gt_fieldcat
    i_save             = 'A'
  TABLES
    t_outtab           = gt_alv
  EXCEPTIONS
    program_error      = 1
    OTHERS             = 2.

IF sy-subrc NE 0.
  MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
        WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
ENDIF.

*&---------------------------------------------------------------------*
*& FORM FRM_BDC_UPDATE_HSDAT
*&---------------------------------------------------------------------*
*& 通过 BDC (VL32N) 更新内向交货单行项目生产日期 LIPS-HSDAT
*&---------------------------------------------------------------------*
FORM frm_bdc_update_hsdat USING    uv_vbeln    TYPE vbeln_vl
                          CHANGING cv_err      TYPE char1
                                   cv_message  TYPE char200.

  DATA: lt_bdc    TYPE TABLE OF bdcdata,
        lt_bdcmsg TYPE TABLE OF bdcmsgcoll,
        lt_posnr  TYPE TABLE OF lips-posnr,
        ls_bdcmsg TYPE bdcmsgcoll,
        lv_zls    TYPE char2,
        lv_msgtxt TYPE char220,
        lv_mode   TYPE ctu_mode,
        lv_update TYPE ctu_update.

* BDC 执行模式: N=后台静默; 更新方式: S=同步更新
  lv_mode   = 'N'.
  lv_update = 'S'.

  CLEAR cv_err.
  REFRESH: lt_bdc, lt_bdcmsg, lt_posnr.

  SELECT posnr
    FROM lips
    INTO TABLE lt_posnr
    WHERE vbeln = uv_vbeln
    ORDER BY posnr.

  IF lt_posnr IS INITIAL.
    RETURN.
  ENDIF.

* 初始屏：输入单号回车
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = 'LIKP-VBELN' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=ENT2' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-VBELN' fval = uv_vbeln ) TO lt_bdc.

* 逐行进入明细维护 HSDAT
  LOOP AT lt_posnr INTO DATA(lv_posnr).
    lv_zls = sy-tabix.
    CONDENSE lv_zls NO-GAPS.
    IF strlen( lv_zls ) = 1.
      CONCATENATE '0' lv_zls INTO lv_zls.
    ENDIF.

    APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=IDET_T' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = |LIPS-POSNR({ lv_zls })| ) TO lt_bdc.

    APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '3000' dynbegin = 'X' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=T\02' ) TO lt_bdc.

    APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '3000' dynbegin = 'X' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '/00' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = 'LIPS-HSDAT' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'LIPS-HSDAT' fval = sy-datum ) TO lt_bdc.

    APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '3000' dynbegin = 'X' ) TO lt_bdc.
    APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=BACK_T' ) TO lt_bdc.
  ENDLOOP.

* 保存
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=SICH_T' ) TO lt_bdc.

  CALL TRANSACTION 'VL32N' USING lt_bdc
                          MODE lv_mode
                          UPDATE lv_update
                          MESSAGES INTO lt_bdcmsg.

* BDC 结果检查
  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    cv_err = 'X'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    cv_message = |{ cv_message }{ lv_msgtxt };|.
  ENDLOOP.

ENDFORM.
