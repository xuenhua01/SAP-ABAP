*&---------------------------------------------------------------------*
*& Report ZCNMMR0029
*& NAME:ZCNMMR0029-BAPI-BATCH-BDC
*& 功能：
*&   BAPI_DELIVERYPROCESSING_EXEC  创建内向交货
*&   WS_DELIVERY_UPDATE            收货
*&   BAPI_BATCH_CHANGE             批次主数据的供应商批次
*&   frm_bdc_set_batch             VL32N 维护批次 BDC（LIPS-CHARG / LIPS-LICHN）
*&   frm_bdc_post_gr               VL32N 过账收货 BDC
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
  lv_message TYPE char200,
  lv_sn_it   TYPE posnr,
  lv_sn_lp   TYPE xfeld,
  lv_sn_mat  TYPE matnr,
  lv_sernp   TYPE marc-sernp,
  lv_sn_miss TYPE xfeld,
  lv_xchpf   TYPE marc-xchpf,
  lv_charg   TYPE charg_d,
  lv_lichn   TYPE lichn,
  lv_line_lp TYPE xfeld.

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
  lv_vbeln_ibd TYPE vbeln_vl,
  lv_fm_used   TYPE xfeld. " >>> [NEW] 本程序是否已调用过 WS_DELIVERY_UPDATE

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

* 散件 0060 往往没有 EBELN：再用 ZMATNR_PKG = SUBMI(转成 MATNR 内码) 补进来
DATA: lv_pkg_60   TYPE zcnmmt0060-zmatnr_pkg,
      lt_0060_pkg TYPE STANDARD TABLE OF zcnmmt0060,
      ls_0060_pkg TYPE zcnmmt0060.
SELECT ebeln,
       submi
  FROM ekko
  INTO TABLE @DATA(lt_ekko_sub)
 WHERE ebeln IN @s_ebeln.
LOOP AT lt_ekko_sub INTO DATA(ls_ekko_sub).
  CHECK ls_ekko_sub-submi IS NOT INITIAL.
  CLEAR lv_pkg_60.
  REFRESH lt_0060_pkg.
  lv_pkg_60 = ls_ekko_sub-submi.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_pkg_60
    IMPORTING
      output = lv_pkg_60
    EXCEPTIONS
      OTHERS = 2.
  SELECT *
    FROM zcnmmt0060
    INTO TABLE lt_0060_pkg
   WHERE zmatnr_pkg = lv_pkg_60.
  LOOP AT lt_0060_pkg INTO ls_0060_pkg.
    READ TABLE gt_zcnmmt0060 TRANSPORTING NO FIELDS
      WITH KEY vbeln = ls_0060_pkg-vbeln
               posnr = ls_0060_pkg-posnr.
    IF sy-subrc <> 0.
      APPEND ls_0060_pkg TO gt_zcnmmt0060.
    ENDIF.
  ENDLOOP.
ENDLOOP.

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
* >>> [NEW] 散件只算好两个批次，建单不传 BATCH；建单后由 BDC 写入
*     大部件仍走原建单（不传 BATCH）
  CLEAR: lv_xchpf, lv_charg, lv_lichn, lv_line_lp.
  PERFORM frm_lp_po_is_loose USING gs_ekpo-ebeln gs_ekpo-matnr
                            CHANGING lv_line_lp.
  IF lv_line_lp = 'X'.
    PERFORM frm_lp_fill_batch USING gs_ekpo-ebeln gs_ekpo-matnr
                              CHANGING lv_charg lv_lichn.
  ENDIF.
  APPEND ls_request TO lt_request.

  AT END OF ebelp.
* >>> [NEW] 每个 PO 行单独建 IBD/过账，先清掉上一行残留，避免第二张带着第一张的行
    CLEAR:
      lt_vbpok,
      ls_vbpok,
      lt_prott,
      lv_error,
      ls_vbkok,
      gs_zcnmmt0061,
      gs_alv,
      lv_message.
    LOOP AT gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060)
      WHERE ebeln = gs_ekpo-ebeln
         OR ebeln IS INITIAL. "0060 尚未回写 PO 时按包取出的行
