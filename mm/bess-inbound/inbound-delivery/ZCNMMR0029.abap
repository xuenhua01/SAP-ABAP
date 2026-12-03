*&---------------------------------------------------------------------*
*& Report ZCNMMR0029
*&---------------------------------------------------------------------*
*& 大部件原逻辑：GN_DELIVERY_CREATE 创建整单，VL32N 写 HSDAT，VL32N WABU_T 收货。
*& NAME:ZCNMMR0029-GN-DELIVERY-WABU
*& 散件单独在 FRM_LP_PROCESS_PO：建单后 FRM_BDC_SET_BATCH 维护批次，再走同一套 HSDAT / WABU_T。
*& NAME:ZCNMMR0029-BATCH-BDC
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
  lt_request  TYPE TABLE OF bapideliciousrequest,
  ls_request  TYPE bapideliciousrequest,
  lt_created  TYPE TABLE OF bapideliciouscreateditems,
  ls_created  TYPE bapideliciouscreateditems,
  lt_serial   TYPE TABLE OF bapiobdlvitmserno,
  ls_serial   TYPE bapiobdlvitmserno,
  lt_return   TYPE TABLE OF bapiret2,
  ls_return   TYPE bapiret2,
  lv_vbeln    TYPE vbeln_vl,
  lt_gn_sernr TYPE v50s_sern_t.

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

START-OF-SELECTION.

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

DATA: lt_po TYPE STANDARD TABLE OF ebeln.
LOOP AT gt_ekpo INTO DATA(ls_hdr).
  COLLECT ls_hdr-ebeln INTO lt_po.
ENDLOOP.
SORT lt_po.

* 散件采购订单整单拿开。下面的 LOOP 只处理大部件，创建和收货与生产机一致。
DATA: lt_po_lp TYPE STANDARD TABLE OF ebeln,
      lv_po_lp TYPE xfeld.
PERFORM frm_lp_load_pkg.
LOOP AT lt_po INTO DATA(lv_po_sep).
  CLEAR lv_po_lp.
  PERFORM frm_lp_po_any USING lv_po_sep CHANGING lv_po_lp.
  IF lv_po_lp = 'X'.
    APPEND lv_po_sep TO lt_po_lp.
  ENDIF.
ENDLOOP.
LOOP AT lt_po_lp INTO lv_po_sep.
  DELETE lt_po WHERE table_line = lv_po_sep.
  PERFORM frm_lp_process_po USING lv_po_sep.
ENDLOOP.
IF lt_po_lp IS NOT INITIAL.
  PERFORM frm_lp_upd_0060.
ENDIF.