*     散件：PSPID_S 有值且无 '/'，按物料对 PO 行；原 DN 仍用 POSNR
      CLEAR: lv_sn_it, lv_sn_lp, lv_sn_mat.
      lv_sn_it = ls_zcnmmt0060-posnr.
      PERFORM frm_lp_is_loose USING ls_zcnmmt0060-pspid_s CHANGING lv_sn_lp.
      IF lv_sn_lp = 'X'.
        CLEAR lv_sn_it.
        lv_sn_mat = ls_zcnmmt0060-matnr.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input  = lv_sn_mat
          IMPORTING
            output = lv_sn_mat
          EXCEPTIONS
            OTHERS = 2.
        READ TABLE gt_ekpo ASSIGNING FIELD-SYMBOL(<fs_ek_sn>)
          WITH KEY ebeln = gs_ekpo-ebeln
                   matnr = lv_sn_mat.
        IF sy-subrc = 0.
          lv_sn_it = <fs_ek_sn>-ebelp.
        ENDIF.
      ENDIF.
      IF lv_sn_lp = 'X' AND lv_sn_it IS INITIAL.
        CONTINUE.
      ENDIF.
* >>> [NEW] 散件只把当前 PO 行的序列号传给本张 IBD
      IF lv_sn_lp = 'X' AND lv_sn_it <> gs_ekpo-ebelp.
        CONTINUE.
      ENDIF.
      LOOP AT gt_zcnmmt0060_i INTO DATA(ls_zcnmmt0060_i)
        WHERE vbeln = ls_zcnmmt0060-vbeln
          AND posnr = ls_zcnmmt0060-posnr.

        CLEAR ls_serial.
        ls_serial-ref_doc    = ls_zcnmmt0060-ebeln.    "PO号 EBELN
        ls_serial-ref_doc_it = lv_sn_it.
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

* >>> [NEW] IBD 前：MARC-SERNP = Z001 且序列号入参为空则报错，不调 BAPI
    CLEAR: lv_sernp, lv_sn_miss.
    SELECT SINGLE sernp
      FROM marc
      INTO lv_sernp
     WHERE matnr = gs_ekpo-matnr
       AND werks = gs_ekpo-werks.
    IF sy-subrc = 0 AND lv_sernp = 'Z001'.
      LOOP AT lt_serial TRANSPORTING NO FIELDS
        WHERE serialno IS NOT INITIAL.
        EXIT.
      ENDLOOP.
      IF sy-subrc <> 0.
        lv_sn_miss = 'X'.
        lv_message = |物料{ gs_ekpo-matnr }为序列号管理，创建交货单时序列号不能为空|.
        gs_zcnmmt0061-message = lv_message.
        APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
        gs_alv-message = lv_message.
        APPEND gs_alv TO gt_alv.
      ENDIF.
    ENDIF.

    IF lt_request IS NOT INITIAL AND lv_sn_miss IS INITIAL.

* NAME:ZCNMMR0029-BAPI-BATCH-BDC
* >>> [NEW] 散件批次改由建单后 VL32N BDC 写，不再调 BAPI_BATCH_CREATE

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

* >>> [NEW] 散件专用：创建交货单之后 → VL32N BDC 写 CHARG/LICHN → 再收货
*     大部件 lv_line_lp 为空，整段不执行，下面仍走原收货逻辑
        DATA lv_bdc_err TYPE char1.
        CLEAR lv_bdc_err.
        IF lv_line_lp = 'X'.
          PERFORM frm_lp_set_batch USING lv_vbeln_ibd
                                         gs_ekpo-ebeln
                                         gs_ekpo-matnr
                                CHANGING lv_charg
                                         lv_lichn
                                         lv_bdc_err
                                         lv_message.
          IF lv_bdc_err IS NOT INITIAL.
            gs_zcnmmt0061-message = lv_message.
            APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
            gs_alv-message = lv_message.
            APPEND gs_alv TO gt_alv.
          ELSE.
            PERFORM frm_lp_chg_batch USING gs_ekpo-matnr
                                           lv_charg
                                           gs_ekpo-werks
                                           lv_lichn.
          ENDIF.
        ENDIF.