LOOP AT lt_po INTO DATA(lv_po).
  CLEAR: lt_komdlgn, ls_komdlgn, lt_gn_sernr, gs_zcnmmt0061, gs_alv,
         lt_vbfs, lt_vbls, lt_lips, lt_spe_vbfs,
         lt_vbpok, lt_prott, ls_vbkok, ls_vbsk,
         lv_vbeln_ibd, lv_message, lv_mblnr, lv_mjahr, lv_zeile.
  gs_zcnmmt0061-ebeln  = lv_po.
  gs_zcnmmt0061-zdatum = lv_zdatum.
  gs_zcnmmt0061-zuzeit = lv_zuzeit.
  gs_zcnmmt0061-zuname = lv_zuname.
  gs_alv-ebeln         = lv_po.

  LOOP AT gt_ekpo INTO DATA(ls_item) WHERE ebeln = lv_po.
    CLEAR ls_komdlgn.
    ls_komdlgn-mandt = sy-mandt.
    ls_komdlgn-vgtyp = 'V'.
    ls_komdlgn-lfart = 'ZP01'.          "内向交货单类型
    ls_komdlgn-lfdat = sy-datum.        "交货日期
    ls_komdlgn-wadat = sy-datum.        "交货日期
    ls_komdlgn-kzazu = 'X'.             "合并交货单
    ls_komdlgn-rfbel = ls_item-ebeln.   "参考凭证 = PO号
    ls_komdlgn-rfpos = ls_item-ebelp.   "参考凭证项目 = PO行
    ls_komdlgn-vgbel = ls_item-ebeln.
    ls_komdlgn-vgpos = ls_item-ebelp.
    ls_komdlgn-lifex = ls_item-ebeln.
    ls_komdlgn-matnr = ls_item-matnr.
    ls_komdlgn-werks = ls_item-werks.
    ls_komdlgn-lgort = ls_item-lgort.
    ls_komdlgn-lfimg = ls_item-menge.   "交货数量(PO单位)
    ls_komdlgn-vrkme = ls_item-meins.   "单位
    ls_komdlgn-meins = ls_item-meins.   "单位
    ls_komdlgn-lifnr = ls_item-lifnr.
    APPEND ls_komdlgn TO lt_komdlgn.
  ENDLOOP.

  LOOP AT gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060) WHERE ebeln = lv_po.
    LOOP AT gt_zcnmmt0060_i INTO DATA(ls_zcnmmt0060_i)
      WHERE vbeln = ls_zcnmmt0060-vbeln
        AND posnr = ls_zcnmmt0060-posnr.
      APPEND INITIAL LINE TO lt_gn_sernr ASSIGNING FIELD-SYMBOL(<fs_sernr>).
      <fs_sernr>-sernr = ls_zcnmmt0060_i-sernr.
      <fs_sernr>-rfbel = ls_zcnmmt0060-ebeln.   "PO号
      <fs_sernr>-rfpos = ls_zcnmmt0060-posnr.   "PO行
    ENDLOOP.
  ENDLOOP.

  IF lt_komdlgn IS NOT INITIAL.

    ls_vbsk-ernam = sy-uname.
    ls_vbsk-erdat = sy-datum.
    ls_vbsk-uzeit = sy-uzeit.
    CALL FUNCTION 'GN_DELIVERY_CREATE'
      EXPORTING
        vbsk_i        = ls_vbsk
        no_commit     = 'X'
        if_synchron   = ' '
        if_no_deque   = 'X'
        if_check_uom  = 'B'
      IMPORTING
        vbsk_e        = ls_vbsk
      TABLES
        xkomdlgn      = lt_komdlgn
        xvbfs         = lt_vbfs
        xvbls         = lt_vbls
        xxlips        = lt_lips
        it_gn_sernr   = lt_gn_sernr
      EXCEPTIONS
        error_message = 1
        OTHERS        = 2.

    DATA(lv_subrc) = sy-subrc.
    DATA lv_err TYPE char1.
    CLEAR lv_err.

*   失败判定：调用异常 或 无交货单创建(ls_vbsk-vbnum=0)，取 xvbfs 中的 A/E/X 消息
    IF lv_subrc <> 0 OR ls_vbsk-vbnum IS INITIAL.
      lv_err = 'X'.
      LOOP AT lt_vbfs INTO DATA(ls_vbfs) WHERE msgty CA 'AEX'.
        MESSAGE ID ls_vbfs-msgid TYPE 'S' NUMBER ls_vbfs-msgno
        INTO DATA(lv_msg)
        WITH ls_vbfs-msgv1 ls_vbfs-msgv2 ls_vbfs-msgv3 ls_vbfs-msgv4.
        lv_message = |{ lv_message }/{ lv_msg }|.
      ENDLOOP.
    ENDIF.

    IF lv_err IS NOT INITIAL.
      ROLLBACK WORK.

      gs_zcnmmt0061-message = lv_message.
      APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.

      gs_alv-message = lv_message.
      APPEND gs_alv TO gt_alv.
    ELSE.

      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING
          wait = 'X'.

      READ TABLE lt_vbls INTO DATA(ls_vbls) INDEX 1 .
      IF sy-subrc = 0 .
        lv_vbeln_ibd = ls_vbls-vbeln_lif.
      ENDIF.

      gs_zcnmmt0061-vbeln = lv_vbeln_ibd.
      gs_alv-vbeln        = lv_vbeln_ibd.

      " 1) 先 BDC 更新行项目生产日期(LIPS-HSDAT)
      DATA: lv_bdc_err TYPE char1.
      CLEAR: lv_bdc_err, lv_message.

      PERFORM frm_bdc_update_hsdat USING lv_vbeln_ibd
                                 CHANGING lv_bdc_err
                                          lv_message.

      " 2) HSDAT 更新成功后，再 BDC 运行 VL32N 收货过账(WABU_T = 全部过账)
      IF lv_bdc_err IS INITIAL.
        CLEAR lv_message.
        PERFORM frm_bdc_post_gr USING lv_vbeln_ibd
                              CHANGING lv_bdc_err
                                       lv_message.
      ENDIF.

      IF lv_bdc_err IS NOT INITIAL.          " 过账失败
        gs_zcnmmt0061-message = lv_message.
        APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.

        gs_alv-message = lv_message.
        APPEND gs_alv TO gt_alv.

      ELSE.                                  " 过账成功：回读物料凭证(EKBE)
        CLEAR: lv_mblnr, lv_mjahr, lv_zeile.

        SELECT *
          FROM ekbe
          INTO TABLE @DATA(lt_ekbe)
          WHERE ( bwart = 'Z07' OR bwart = '101' )
            AND vbeln_st = @lv_vbeln_ibd.

        SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING.
        READ TABLE lt_ekbe INTO DATA(ls_ekbe) INDEX 1.
        IF sy-subrc = 0.
          lv_mblnr = ls_ekbe-belnr.
          lv_mjahr = ls_ekbe-gjahr.
          lv_zeile = ls_ekbe-buzei.
        ENDIF.

        gs_zcnmmt0061-mblnr = lv_mblnr.
        gs_zcnmmt0061-mjahr = lv_mjahr.
        gs_zcnmmt0061-zeile = lv_zeile.
        APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.

        gs_alv-mblnr = lv_mblnr.
        gs_alv-mjahr = lv_mjahr.
        APPEND gs_alv TO gt_alv.

      ENDIF.

    ENDIF.

  ENDIF.