* >>> [NEW] 散件 BDC 失败则不再收货；大部件不受影响
        IF lv_bdc_err IS INITIAL.
        " 获取lips 数据
        SELECT vbeln,
               posnr,
               matnr,
               werks,
               lgort,
               lfimg,
               meins,
               charg,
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
* >>> [NEW] 仅散件过账时带上两个批次；大部件不填
            IF lv_line_lp = 'X'.
              IF lv_charg IS NOT INITIAL.
                ls_vbpok-charg = lv_charg.
              ENDIF.
              IF lv_lichn IS NOT INITIAL.
                ls_vbpok-lichn = lv_lichn.
              ENDIF.
              ls_vbpok-spe_inb_itm_upd = 'X'.
            ENDIF.
            APPEND ls_vbpok TO lt_vbpok .
            CLEAR ls_vbpok .
          ENDLOOP.
        ENDIF.

        IF lt_vbpok IS NOT INITIAL.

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

            CLEAR lv_message.
            LOOP AT lt_prott INTO ls_prott WHERE msgty CA 'EA'.
              MESSAGE ID ls_prott-msgid
                   TYPE ls_prott-msgty
                   NUMBER ls_prott-msgno
                   WITH ls_prott-msgv1 ls_prott-msgv2
                        ls_prott-msgv3 ls_prott-msgv4
                   INTO DATA(lv_msg_1).
              IF lv_message IS INITIAL.
                lv_message = lv_msg_1.
              ELSE.
                lv_message = |{ lv_message };{ lv_msg_1 }|.
              ENDIF.
            ENDLOOP.
            IF lv_message IS INITIAL.
              lv_message = '过账失败'.
            ENDIF.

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
              ELSE.
* >>> [NEW] 内存凭证不属于本交货单，作废后按交货单再查
                CLEAR: lv_mblnr, lv_mjahr, lv_zeile.
              ENDIF.
            ENDIF.
            IF lv_mblnr IS INITIAL.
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

* >>> [NEW] 仅散件：函数未出凭证时再补 VL32N 过账；大部件不走
            IF lv_mblnr IS INITIAL AND lv_line_lp = 'X'.
              PERFORM frm_bdc_post_gr USING lv_vbeln_ibd
                                     CHANGING lv_mblnr
                                              lv_mjahr
                                              lv_zeile
                                              lv_message.
            ENDIF.

* >>> [NEW] 仅散件：过账接口成功但没有物料凭证按失败写；大部件仍按原逻辑回写
            IF lv_mblnr IS INITIAL AND lv_line_lp = 'X'.
              lv_message = |{ lv_message }过账未生成物料凭证|.
              gs_zcnmmt0061-message = lv_message.
              APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
              gs_alv-message = lv_message.
              APPEND gs_alv TO gt_alv.
            ELSE.
              IF lv_line_lp = 'X'.
                PERFORM frm_lp_chg_batch USING gs_ekpo-matnr
                                               lv_charg
                                               gs_ekpo-werks
                                               lv_lichn.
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
        ENDIF. " lv_bdc_err IS INITIAL：散件 BDC 失败跳过收货；大部件始终走这里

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
      lv_mjahr,
      lv_sernp,
      lv_sn_miss,
      lv_xchpf,
      lv_charg,
      lv_lichn,
      lv_line_lp,
* >>> [NEW] 行结束再清一次过账工作区
      lt_vbpok,
      ls_vbpok,
      lt_prott,
      lv_error,
      ls_vbkok,
      lv_bdc_err.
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

* >>> [NEW] 散件：029 失败把 0060 从 S 改成 E，成功保持 S
PERFORM frm_lp_upd_0060.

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
*& FORM FRM_LP_UPD_0060
*&---------------------------------------------------------------------*
*& >>> [NEW] 按 0061 结果回写散件 0060：无物料凭证 = E，有凭证 = S
*&---------------------------------------------------------------------*
FORM frm_lp_upd_0060.

  DATA:
    lv_matnr TYPE matnr,
    lv_pomt  TYPE matnr,
    lv_chg   TYPE xfeld,
    lv_is_lp TYPE xfeld.

  CHECK gt_zcnmmt0060 IS NOT INITIAL.
  CHECK gt_zcnmmt0061 IS NOT INITIAL.

  SELECT ebeln,
         ebelp,
         matnr
    FROM ekpo
    INTO TABLE @DATA(lt_ek)
     FOR ALL ENTRIES IN @gt_zcnmmt0061
   WHERE ebeln = @gt_zcnmmt0061-ebeln
     AND ebelp = @gt_zcnmmt0061-ebelp.

  LOOP AT gt_zcnmmt0060 ASSIGNING FIELD-SYMBOL(<fs_60>).
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING <fs_60>-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    lv_matnr = <fs_60>-matnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_matnr
      IMPORTING
        output = lv_matnr
      EXCEPTIONS
        OTHERS = 2.
    LOOP AT gt_zcnmmt0061 INTO DATA(ls_61)
      WHERE ebeln = <fs_60>-ebeln.
      READ TABLE lt_ek INTO DATA(ls_ek)
        WITH KEY ebeln = ls_61-ebeln
                 ebelp = ls_61-ebelp.
      CHECK sy-subrc = 0.
      lv_pomt = ls_ek-matnr.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = lv_pomt
        IMPORTING
          output = lv_pomt
        EXCEPTIONS
          OTHERS = 2.
      CHECK lv_pomt = lv_matnr.
      IF ls_61-mblnr IS INITIAL.
        <fs_60>-status = 'E'.
        IF ls_61-message IS NOT INITIAL.
          <fs_60>-message = ls_61-message.
        ELSEIF ls_61-vbeln IS NOT INITIAL.
          <fs_60>-message = |内向交货单{ ls_61-vbeln }过账失败|.
        ELSE.
          <fs_60>-message = |创建交货单或过账失败|.
        ENDIF.
      ELSE.
        <fs_60>-status = 'S'.
        CLEAR <fs_60>-message.
      ENDIF.
      lv_chg = 'X'.
      EXIT.
    ENDLOOP.
  ENDLOOP.

  IF lv_chg = 'X'.
    MODIFY zcnmmt0060 FROM TABLE gt_zcnmmt0060.
    COMMIT WORK AND WAIT.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_LP_PO_IS_LOOSE
*&---------------------------------------------------------------------*
*& 当前 PO 行是否散件：0060 有对应物料且 PSPID_S 按 /后第一位不是 P
*&---------------------------------------------------------------------*
FORM frm_lp_po_is_loose USING    pv_ebeln TYPE ebeln
                                 pv_matnr TYPE matnr
                        CHANGING cv_lp    TYPE xfeld.

  DATA:
    lv_mat    TYPE matnr,
    lv_m60    TYPE matnr,
    lv_pkg_po TYPE matnr,
    lv_submi  TYPE ekko-submi,
    ls_60     TYPE zcnmmt0060,
    lv_is_lp  TYPE xfeld.

  CLEAR cv_lp.
  IF pv_ebeln IS NOT INITIAL.
    SELECT SINGLE submi
      FROM ekko
      INTO lv_submi
     WHERE ebeln = pv_ebeln.
    lv_pkg_po = lv_submi.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_pkg_po
      IMPORTING
        output = lv_pkg_po
      EXCEPTIONS
        OTHERS = 2.
  ENDIF.
  lv_mat = pv_matnr.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_mat
    IMPORTING
      output = lv_mat
    EXCEPTIONS
      OTHERS = 2.

  LOOP AT gt_zcnmmt0060 INTO ls_60 WHERE ebeln = pv_ebeln.
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_60-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    lv_m60 = ls_60-matnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_m60
      IMPORTING
        output = lv_m60
      EXCEPTIONS
        OTHERS = 2.
    CHECK lv_m60 = lv_mat.
    IF lv_pkg_po IS NOT INITIAL
   AND ls_60-zmatnr_pkg IS NOT INITIAL
   AND ls_60-zmatnr_pkg <> lv_pkg_po.
      CONTINUE.
    ENDIF.
    cv_lp = 'X'.
    RETURN.
  ENDLOOP.

  LOOP AT gt_zcnmmt0060 INTO ls_60.
    CHECK ls_60-ebeln IS INITIAL.
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_60-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    IF lv_pkg_po IS NOT INITIAL
   AND ls_60-zmatnr_pkg IS NOT INITIAL
   AND ls_60-zmatnr_pkg <> lv_pkg_po.
      CONTINUE.
    ENDIF.
    lv_m60 = ls_60-matnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_m60
      IMPORTING
        output = lv_m60
      EXCEPTIONS
        OTHERS = 2.
    CHECK lv_m60 = lv_mat.
    cv_lp = 'X'.
    RETURN.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_LP_FILL_BATCH