ENDLOOP.

IF gt_zcnmmt0061 IS NOT INITIAL.
  MODIFY zcnmmt0061 FROM TABLE gt_zcnmmt0061.
  COMMIT WORK AND WAIT.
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
*& FORM FRM_LP_UPD_0060
*&---------------------------------------------------------------------*
*& >>> [NEW] 按 0061 结果回写散件 0060：无物料凭证 = E，有凭证 = S
*&---------------------------------------------------------------------*
FORM frm_lp_upd_0060.

  DATA:
    lv_matnr TYPE matnr,
    lv_pomt  TYPE matnr,
    lv_chg   TYPE xfeld,
    lv_is_lp TYPE xfeld,
    lv_submi TYPE ekko-submi,
    lv_pkg   TYPE matnr.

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
    LOOP AT gt_zcnmmt0061 INTO DATA(ls_61).
      IF <fs_60>-ebeln IS NOT INITIAL AND ls_61-ebeln <> <fs_60>-ebeln.
        CONTINUE.
      ENDIF.
      IF <fs_60>-ebeln IS INITIAL.
        CLEAR: lv_submi, lv_pkg.
        SELECT SINGLE submi
          FROM ekko
          INTO lv_submi
         WHERE ebeln = ls_61-ebeln.
        lv_pkg = lv_submi.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input  = lv_pkg
          IMPORTING
            output = lv_pkg
          EXCEPTIONS
            OTHERS = 2.
        IF <fs_60>-zmatnr_pkg IS NOT INITIAL
       AND lv_pkg <> <fs_60>-zmatnr_pkg.
          CONTINUE.
        ENDIF.
      ENDIF.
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
*& FORM FRM_BDC_POST_GR
*&---------------------------------------------------------------------*
*& 通过 BDC (VL32N) 对内向交货单执行收货过账 (WABU_T = 全部过账)
*& NAME:ZCNMMR0029-GN-DELIVERY-WABU
*&---------------------------------------------------------------------*
FORM frm_bdc_post_gr USING    uv_vbeln   TYPE vbeln_vl
                     CHANGING cv_err     TYPE char1
                              cv_message TYPE char200.

  DATA: lt_bdc    TYPE TABLE OF bdcdata,
        lt_bdcmsg TYPE TABLE OF bdcmsgcoll,
        ls_bdcmsg TYPE bdcmsgcoll,
        lv_msgtxt TYPE char220,
        lv_mode   TYPE ctu_mode,
        lv_update TYPE ctu_update.

* BDC 执行模式: N=后台静默; 更新方式: S=同步更新
  lv_mode   = 'N'.
  lv_update = 'S'.

  CLEAR cv_err.
  REFRESH: lt_bdc, lt_bdcmsg.

  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-VBELN' fval = uv_vbeln ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=WABU_T' ) TO lt_bdc.

  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '/EBACK_T' ) TO lt_bdc.

  CALL TRANSACTION 'VL32N' USING lt_bdc
                          MODE lv_mode
                          UPDATE lv_update
                          MESSAGES INTO lt_bdcmsg.

  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    cv_err = 'X'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    cv_message = |{ cv_message }{ lv_msgtxt };|.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& FORM FRM_BDC_UPDATE_HSDAT