*&---------------------------------------------------------------------*
*& 供应商批次 = ZMATNR_PKG 外部号第3-7位 + 补零到10位的DN；批次 = 能源DN
*&---------------------------------------------------------------------*
FORM frm_lp_fill_batch USING    pv_ebeln TYPE ebeln
                                pv_matnr TYPE matnr
                       CHANGING cv_charg TYPE charg_d
                                cv_lichn TYPE lichn.

  DATA:
    lv_mat   TYPE matnr,
    lv_m60   TYPE matnr,
    lv_dn    TYPE vbeln,
    lv_pkg   TYPE zcnmmt0060-zmatnr_pkg,
    lv_pkg_d TYPE matnr,
    lv_5     TYPE c LENGTH 5,
    lv_dn10  TYPE vbeln,
    lv_len   TYPE i,
    ls_60    TYPE zcnmmt0060,
    lv_is_lp TYPE xfeld,
    lv_submi TYPE ekko-submi.

  CLEAR: cv_charg, cv_lichn.
  IF pv_ebeln IS NOT INITIAL.
    SELECT SINGLE submi
      FROM ekko
      INTO lv_submi
     WHERE ebeln = pv_ebeln.
    lv_pkg = lv_submi.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_pkg
      IMPORTING
        output = lv_pkg
      EXCEPTIONS
        OTHERS = 2.
  ENDIF.
  DATA(lv_pkg_po) = lv_pkg.
  CLEAR lv_pkg.

  lv_mat = pv_matnr.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_mat
    IMPORTING
      output = lv_mat
    EXCEPTIONS
      OTHERS = 2.

  LOOP AT gt_zcnmmt0060 INTO ls_60 WHERE ebeln = pv_ebeln.
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_60-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    lv_m60 = ls_60-matnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_m60
      IMPORTING
        output = lv_m60
      EXCEPTIONS
        OTHERS = 2.
    CHECK lv_m60 = lv_mat.
    IF lv_pkg_po IS NOT INITIAL
   AND ls_60-zmatnr_pkg IS NOT INITIAL
   AND ls_60-zmatnr_pkg <> lv_pkg_po.
      CONTINUE.
    ENDIF.
    lv_dn  = ls_60-vbeln.
    lv_pkg = ls_60-zmatnr_pkg.
    EXIT.
  ENDLOOP.
* 0060 无 PO：只取本张 PO 的包号行
  IF lv_dn IS INITIAL.
    LOOP AT gt_zcnmmt0060 INTO ls_60.
      CLEAR lv_is_lp.
      PERFORM frm_lp_is_loose USING ls_60-pspid_s CHANGING lv_is_lp.
      CHECK lv_is_lp = 'X'.
      IF lv_pkg_po IS NOT INITIAL
     AND ls_60-zmatnr_pkg IS NOT INITIAL
     AND ls_60-zmatnr_pkg <> lv_pkg_po.
        CONTINUE.
      ENDIF.
      lv_m60 = ls_60-matnr.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = lv_m60
        IMPORTING
          output = lv_m60
        EXCEPTIONS
          OTHERS = 2.
      CHECK lv_m60 = lv_mat.
      lv_dn  = ls_60-vbeln.
      lv_pkg = ls_60-zmatnr_pkg.
      EXIT.
    ENDLOOP.
  ENDIF.
  IF lv_pkg IS INITIAL.
    lv_pkg = lv_pkg_po.
  ENDIF.
  CHECK lv_dn IS NOT INITIAL.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_dn
    IMPORTING
      output = lv_dn10.

  cv_charg = lv_dn10.

* LICHN = 散件包外部号第3-7位 + 只把能源DN补零到10位
  lv_pkg_d = lv_pkg.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
    EXPORTING
      input  = lv_pkg_d
    IMPORTING
      output = lv_pkg_d
    EXCEPTIONS
      OTHERS = 2.
  CONDENSE lv_pkg_d NO-GAPS.
  lv_len = strlen( lv_pkg_d ).
  IF lv_len >= 7.
    lv_5 = lv_pkg_d+2(5).
  ELSEIF lv_len > 2.
    lv_5 = lv_pkg_d+2.
  ELSE.
    lv_5 = lv_pkg_d.
  ENDIF.
  CONCATENATE lv_5 lv_dn10 INTO cv_lichn.
  CONDENSE cv_lichn NO-GAPS.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_LP_SET_BATCH