*&---------------------------------------------------------------------*
*& 通过 BDC (VL32N) 逐行进入明细维护生产日期(LIPS-HSDAT)，整单一次会话保存
*& 依据 SHDB 录屏：4104/=ENT2 进单 → 1000/=IDET_T 定位行 → 3000/=T\02 → 3000//00 改 HSDAT → 3000/=BACK_T 返回 → 1000/=SICH_T 保存
*& NAME:ZCNMMR0029-GN-DELIVERY-WABU
*&---------------------------------------------------------------------*
FORM frm_bdc_update_hsdat USING    uv_vbeln   TYPE vbeln_vl
                          CHANGING cv_err     TYPE char1
                                   cv_message TYPE char200.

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

* 取该交货单的全部行项目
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

* BDC 结果检查：A/E 视为失败
  LOOP AT lt_bdcmsg INTO ls_bdcmsg WHERE msgtyp CA 'AE'.
    cv_err = 'X'.
    MESSAGE ID ls_bdcmsg-msgid TYPE 'S' NUMBER ls_bdcmsg-msgnr
            WITH ls_bdcmsg-msgv1 ls_bdcmsg-msgv2
                 ls_bdcmsg-msgv3 ls_bdcmsg-msgv4
            INTO lv_msgtxt.
    cv_message = |{ cv_message }{ lv_msgtxt };|.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& FORM FRM_LP_LOAD_PKG
*&---------------------------------------------------------------------*
*& 散件 0060 往往没有采购订单：按 ZMATNR_PKG = EKKO-SUBMI 补进行
*& 只给散件用。大部件原查询仍是 EBELN IN S_EBELN。
*&---------------------------------------------------------------------*
FORM frm_lp_load_pkg.

  DATA: lv_pkg_60   TYPE zcnmmt0060-zmatnr_pkg,
        lt_0060_pkg TYPE STANDARD TABLE OF zcnmmt0060,
        ls_0060_pkg TYPE zcnmmt0060,
        lt_60_new   TYPE STANDARD TABLE OF zcnmmt0060,
        lt_60_i     TYPE STANDARD TABLE OF zcnmmt0060_i.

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
        APPEND ls_0060_pkg TO lt_60_new.
      ENDIF.
    ENDLOOP.
  ENDLOOP.

  IF lt_60_new IS INITIAL.
    RETURN.
  ENDIF.
  SELECT *
    FROM zcnmmt0060_i
    INTO TABLE lt_60_i
     FOR ALL ENTRIES IN lt_60_new
   WHERE vbeln = lt_60_new-vbeln
     AND posnr = lt_60_new-posnr.
  LOOP AT lt_60_i INTO DATA(ls_60_i).
    READ TABLE gt_zcnmmt0060_i TRANSPORTING NO FIELDS
      WITH KEY vbeln = ls_60_i-vbeln
               posnr = ls_60_i-posnr
               line  = ls_60_i-line.
    IF sy-subrc <> 0.
      APPEND ls_60_i TO gt_zcnmmt0060_i.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& FORM FRM_LP_PO_ANY
*&---------------------------------------------------------------------*
*& 采购订单上只要有一行散件，整单改走 FRM_LP_PROCESS_PO
*&---------------------------------------------------------------------*
FORM frm_lp_po_any USING    pv_ebeln TYPE ebeln
                   CHANGING cv_lp    TYPE xfeld.

  CLEAR cv_lp.
  LOOP AT gt_ekpo INTO DATA(ls_ekpo) WHERE ebeln = pv_ebeln.
    PERFORM frm_lp_po_is_loose USING ls_ekpo-ebeln ls_ekpo-matnr
                              CHANGING cv_lp.
    IF cv_lp = 'X'.
      RETURN.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& FORM FRM_LP_PROCESS_PO