*&---------------------------------------------------------------------*
*& 过账前 VL32N BDC 写两个批次：CHARG=能源DN，LICHN=包号第3-7位+10位DN
*&---------------------------------------------------------------------*
FORM frm_lp_set_batch USING    pv_ibd   TYPE vbeln_vl
                               pv_ebeln TYPE ebeln
                               pv_matnr TYPE matnr
                      CHANGING cv_charg TYPE charg_d
                               cv_lichn TYPE lichn
                               cv_err   TYPE char1
                               cv_message TYPE char200.

  IF cv_lichn IS INITIAL AND cv_charg IS INITIAL.
    PERFORM frm_lp_fill_batch USING pv_ebeln pv_matnr
                              CHANGING cv_charg cv_lichn.
  ENDIF.
  IF cv_lichn IS INITIAL AND cv_charg IS INITIAL.
    RETURN.
  ENDIF.
  IF pv_ibd IS INITIAL.
    RETURN.
  ENDIF.

  PERFORM frm_bdc_set_batch USING pv_ibd
                                  cv_charg
                                  cv_lichn
                         CHANGING cv_err
                                  cv_message.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_LP_ENSURE_BATCH
*&---------------------------------------------------------------------*
*& 散件：先用能源DN建立批次主数据，避免过账时系统连番
*& BAPI_BATCH_CREATE + BAPIBATCHATT-VENDRBATCH
*&---------------------------------------------------------------------*
FORM frm_lp_ensure_batch USING pv_matnr TYPE matnr
                               pv_charg TYPE charg_d
                               pv_werks TYPE werks_d
                               pv_lichn TYPE lichn.

* MATERIAL 必须用 BAPI 接口类型，MATNR(40) 会 dump CALL_FUNCTION_CONFLICT_TYPE
  DATA:
    lv_mat   TYPE bapibatchkey-material,
    lv_batch TYPE bapibatchkey-batch,
    lv_werks TYPE bapibatchkey-plant,
    ls_attr  TYPE bapibatchatt,
    lt_ret   TYPE TABLE OF bapiret2.

  CHECK pv_charg IS NOT INITIAL.

  lv_mat = pv_matnr.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_mat
    IMPORTING
      output = lv_mat
    EXCEPTIONS
      OTHERS = 2.
  lv_batch = pv_charg.
  lv_werks = pv_werks.

  CLEAR ls_attr.
  ls_attr-vendrbatch = pv_lichn.

  CALL FUNCTION 'BAPI_BATCH_CREATE'
    EXPORTING
      material         = lv_mat
      batch            = lv_batch
      plant            = lv_werks
      batchattributes  = ls_attr
    TABLES
      return           = lt_ret.

  LOOP AT lt_ret TRANSPORTING NO FIELDS WHERE type CA 'AEX'.
    EXIT.
  ENDLOOP.
  IF sy-subrc = 0.
*   批次已存在则改供应商批次
    PERFORM frm_lp_chg_batch USING pv_matnr pv_charg pv_werks pv_lichn.
    RETURN.
  ENDIF.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_LP_CHG_BATCH
*&---------------------------------------------------------------------*
*& 散件：BAPI_BATCH_CHANGE 写批次主数据供应商批次 MCH1-LICHA
*& 结构 BAPIBATCHATT-VENDRBATCH（不是 BAPIBATCHCTRL）
*&---------------------------------------------------------------------*
FORM frm_lp_chg_batch USING pv_matnr TYPE matnr
                            pv_charg TYPE charg_d
                            pv_werks TYPE werks_d
                            pv_lichn TYPE lichn.

* MATERIAL 必须用 BAPI 接口类型，MATNR(40) 会 dump CALL_FUNCTION_CONFLICT_TYPE
  DATA:
    lv_mat   TYPE bapibatchkey-material,
    lv_batch TYPE bapibatchkey-batch,
    lv_werks TYPE bapibatchkey-plant,
    ls_attr  TYPE bapibatchatt,
    ls_attrx TYPE bapibatchattx,
    lt_ret   TYPE TABLE OF bapiret2.

  CHECK pv_charg IS NOT INITIAL.
  CHECK pv_lichn IS NOT INITIAL.

  lv_mat = pv_matnr.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_mat
    IMPORTING
      output = lv_mat
    EXCEPTIONS
      OTHERS = 2.
  lv_batch = pv_charg.
  lv_werks = pv_werks.

  CLEAR: ls_attr, ls_attrx.
  ls_attr-vendrbatch  = pv_lichn.
  ls_attrx-vendrbatch = 'X'.

  CALL FUNCTION 'BAPI_BATCH_CHANGE'
    EXPORTING
      material         = lv_mat
      batch            = lv_batch
      plant            = lv_werks
      batchattributes  = ls_attr
      batchattributesx = ls_attrx
    TABLES
      return           = lt_ret.

  LOOP AT lt_ret TRANSPORTING NO FIELDS WHERE type CA 'AEX'.
    EXIT.
  ENDLOOP.
  IF sy-subrc <> 0.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_BDC_SET_BATCH
*& NAME:ZCNMMR0029-BAPI-BATCH-BDC
*&---------------------------------------------------------------------*
*& VL32N 维护批次 BDC：概览屏写 LIPS-CHARG(nn)/LIPS-LICHN(nn)
*& 规则：CHARG=能源DN；LICHN=ZMATNR_PKG第3-7位+补零到10位的DN
*& 屏号沿用本程序已有录屏 SAPMV50A 4104/1000/3000
*&---------------------------------------------------------------------*
FORM frm_bdc_set_batch USING    uv_vbeln TYPE vbeln_vl
                                uv_charg TYPE charg_d
                                uv_lichn TYPE lichn
                       CHANGING cv_err   TYPE char1
                                cv_message TYPE char200.

* SHDB 录屏 ZVL32N_BATCH：
* VL32N → 4104 输入交货单 → 1000 概览直接写 LIPS-CHARG(01)/LIPS-LICHN(01) → =SICH_T
  DATA: lt_bdc    TYPE TABLE OF bdcdata,
        lt_bdcmsg TYPE TABLE OF bdcmsgcoll,
        lt_posnr  TYPE TABLE OF lips-posnr,
        ls_bdcmsg TYPE bdcmsgcoll,
        lv_zls    TYPE char2,
        lv_fnam   TYPE bdcdata-fnam,
        lv_date   TYPE char10,
        lv_msgtxt TYPE char220,
        lv_mode   TYPE ctu_mode,
        lv_update TYPE ctu_update.

  lv_mode   = 'N'.
  lv_update = 'S'.
  WRITE sy-datum TO lv_date.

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

* 初始屏 4104
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = 'LIKP-VBELN' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=ENT2' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-VBELN' fval = uv_vbeln ) TO lt_bdc.

* 概览屏 1000：日期 + 按行写批次/供应商批次（与 SHDB 一致，不进明细）
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '/00' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1602SUBSCREEN_HEADER' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-BLDAT' fval = lv_date ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1202SUBSCREEN_BODY' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-LFDAT_LA' fval = lv_date ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-LFUHR_LA' fval = '00:00' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-WAUHR_IST_LA' fval = '00:00' ) TO lt_bdc.

  LOOP AT lt_posnr INTO DATA(lv_posnr).
    lv_zls = sy-tabix.
    CONDENSE lv_zls NO-GAPS.
    IF strlen( lv_zls ) = 1.
      CONCATENATE '0' lv_zls INTO lv_zls.
    ENDIF.
    IF uv_charg IS NOT INITIAL.
      CONCATENATE 'LIPS-CHARG(' lv_zls ')' INTO lv_fnam.
      APPEND VALUE bdcdata( fnam = lv_fnam fval = uv_charg ) TO lt_bdc.
    ENDIF.
    IF uv_lichn IS NOT INITIAL.
      CONCATENATE 'LIPS-LICHN(' lv_zls ')' INTO lv_fnam.
      APPEND VALUE bdcdata( fnam = lv_fnam fval = uv_lichn ) TO lt_bdc.
      APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = lv_fnam ) TO lt_bdc.
    ENDIF.
  ENDLOOP.

  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                0611SUBSCREEN_BOTTOM' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1702SUBSCREEN_ICONBAR' ) TO lt_bdc.

* 保存 =SICH_T（与 SHDB 一致）
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=SICH_T' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1602SUBSCREEN_HEADER' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-BLDAT' fval = lv_date ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1202SUBSCREEN_BODY' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-LFDAT_LA' fval = lv_date ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-LFUHR_LA' fval = '00:00' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'RV50A-WAUHR_IST_LA' fval = '00:00' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                0611SUBSCREEN_BOTTOM' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_SUBSCR'
                        fval = 'SAPMV50A                                1702SUBSCREEN_ICONBAR' ) TO lt_bdc.

  CALL TRANSACTION 'VL32N' USING lt_bdc
                          MODE lv_mode
                          UPDATE lv_update
                          MESSAGES INTO lt_bdcmsg.

  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    cv_err = 'X'.
    cv_message = |{ cv_message }{ lv_msgtxt }|.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_BDC_UPDATE_HSDAT