*&---------------------------------------------------------------------*
*& 散件：每个采购订单行单独建内向交货。
*& 顺序：GN_DELIVERY_CREATE → 维护批次 BDC → HSDAT → WABU_T 收货。
*& NAME:ZCNMMR0029-BATCH-BDC
*&---------------------------------------------------------------------*
FORM frm_lp_process_po USING pv_ebeln TYPE ebeln.

  DATA: ls_vbsk_l    TYPE vbsk,
        lt_kom_l     TYPE TABLE OF komdlgn,
        ls_kom_l     TYPE komdlgn,
        lt_vbfs_l    TYPE TABLE OF vbfs,
        lt_vbls_l    TYPE TABLE OF vbls,
        lt_lips_l    TYPE TABLE OF lips,
        lt_ser_l     TYPE v50s_sern_t,
        lv_ibd       TYPE vbeln_vl,
        lv_msg_l     TYPE char200,
        lv_err_l     TYPE char1,
        lv_subrc_l   TYPE sy-subrc,
        lv_bdc_err   TYPE char1,
        lv_line_lp   TYPE xfeld,
        lv_charg     TYPE charg_d,
        lv_lichn     TYPE lichn,
        lv_mblnr_l   TYPE mblnr,
        lv_mjahr_l   TYPE mjahr,
        lv_zeile_l   TYPE zeile,
        lv_mat       TYPE matnr,
        lv_m60       TYPE matnr,
        lv_is_lp     TYPE xfeld,
        lv_pkg_po    TYPE matnr,
        lv_submi     TYPE ekko-submi,
        lt_ekbe      TYPE STANDARD TABLE OF ekbe,
        ls_ekbe      TYPE ekbe.

  LOOP AT gt_ekpo INTO DATA(ls_item) WHERE ebeln = pv_ebeln.
    CLEAR: lv_line_lp, lt_kom_l, ls_kom_l, lt_ser_l, lt_vbfs_l, lt_vbls_l,
           lt_lips_l, ls_vbsk_l, lv_ibd, lv_msg_l, lv_err_l, lv_bdc_err,
           lv_charg, lv_lichn, lv_mblnr_l, lv_mjahr_l, lv_zeile_l,
           gs_zcnmmt0061, gs_alv.

    PERFORM frm_lp_po_is_loose USING ls_item-ebeln ls_item-matnr
                              CHANGING lv_line_lp.

    gs_zcnmmt0061-ebeln  = pv_ebeln.
    gs_zcnmmt0061-ebelp  = ls_item-ebelp.
    gs_zcnmmt0061-zdatum = lv_zdatum.
    gs_zcnmmt0061-zuzeit = lv_zuzeit.
    gs_zcnmmt0061-zuname = lv_zuname.
    gs_alv-ebeln         = pv_ebeln.

    CLEAR ls_kom_l.
    ls_kom_l-mandt = sy-mandt.
    ls_kom_l-vgtyp = 'V'.
    ls_kom_l-lfart = 'ZP01'.
    ls_kom_l-lfdat = sy-datum.
    ls_kom_l-wadat = sy-datum.
    ls_kom_l-kzazu = 'X'.
    ls_kom_l-rfbel = ls_item-ebeln.
    ls_kom_l-rfpos = ls_item-ebelp.
    ls_kom_l-vgbel = ls_item-ebeln.
    ls_kom_l-vgpos = ls_item-ebelp.
    ls_kom_l-lifex = ls_item-ebeln.
    ls_kom_l-matnr = ls_item-matnr.
    ls_kom_l-werks = ls_item-werks.
    ls_kom_l-lgort = ls_item-lgort.
    ls_kom_l-lfimg = ls_item-menge.
    ls_kom_l-vrkme = ls_item-meins.
    ls_kom_l-meins = ls_item-meins.
    ls_kom_l-lifnr = ls_item-lifnr.
    APPEND ls_kom_l TO lt_kom_l.

    lv_mat = ls_item-matnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_mat
      IMPORTING
        output = lv_mat
      EXCEPTIONS
        OTHERS = 2.
    CLEAR: lv_submi, lv_pkg_po.
    SELECT SINGLE submi
      FROM ekko
      INTO lv_submi
     WHERE ebeln = ls_item-ebeln.
    lv_pkg_po = lv_submi.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = lv_pkg_po
      IMPORTING
        output = lv_pkg_po
      EXCEPTIONS
        OTHERS = 2.

    LOOP AT gt_zcnmmt0060 INTO DATA(ls_60)
      WHERE ebeln = pv_ebeln
         OR ebeln IS INITIAL.
      CHECK lv_line_lp = 'X'.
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
      LOOP AT gt_zcnmmt0060_i INTO DATA(ls_60_i)
        WHERE vbeln = ls_60-vbeln
          AND posnr = ls_60-posnr.
        APPEND INITIAL LINE TO lt_ser_l ASSIGNING FIELD-SYMBOL(<fs_ser>).
        <fs_ser>-sernr = ls_60_i-sernr.
        <fs_ser>-rfbel = ls_item-ebeln.
        <fs_ser>-rfpos = ls_item-ebelp.
      ENDLOOP.
    ENDLOOP.

    ls_vbsk_l-ernam = sy-uname.
    ls_vbsk_l-erdat = sy-datum.
    ls_vbsk_l-uzeit = sy-uzeit.
    CALL FUNCTION 'GN_DELIVERY_CREATE'
      EXPORTING
        vbsk_i        = ls_vbsk_l
        no_commit     = 'X'
        if_synchron   = ' '
        if_no_deque   = 'X'
        if_check_uom  = 'B'
      IMPORTING
        vbsk_e        = ls_vbsk_l
      TABLES
        xkomdlgn      = lt_kom_l
        xvbfs         = lt_vbfs_l
        xvbls         = lt_vbls_l
        xxlips        = lt_lips_l
        it_gn_sernr   = lt_ser_l
      EXCEPTIONS
        error_message = 1
        OTHERS        = 2.

    lv_subrc_l = sy-subrc.
    IF lv_subrc_l <> 0 OR ls_vbsk_l-vbnum IS INITIAL.
      lv_err_l = 'X'.
      LOOP AT lt_vbfs_l INTO DATA(ls_vbfs) WHERE msgty CA 'AEX'.
        MESSAGE ID ls_vbfs-msgid TYPE 'S' NUMBER ls_vbfs-msgno
          INTO DATA(lv_msg)
          WITH ls_vbfs-msgv1 ls_vbfs-msgv2 ls_vbfs-msgv3 ls_vbfs-msgv4.
        lv_msg_l = |{ lv_msg_l }/{ lv_msg }|.
      ENDLOOP.
    ENDIF.

    IF lv_err_l = 'X'.
      ROLLBACK WORK.
      gs_zcnmmt0061-message = lv_msg_l.
      APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
      gs_alv-message = lv_msg_l.
      APPEND gs_alv TO gt_alv.
      CONTINUE.
    ENDIF.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.

    READ TABLE lt_vbls_l INTO DATA(ls_vbls) INDEX 1.
    IF sy-subrc = 0.
      lv_ibd = ls_vbls-vbeln_lif.
    ENDIF.
    gs_zcnmmt0061-vbeln = lv_ibd.
    gs_alv-vbeln        = lv_ibd.