*&---------------------------------------------------------------------*
*& 通过 BDC (VL32N) 更新内向交货单行项目生产日期 LIPS-HSDAT
*&---------------------------------------------------------------------*
FORM frm_bdc_update_hsdat USING    uv_vbeln    TYPE vbeln_vl
                                   uv_charg    TYPE charg_d
                                   uv_lichn    TYPE lichn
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

* BDC 结果检查：日期屏报供应商批次不当失败
  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    IF lv_msgtxt CS '供应商批次'.
      CONTINUE.
    ENDIF.
    cv_err = 'X'.
    cv_message = |{ cv_message }{ lv_msgtxt }|.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& FORM FRM_BDC_POST_GR
*&---------------------------------------------------------------------*
*& >>> [NEW] VL32N 过账收货（WABU_T），与手工点按钮相同；仅当 WS_DELIVERY_UPDATE 未出凭证时调用
*&---------------------------------------------------------------------*
FORM frm_bdc_post_gr USING    uv_vbeln   TYPE vbeln_vl
                     CHANGING cv_mblnr   TYPE mblnr
                              cv_mjahr   TYPE mjahr
                              cv_zeile   TYPE zeile
                              cv_message TYPE char200.

  DATA: lt_bdc    TYPE TABLE OF bdcdata,
        lt_bdcmsg TYPE TABLE OF bdcmsgcoll,
        ls_bdcmsg TYPE bdcmsgcoll,
        lt_ekbe   TYPE STANDARD TABLE OF ekbe,
        ls_ekbe   TYPE ekbe,
        lv_msgtxt TYPE char220,
        lv_mode   TYPE ctu_mode,
        lv_update TYPE ctu_update.

  IF uv_vbeln IS INITIAL.
    RETURN.
  ENDIF.

  lv_mode   = 'N'.
  lv_update = 'S'.

* 初始屏：输入交货单回车
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = 'LIKP-VBELN' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=ENT2' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-VBELN' fval = uv_vbeln ) TO lt_bdc.

* 概览屏：过账收货（与手工按钮同一 OKCODE）
  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=WABU_T' ) TO lt_bdc.

  CALL TRANSACTION 'VL32N' USING lt_bdc
                          MODE lv_mode
                          UPDATE lv_update
                          MESSAGES INTO lt_bdcmsg.

  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    cv_message = |{ cv_message }{ lv_msgtxt };|.
  ENDLOOP.

  WAIT UP TO 2 SECONDS.

  SELECT *
    FROM ekbe
    INTO TABLE lt_ekbe
   WHERE ( bwart = 'Z07' OR bwart = '101' )
     AND vbeln_st = uv_vbeln.
  SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING.
  READ TABLE lt_ekbe INTO ls_ekbe INDEX 1.
  IF sy-subrc = 0.
    cv_mblnr = ls_ekbe-belnr.
    cv_mjahr = ls_ekbe-gjahr.
    cv_zeile = ls_ekbe-buzei.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_is_loose
*&---------------------------------------------------------------------*
*& 散件：有值且无'/'，或'/'后第一位不是 P（K0801/L001、K0801/Z001）
*& 大部件：'/'后第一位是 P（K-0801/P001）
*&---------------------------------------------------------------------*
FORM frm_lp_is_loose USING    pv_pspid TYPE zcnmmt0060-pspid_s
                     CHANGING cv_lp    TYPE xfeld.

  DATA:
    lv_off TYPE i,
    lv_len TYPE i,
    lv_c   TYPE c LENGTH 1.

  CLEAR cv_lp.
  IF pv_pspid IS INITIAL.
    RETURN.
  ENDIF.

  FIND FIRST OCCURRENCE OF '/' IN pv_pspid MATCH OFFSET lv_off.
  IF sy-subrc <> 0.
    cv_lp = 'X'.
    RETURN.
  ENDIF.

  lv_len = strlen( pv_pspid ).
  lv_off = lv_off + 1.
  IF lv_off >= lv_len.
    RETURN.
  ENDIF.

  lv_c = pv_pspid+lv_off(1).
  TRANSLATE lv_c TO UPPER CASE.
  IF lv_c <> 'P'.
    cv_lp = 'X'.
  ENDIF.

ENDFORM.