*   散件才写批次。大部件不进这个 FORM。
    IF lv_line_lp = 'X'.
      CLEAR lv_msg_l.
      PERFORM frm_lp_set_batch USING lv_ibd
                                     ls_item-ebeln
                                     ls_item-matnr
                            CHANGING lv_charg
                                     lv_lichn
                                     lv_bdc_err
                                     lv_msg_l.
      IF lv_bdc_err = 'X'.
        gs_zcnmmt0061-message = lv_msg_l.
        APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
        gs_alv-message = lv_msg_l.
        APPEND gs_alv TO gt_alv.
        CONTINUE.
      ENDIF.
    ENDIF.

    CLEAR: lv_bdc_err, lv_msg_l.
    PERFORM frm_bdc_update_hsdat USING lv_ibd
                              CHANGING lv_bdc_err
                                       lv_msg_l.
    IF lv_bdc_err = 'X' AND lv_msg_l CS '供应商批次'.
      CLEAR: lv_bdc_err, lv_msg_l.
    ENDIF.

    IF lv_bdc_err IS INITIAL.
      CLEAR lv_msg_l.
      PERFORM frm_bdc_post_gr USING lv_ibd
                           CHANGING lv_bdc_err
                                    lv_msg_l.
    ENDIF.

    IF lv_bdc_err = 'X'.
      gs_zcnmmt0061-message = lv_msg_l.
      APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
      gs_alv-message = lv_msg_l.
      APPEND gs_alv TO gt_alv.
      CONTINUE.
    ENDIF.

    REFRESH lt_ekbe.
    CLEAR ls_ekbe.
    SELECT *
      FROM ekbe
      INTO TABLE lt_ekbe
      WHERE ( bwart = 'Z07' OR bwart = '101' )
        AND vbeln_st = lv_ibd.
    SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING.
    READ TABLE lt_ekbe INTO ls_ekbe INDEX 1.
    IF sy-subrc = 0.
      lv_mblnr_l = ls_ekbe-belnr.
      lv_mjahr_l = ls_ekbe-gjahr.
      lv_zeile_l = ls_ekbe-buzei.
    ENDIF.
    gs_zcnmmt0061-mblnr = lv_mblnr_l.
    gs_zcnmmt0061-mjahr = lv_mjahr_l.
    gs_zcnmmt0061-zeile = lv_zeile_l.
    APPEND gs_zcnmmt0061 TO gt_zcnmmt0061.
    gs_alv-mblnr = lv_mblnr_l.
    gs_alv-mjahr = lv_mjahr_l.
    APPEND gs_alv TO gt_alv.
  ENDLOOP.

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
