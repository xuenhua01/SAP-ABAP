*&---------------------------------------------------------------------*
*& Include          ZCNMMR0028_F02
*& 收货重处理开关：ZCNMMCP01 SELE_FUNC=ZMM0620 SELE_KEY=GR_RETRY VALUE1=X
*& 不配也走重处理；配了但 VALUE1 不是 X 则仍调 029。
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form frm_lp_handoff
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_SEL
*&---------------------------------------------------------------------*
FORM frm_lp_handoff CHANGING ct_sel LIKE gt_alv.

  DATA:
    lt_lp   TYPE STANDARD TABLE OF typ_alv,
    lt_0060 TYPE STANDARD TABLE OF zcnmmt0060,
    ls_0060 TYPE zcnmmt0060.

* >>> [NEW] 散件 = /后第一位不是P（K0801/L001、K0801/Z001）；大部件 = /P（K-0801/P001）
  DATA lv_is_lp TYPE xfeld.
  lt_lp = ct_sel.
  DELETE lt_lp WHERE pspid_s IS INITIAL.
  LOOP AT lt_lp INTO DATA(ls_chk).
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_chk-pspid_s CHANGING lv_is_lp.
    IF lv_is_lp IS INITIAL.
      DELETE lt_lp.
    ENDIF.
  ENDLOOP.
  CHECK lt_lp IS NOT INITIAL.

  LOOP AT lt_lp INTO DATA(ls_lp).
    READ TABLE gt_zcnmmt0060 INTO ls_0060
      WITH KEY vbeln = ls_lp-vbeln
               posnr = ls_lp-posnr.
    IF sy-subrc = 0.
      APPEND ls_0060 TO lt_0060.
      DELETE ct_sel WHERE vbeln = ls_lp-vbeln
                      AND posnr = ls_lp-posnr.
    ENDIF.
  ENDLOOP.

  CHECK lt_0060 IS NOT INITIAL.
  PERFORM frm_lp_process USING lt_0060.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_process
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PT_LP
*&---------------------------------------------------------------------*
FORM frm_lp_process USING pt_lp LIKE gt_zcnmmt0060.

  DATA:
    lt_new  TYPE STANDARD TABLE OF zcnmmt0060,
    lt_ok   TYPE STANDARD TABLE OF zcnmmt0060,
    lt_one  TYPE STANDARD TABLE OF zcnmmt0060,
    lt_save TYPE STANDARD TABLE OF zcnmmt0060,
    lt_po   TYPE STANDARD TABLE OF ebeln,
    lt_pkg  TYPE STANDARD TABLE OF zcnmmt0060-zmatnr_pkg,
    ls_new  TYPE zcnmmt0060,
    lv_ok   TYPE xfeld,
    lv_po   TYPE ebeln,
    lv_ibd  TYPE zcnmmt0061-vbeln,
    lv_mode TYPE char1,
    lv_is_lp TYPE xfeld.

  LOOP AT pt_lp INTO DATA(ls_0060)
    WHERE ( status = space OR status = 'E' OR status = '1'
         OR status = '2' OR status = 'W' ).
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_0060-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    APPEND ls_0060 TO lt_new.
  ENDLOOP.

* >>> [NEW] 正式处理前：按 PSPID_S 取散件包号写入 ZMATNR_PKG 并回写 0060
  PERFORM frm_lp_upd_pkg_mat CHANGING lt_new lt_save.

  LOOP AT lt_new INTO ls_new.
    CHECK ls_new-zmatnr_pkg IS NOT INITIAL.
    APPEND ls_new-zmatnr_pkg TO lt_pkg.
  ENDLOOP.
  SORT lt_pkg.
  DELETE ADJACENT DUPLICATES FROM lt_pkg.

  LOOP AT lt_pkg INTO DATA(lv_pkg).
    CLEAR: lt_one, lv_ok.
    LOOP AT lt_new INTO ls_new WHERE zmatnr_pkg = lv_pkg.
      APPEND ls_new TO lt_one.
    ENDLOOP.
    PERFORM frm_lp_pkg_check CHANGING lt_one lv_ok.
    LOOP AT lt_one INTO ls_new.
      IF ls_new-status = 'E'.
        APPEND ls_new TO lt_save.
      ELSEIF lv_ok = 'X'.
        APPEND ls_new TO lt_ok.
      ENDIF.
    ENDLOOP.
  ENDLOOP.

  LOOP AT lt_ok INTO ls_new.
    APPEND ls_new-ebeln TO lt_po.
  ENDLOOP.
  SORT lt_po.
  DELETE ADJACENT DUPLICATES FROM lt_po.

  LOOP AT lt_po INTO lv_po.
    CLEAR: lt_one, lv_ibd, lv_mode.
    LOOP AT lt_ok INTO ls_new WHERE ebeln = lv_po.
      APPEND ls_new TO lt_one.
    ENDLOOP.
    PERFORM frm_lp_need_gr USING lv_po CHANGING lv_ibd lv_mode.
    CASE lv_mode.
      WHEN 'G'.
        PERFORM frm_lp_gr_only USING lv_po lv_ibd CHANGING lt_one.
      WHEN 'S'.
        LOOP AT lt_one ASSIGNING FIELD-SYMBOL(<fs_done>).
          <fs_done>-ebeln = lv_po.
          IF <fs_done>-status <> 'W'.
            <fs_done>-status = 'S'.
            CLEAR <fs_done>-message.
          ENDIF.
        ENDLOOP.
      WHEN OTHERS.
        PERFORM frm_lp_submit_one USING lv_po CHANGING lt_one.
    ENDCASE.
    APPEND LINES OF lt_one TO lt_save.
  ENDLOOP.

  LOOP AT lt_save ASSIGNING FIELD-SYMBOL(<fs_sv>).
    <fs_sv>-zdatum = sy-datum.
    <fs_sv>-zuzeit = sy-uzeit.
    <fs_sv>-zuname = sy-uname.
    READ TABLE gt_zcnmmt0060 ASSIGNING FIELD-SYMBOL(<fs_0060>)
      WITH KEY vbeln = <fs_sv>-vbeln
               posnr = <fs_sv>-posnr.
    IF sy-subrc = 0.
      <fs_0060> = <fs_sv>.
    ENDIF.
    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<fs_alv_lp>)
      WHERE vbeln = <fs_sv>-vbeln
        AND posnr = <fs_sv>-posnr.
      <fs_alv_lp>-ebeln   = <fs_sv>-ebeln.
      <fs_alv_lp>-status  = <fs_sv>-status.
      <fs_alv_lp>-message = <fs_sv>-message.
    ENDLOOP.
  ENDLOOP.

  IF lt_save IS NOT INITIAL.
    MODIFY zcnmmt0060 FROM TABLE lt_save.
  ENDIF.

  CLEAR gt_lp_warn.
  LOOP AT lt_save INTO ls_new WHERE status = 'W'.
    APPEND ls_new TO gt_lp_warn.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_pkg_check
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_DN
*&      <-- CV_OK
*&---------------------------------------------------------------------*
FORM frm_lp_pkg_check CHANGING ct_dn LIKE gt_zcnmmt0060
                               cv_ok TYPE xfeld.

  TYPES: BEGIN OF ty_qty,
           matnr TYPE matnr,
           qty   TYPE menge_d,
         END OF ty_qty,
         BEGIN OF ty_gr,
           ebeln TYPE ebeln,
           ebelp TYPE ebelp,
           menge TYPE menge_d,
           wemng TYPE menge_d,
         END OF ty_gr.

  DATA:
    ls_first    TYPE zcnmmt0060,
    ls_line     TYPE zcnmmt0060,
    ls_qty      TYPE ty_qty,
    ls_poq      TYPE ty_qty,
    lt_dn_q     TYPE STANDARD TABLE OF ty_qty,
    lt_po_q     TYPE STANDARD TABLE OF ty_qty,
    lt_ekpo     TYPE STANDARD TABLE OF ekpo,
    ls_ekpo     TYPE ekpo,
    lt_eket     TYPE STANDARD TABLE OF ty_gr,
    lt_eket_raw TYPE STANDARD TABLE OF ty_gr,
    ls_eket     TYPE ty_gr,
    lv_po       TYPE ebeln,
    lv_msg      TYPE char200,
    lv_matnr    TYPE matnr,
    lv_open     TYPE xfeld,
    lv_inpo     TYPE xfeld,
    lv_fail     TYPE xfeld,
    lv_warn     TYPE xfeld,
    lv_unit     TYPE xfeld,
    lv_dnmei    TYPE meins,
    lv_pomei    TYPE meins,
    lv_ekmt     TYPE matnr.

  FIELD-SYMBOLS:
    <fs_e> TYPE zcnmmt0060.

  CLEAR cv_ok.
  READ TABLE ct_dn INTO ls_first INDEX 1.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.

* >>> [NEW] 用已回写的 ZMATNR_PKG（处理前已更新）；空则报错
  DATA lv_pkg_mat TYPE matnr.
  lv_pkg_mat = ls_first-zmatnr_pkg.
  PERFORM frm_lp_norm_mat CHANGING lv_pkg_mat.
  IF lv_pkg_mat IS INITIAL.
    lv_msg = '未找到对应的散件包物料号'.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = lv_msg.
    ENDLOOP.
    RETURN.
  ENDIF.

  PERFORM frm_lp_find_pkg_po USING lv_pkg_mat ls_first-ebeln
                             CHANGING lv_po lv_msg.
  IF lv_po IS INITIAL.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = lv_msg.
    ENDLOOP.
    RETURN.
  ENDIF.

  LOOP AT ct_dn ASSIGNING FIELD-SYMBOL(<fs_po>).
    <fs_po>-ebeln = lv_po.
* >>> [NEW] 重处理时上一轮可能已是 E，必须连状态一起清，否则后面漏写消息
    CLEAR: <fs_po>-status, <fs_po>-message.
  ENDLOOP.

  SELECT *
    FROM ekpo
    INTO TABLE lt_ekpo
   WHERE ebeln = lv_po.

  SELECT ebeln ebelp menge wemng
    FROM eket
    INTO TABLE lt_eket_raw
   WHERE ebeln = lv_po.
  LOOP AT lt_eket_raw INTO ls_eket.
    COLLECT ls_eket INTO lt_eket.
  ENDLOOP.

  LOOP AT lt_ekpo INTO ls_ekpo WHERE elikz <> 'X'.
    lv_open = 'X'.
    EXIT.
  ENDLOOP.
  IF lv_open <> 'X'.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = |散件包PO已完成整单收货，无法重复收货|.
    ENDLOOP.
    RETURN.
  ENDIF.

  CLEAR lv_open.
  LOOP AT lt_ekpo INTO ls_ekpo WHERE loekz IS INITIAL.
    lv_open = 'X'.
    EXIT.
  ENDLOOP.
  IF lv_open <> 'X'.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = |[校验]散件PO已删除，无法收货|.
    ENDLOOP.
    RETURN.
  ENDIF.

* PO 可交货数量：SUM(EKET-MENGE) - SUM(EKET-WEMNG)，按物料汇总
  LOOP AT lt_ekpo INTO ls_ekpo
    WHERE loekz IS INITIAL
      AND elikz <> 'X'.
    CLEAR: ls_qty, ls_eket.
    lv_matnr = ls_ekpo-matnr.
    PERFORM frm_lp_norm_mat CHANGING lv_matnr.
    ls_qty-matnr = lv_matnr.
    READ TABLE lt_eket INTO ls_eket
      WITH KEY ebeln = ls_ekpo-ebeln
               ebelp = ls_ekpo-ebelp.
    IF sy-subrc = 0.
      ls_qty-qty = ls_eket-menge - ls_eket-wemng.
    ENDIF.
    IF ls_qty-qty > 0.
      COLLECT ls_qty INTO lt_po_q.
    ENDIF.
  ENDLOOP.

  LOOP AT ct_dn INTO ls_line.
    CLEAR: lv_matnr, ls_qty.
    lv_matnr = ls_line-matnr.
    PERFORM frm_lp_norm_mat CHANGING lv_matnr.
    ls_qty-matnr = lv_matnr.
    ls_qty-qty   = ls_line-lfimg.
    COLLECT ls_qty INTO lt_dn_q.
  ENDLOOP.

  lv_fail = space.
  LOOP AT lt_dn_q INTO ls_qty.
    CLEAR: lv_inpo, lv_msg, ls_poq.

    LOOP AT lt_ekpo INTO ls_ekpo.
      lv_ekmt = ls_ekpo-matnr.
      PERFORM frm_lp_norm_mat CHANGING lv_ekmt.
      IF lv_ekmt = ls_qty-matnr.
        lv_inpo  = 'X'.
        lv_pomei = ls_ekpo-meins.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_inpo <> 'X'.
      lv_msg  = |[匹配]DN行项目的物料不存在于散件包PO中|.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr lv_msg
                              CHANGING ct_dn.
      CONTINUE.
    ENDIF.

* >>> [NEW] 场景11：DN 单位 vs 散件 PO 单位
    CLEAR: lv_dnmei, lv_unit.
    LOOP AT ct_dn INTO ls_line.
      lv_matnr = ls_line-matnr.
      PERFORM frm_lp_norm_mat CHANGING lv_matnr.
      CHECK lv_matnr = ls_qty-matnr.
      IF lv_dnmei IS INITIAL.
        lv_dnmei = ls_line-kmein.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_ekpo INTO ls_ekpo.
      lv_ekmt = ls_ekpo-matnr.
      PERFORM frm_lp_norm_mat CHANGING lv_ekmt.
      CHECK lv_ekmt = ls_qty-matnr.
      lv_pomei = ls_ekpo-meins.
      IF lv_dnmei IS NOT INITIAL AND lv_pomei IS NOT INITIAL
     AND lv_dnmei <> lv_pomei.
        lv_msg  = |该物料号行的散件PO单位和DN单位不一致|.
        lv_fail = 'X'.
        lv_unit = 'X'.
        PERFORM frm_lp_mark_mat USING ls_qty-matnr lv_msg
                                CHANGING ct_dn.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_unit = 'X'.
      CONTINUE.
    ENDIF.

    READ TABLE lt_po_q INTO ls_poq
      WITH KEY matnr = ls_qty-matnr.
    IF sy-subrc <> 0.
      lv_msg  = |[匹配]散件包PO无该物料的可交货行|.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr lv_msg
                              CHANGING ct_dn.
      CONTINUE.
    ENDIF.

    IF ls_qty-qty > ls_poq-qty.
      lv_msg  = |[校验]该物料的散件包PO的可交货数量小于DN的交货数量|.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr lv_msg
                              CHANGING ct_dn.
    ENDIF.
  ENDLOOP.

  IF lv_fail = 'X'.
* >>> [NEW] 同包每一行都要有消息：失败物料保留匹配文案，其余补同包失败
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status = 'E'.
      IF <fs_e>-message IS INITIAL.
        <fs_e>-message = |[校验]同散件包存在未通过的物料|.
      ENDIF.
    ENDLOOP.
    RETURN.
  ENDIF.

* >>> [NEW] 场景4：部分行 ELIKZ=X 但仍有可交货数量 → W，不拦 029
  CLEAR lv_warn.
  LOOP AT lt_ekpo INTO ls_ekpo WHERE elikz = 'X' AND loekz IS INITIAL.
    CLEAR ls_eket.
    READ TABLE lt_eket INTO ls_eket
      WITH KEY ebeln = ls_ekpo-ebeln
               ebelp = ls_ekpo-ebelp.
    IF sy-subrc = 0 AND ls_eket-menge > ls_eket-wemng.
      lv_warn = 'X'.
      EXIT.
    ENDIF.
  ENDLOOP.

  LOOP AT ct_dn ASSIGNING FIELD-SYMBOL(<fs_ok>).
    IF lv_warn = 'X'.
      <fs_ok>-status  = 'W'.
      <fs_ok>-message = |该PO行已经存在"交货完成标识"仍然存在可交货数量，本次操作已按照实际可收货数量完成收货，请确认。|.
    ELSE.
      <fs_ok>-status = '2'.
      CLEAR <fs_ok>-message.
    ENDIF.
  ENDLOOP.
  cv_ok = 'X'.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_mark_mat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PV_MATNR
*&      --> PV_MSG
*&      <-- CT_DN
*&---------------------------------------------------------------------*
FORM frm_lp_mark_mat USING pv_matnr TYPE matnr
                           pv_msg TYPE char200
                     CHANGING ct_dn LIKE gt_zcnmmt0060.

  DATA: lv_matnr TYPE matnr.

  LOOP AT ct_dn ASSIGNING FIELD-SYMBOL(<fs_m>).
    lv_matnr = <fs_m>-matnr.
    PERFORM frm_lp_norm_mat CHANGING lv_matnr.
    IF lv_matnr = pv_matnr.
      <fs_m>-status  = 'E'.
      <fs_m>-message = pv_msg.
    ENDIF.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_find_pkg_po
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PV_PKG
*&      --> PV_EBELN
*&      <-- CV_PO
*&      <-- CV_MSG
*&---------------------------------------------------------------------*
FORM frm_lp_find_pkg_po USING pv_pkg TYPE matnr
                              pv_ebeln TYPE ebeln
                        CHANGING cv_po TYPE ebeln
                                 cv_msg TYPE char200.

  DATA:
    lv_submi TYPE ekko-submi,
    lv_out   TYPE matnr,
    lv_disp  TYPE matnr.

  CLEAR: cv_po, cv_msg.

* 散件 0060 无 PO：按包号外部号 = EKKO-SUBMI 找。
* SUBMI 只有 10 位，ZMATNR_PKG/MATNR 是 40 位，不能拿内码前导零去比。
  lv_out = pv_pkg.
  PERFORM frm_lp_norm_mat CHANGING lv_out.
  CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
    EXPORTING
      input  = lv_out
    IMPORTING
      output = lv_disp
    EXCEPTIONS
      OTHERS = 2.
  CONDENSE lv_disp NO-GAPS.
  IF lv_disp IS NOT INITIAL.
    lv_submi = lv_disp.
    SELECT ebeln
      FROM ekko
      UP TO 1 ROWS
      INTO cv_po
     WHERE submi = lv_submi.
    ENDSELECT.
  ENDIF.

* SUBMI 若按 10 位前导零存放，再用 ALPHA 补一次
  IF cv_po IS INITIAL AND lv_disp IS NOT INITIAL.
    lv_submi = lv_disp.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_submi
      IMPORTING
        output = lv_submi.
    IF lv_submi <> lv_disp.
      SELECT ebeln
        FROM ekko
        UP TO 1 ROWS
        INTO cv_po
       WHERE submi = lv_submi.
      ENDSELECT.
    ENDIF.
  ENDIF.

  IF cv_po IS INITIAL.
    cv_msg = |根据散件包物料号{ lv_disp }找不到对应的散件PO|.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_norm_mat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CV_MATNR
*&---------------------------------------------------------------------*
FORM frm_lp_norm_mat CHANGING cv_matnr TYPE matnr.

  DATA: lv_out TYPE matnr.

  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = cv_matnr
    IMPORTING
      output = lv_out
    EXCEPTIONS
      length_error = 1
      OTHERS       = 2.
  IF sy-subrc = 0.
    cv_matnr = lv_out.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_submit_one
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PV_PO
*&      <-- CT_LINES
*&---------------------------------------------------------------------*
FORM frm_lp_submit_one USING pv_po TYPE ebeln
                       CHANGING ct_lines LIKE gt_zcnmmt0060.

* >>> [NEW] 只定义 029 作业；0060 COMMIT 后由 frm_job_release 释放
  LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_w>).
    <fs_w>-ebeln = pv_po.
    IF <fs_w>-status <> 'W'.
      <fs_w>-status = 'S'.
      CLEAR <fs_w>-message.
    ENDIF.
  ENDLOOP.

  PERFORM frm_job_create USING pv_po.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_need_gr
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PV_PO
*&      <-- CV_IBD
*&      <-- CV_MODE  G=只收货  S=已收货  N=调029
*&---------------------------------------------------------------------*
FORM frm_lp_need_gr USING pv_po TYPE ebeln
                    CHANGING cv_ibd TYPE zcnmmt0061-vbeln
                             cv_mode TYPE char1.

  DATA:
    ls_cp    TYPE zcnmmcp01,
    ls_0061  TYPE zcnmmt0061,
    lt_0061  TYPE STANDARD TABLE OF zcnmmt0061,
    lv_wbstk TYPE wbstk.

  CLEAR: cv_ibd, cv_mode.
  cv_mode = 'N'.

  READ TABLE gt_zcnmmcp01 INTO ls_cp
    WITH KEY bukrs    = p_bukrs
             sele_key = 'GR_RETRY'.
  IF sy-subrc = 0 AND ls_cp-value1 <> 'X'.
    RETURN.
  ENDIF.

  SELECT *
    FROM zcnmmt0061
    INTO TABLE lt_0061
   WHERE ebeln = pv_po.
  IF lt_0061 IS INITIAL.
    RETURN.
  ENDIF.
  SORT lt_0061 BY zdatum DESCENDING zuzeit DESCENDING.

  LOOP AT lt_0061 INTO ls_0061 WHERE mblnr IS NOT INITIAL.
    cv_mode = 'S'.
    cv_ibd  = ls_0061-vbeln.
    RETURN.
  ENDLOOP.

  LOOP AT lt_0061 INTO ls_0061 WHERE vbeln IS NOT INITIAL.
    EXIT.
  ENDLOOP.
  IF ls_0061-vbeln IS INITIAL.
    RETURN.
  ENDIF.

  cv_ibd = ls_0061-vbeln.
  SELECT SINGLE wbstk
    FROM likp
    INTO lv_wbstk
   WHERE vbeln = cv_ibd.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  IF lv_wbstk = 'C'.
    cv_mode = 'S'.
    RETURN.
  ENDIF.

  SELECT SINGLE posnr
    FROM lips
    INTO @DATA(lv_posnr)
   WHERE vbeln = @cv_ibd.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.

  cv_mode = 'G'.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_gr_only
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PV_PO
*&      --> PV_IBD
*&      <-- CT_LINES
*&---------------------------------------------------------------------*
FORM frm_lp_gr_only USING pv_po TYPE ebeln
                          pv_ibd TYPE zcnmmt0061-vbeln
                    CHANGING ct_lines LIKE gt_zcnmmt0060.

  DATA:
    ls_0061  TYPE zcnmmt0061,
    ls_vbkok TYPE vbkok,
    lv_error TYPE xfeld,
    lt_prott TYPE TABLE OF prott,
    ls_prott TYPE prott,
    lt_vbpok TYPE TABLE OF vbpok,
    ls_vbpok TYPE vbpok,
    lv_mblnr TYPE mblnr,
    lv_mjahr TYPE mjahr,
    lv_zeile TYPE zeile,
    lv_msg   TYPE char200,
    ls_ekbe  TYPE ekbe,
    lt_ekbe  TYPE STANDARD TABLE OF ekbe.

  LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_w>).
    <fs_w>-ebeln = pv_po.
    IF <fs_w>-status <> 'W'.
      <fs_w>-status = '2'.
      CLEAR <fs_w>-message.
    ENDIF.
  ENDLOOP.

  SELECT *
    FROM zcnmmt0061
    INTO TABLE @DATA(lt_061)
   WHERE ebeln = @pv_po
     AND vbeln = @pv_ibd.
  SORT lt_061 BY zdatum DESCENDING zuzeit DESCENDING.
  READ TABLE lt_061 INTO ls_0061 INDEX 1.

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
   WHERE vbeln = @pv_ibd.

  LOOP AT lt_lips_d INTO DATA(ls_lisp_d).
    ls_vbkok-vbeln_vl = ls_lisp_d-vbeln.
    ls_vbkok-wabuc    = 'X'.
    ls_vbpok-vbeln_vl = ls_lisp_d-vbeln.
    ls_vbpok-posnr_vl = ls_lisp_d-posnr.
    ls_vbpok-vbeln    = ls_lisp_d-vbeln.
    ls_vbpok-posnn    = ls_lisp_d-posnr.
    ls_vbpok-matnr    = ls_lisp_d-matnr.
    ls_vbpok-werks    = ls_lisp_d-werks.
    ls_vbpok-lfimg    = ls_lisp_d-lfimg.
    ls_vbpok-meins    = ls_lisp_d-meins.
    ls_vbpok-hsdat    = sy-datum.
    APPEND ls_vbpok TO lt_vbpok.
    CLEAR ls_vbpok.
  ENDLOOP.

  ls_0061-ebeln  = pv_po.
  ls_0061-vbeln  = pv_ibd.
  ls_0061-zdatum = sy-datum.
  ls_0061-zuzeit = sy-uzeit.
  ls_0061-zuname = sy-uname.

  IF lt_vbpok IS INITIAL.
    lv_msg = '交货单不存在'.
    ls_0061-message = lv_msg.
    MODIFY zcnmmt0061 FROM ls_0061.
    COMMIT WORK AND WAIT.
    LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_n1>).
      <fs_n1>-status  = 'E'.
      <fs_n1>-message = lv_msg.
    ENDLOOP.
    RETURN.
  ENDIF.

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
  IF sy-subrc <> 0 OR lv_error = 'X'.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    LOOP AT lt_prott INTO ls_prott WHERE msgty CA 'EA'.
      MESSAGE ID ls_prott-msgid
           TYPE ls_prott-msgty
           NUMBER ls_prott-msgno
           WITH ls_prott-msgv1 ls_prott-msgv2
                ls_prott-msgv3 ls_prott-msgv4
           INTO DATA(lv_msg_1).
      lv_msg = |{ lv_msg }{ lv_msg_1 }|.
    ENDLOOP.
    ls_0061-message = lv_msg.
    MODIFY zcnmmt0061 FROM ls_0061.
    COMMIT WORK AND WAIT.
    LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_n2>).
      <fs_n2>-status  = 'E'.
      <fs_n2>-message = lv_msg.
    ENDLOOP.
    RETURN.
  ENDIF.

  CLEAR lv_mblnr.
  IMPORT lv_mblnr FROM MEMORY ID 'BORGR_MATDOC'.
  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.
  WAIT UP TO 2 SECONDS.

  IF lv_mblnr IS NOT INITIAL.
    SELECT SINGLE *
      FROM ekbe
      INTO ls_ekbe
     WHERE ( bwart = 'Z07' OR bwart = '101' )
       AND vbeln_st = ls_vbkok-vbeln_vl
       AND belnr    = lv_mblnr.
    IF sy-subrc = 0.
      lv_mblnr = ls_ekbe-belnr.
      lv_mjahr = ls_ekbe-gjahr.
    ENDIF.
  ELSE.
    SELECT *
      FROM ekbe
      INTO TABLE lt_ekbe
     WHERE ( bwart = 'Z07' OR bwart = '101' )
       AND vbeln_st = ls_vbkok-vbeln_vl.
    SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING.
    READ TABLE lt_ekbe INTO ls_ekbe INDEX 1.
    IF sy-subrc = 0.
      lv_mblnr = ls_ekbe-belnr.
      lv_mjahr = ls_ekbe-gjahr.
      lv_zeile = ls_ekbe-buzei.
    ENDIF.
  ENDIF.

  ls_0061-mblnr = lv_mblnr.
  ls_0061-mjahr = lv_mjahr.
  ls_0061-zeile = lv_zeile.
  MODIFY zcnmmt0061 FROM ls_0061.
  COMMIT WORK AND WAIT.

  LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_ok>).
    IF lv_mblnr IS NOT INITIAL.
      IF <fs_ok>-status <> 'W'.
        <fs_ok>-status = 'S'.
        CLEAR <fs_ok>-message.
      ENDIF.
    ELSE.
      <fs_ok>-status = 'E'.
* >>> [NEW] 过账接口成功但无凭证时 PROT 可能没文案，0060 不能空着
      IF lv_msg IS INITIAL.
        <fs_ok>-message = |内向交货单{ pv_ibd }过账失败|.
      ELSE.
        <fs_ok>-message = lv_msg.
      ENDIF.
    ENDIF.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_restore_w
*&---------------------------------------------------------------------*
*& 029 成功会把 0060 写成 S 并清空消息；ELIKZ 警告补回 W
*&---------------------------------------------------------------------*
FORM frm_lp_restore_w CHANGING ct_60 LIKE gt_zcnmmt0060.

  DATA: ls_w TYPE zcnmmt0060.

  CHECK gt_lp_warn IS NOT INITIAL.

  LOOP AT gt_lp_warn INTO ls_w.
    LOOP AT ct_60 ASSIGNING FIELD-SYMBOL(<fs_m>)
      WHERE vbeln = ls_w-vbeln
        AND posnr = ls_w-posnr.
      IF <fs_m>-status = 'E'.
        CONTINUE.
      ENDIF.
      <fs_m>-status  = 'W'.
      <fs_m>-message = ls_w-message.
    ENDLOOP.
    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<fs_a>)
      WHERE vbeln = ls_w-vbeln
        AND posnr = ls_w-posnr.
      IF <fs_a>-status = 'E'.
        CONTINUE.
      ENDIF.
      <fs_a>-status  = 'W'.
      <fs_a>-message = ls_w-message.
    ENDLOOP.
  ENDLOOP.

  IF ct_60 IS NOT INITIAL.
    MODIFY zcnmmt0060 FROM TABLE ct_60.
    COMMIT WORK AND WAIT.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_sync_0061
*&---------------------------------------------------------------------*
*& IBD 成功、过账失败：把 0061 消息回写到 0060，避免邮件/SE16 空消息
*&---------------------------------------------------------------------*
FORM frm_lp_sync_0061 CHANGING ct_60 LIKE gt_zcnmmt0060.

  DATA:
    lt_61    TYPE STANDARD TABLE OF zcnmmt0061,
    ls_61    TYPE zcnmmt0061,
    lv_matnr TYPE matnr,
    lv_pomt  TYPE matnr,
    lv_chg   TYPE xfeld,
    lv_msg   TYPE char200,
    lv_is_lp TYPE xfeld.

  CHECK ct_60 IS NOT INITIAL.

  SELECT *
    FROM zcnmmt0061
    INTO TABLE lt_61
     FOR ALL ENTRIES IN ct_60
   WHERE ebeln = ct_60-ebeln.
  IF sy-subrc <> 0 OR lt_61 IS INITIAL.
    RETURN.
  ENDIF.

  SELECT ebeln,
         ebelp,
         matnr
    FROM ekpo
    INTO TABLE @DATA(lt_ek)
     FOR ALL ENTRIES IN @lt_61
   WHERE ebeln = @lt_61-ebeln
     AND ebelp = @lt_61-ebelp.

  LOOP AT ct_60 ASSIGNING FIELD-SYMBOL(<fs_60>).
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING <fs_60>-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    CHECK <fs_60>-ebeln IS NOT INITIAL.
    lv_matnr = <fs_60>-matnr.
    PERFORM frm_lp_norm_mat CHANGING lv_matnr.

    LOOP AT lt_61 INTO ls_61 WHERE ebeln = <fs_60>-ebeln.
      READ TABLE lt_ek INTO DATA(ls_ek)
        WITH KEY ebeln = ls_61-ebeln
                 ebelp = ls_61-ebelp.
      CHECK sy-subrc = 0.
      lv_pomt = ls_ek-matnr.
      PERFORM frm_lp_norm_mat CHANGING lv_pomt.
      CHECK lv_pomt = lv_matnr.

      IF ls_61-mblnr IS INITIAL.
        CLEAR lv_msg.
        IF ls_61-message IS NOT INITIAL.
          lv_msg = ls_61-message.
        ELSEIF ls_61-vbeln IS NOT INITIAL.
          lv_msg = |内向交货单{ ls_61-vbeln }过账失败|.
        ELSE.
          lv_msg = |创建交货单或过账失败|.
        ENDIF.
        <fs_60>-status  = 'E'.
        <fs_60>-message = lv_msg.
        lv_chg = 'X'.
      ENDIF.
      EXIT.
    ENDLOOP.
  ENDLOOP.

  IF lv_chg IS INITIAL.
    RETURN.
  ENDIF.

  MODIFY zcnmmt0060 FROM TABLE ct_60.
  COMMIT WORK AND WAIT.

  LOOP AT ct_60 INTO DATA(ls_60) WHERE status = 'E'.
    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<fs_alv>)
      WHERE vbeln = ls_60-vbeln
        AND posnr = ls_60-posnr.
      <fs_alv>-status  = ls_60-status.
      <fs_alv>-message = ls_60-message.
      <fs_alv>-ebeln   = ls_60-ebeln.
    ENDLOOP.
    LOOP AT gt_zcnmmt0060 ASSIGNING FIELD-SYMBOL(<fs_g>)
      WHERE vbeln = ls_60-vbeln
        AND posnr = ls_60-posnr.
      <fs_g> = ls_60.
    ENDLOOP.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_send_mail
*&---------------------------------------------------------------------*
FORM frm_lp_send_mail TABLES pt_upd STRUCTURE zcnmmt0060.

  DATA:
    lt_recipt  TYPE rsra_t_mail_recipient,
    ls_recipt  TYPE rsra_s_mail_recipient,
    lt_attach  TYPE wlftt_mail_attachment,
    lt_solix   TYPE solix_tab,
    lv_size    TYPE so_obj_len,
    lv_objtxts TYPE c,
    lv_string  TYPE string,
    lv_item    TYPE string,
    lv_des     TYPE char50,
    lv_sender  TYPE char50,
    lv_name    TYPE char60,
    lv_lfimg   TYPE string,
    lv_pos     TYPE string,
    ls_61      TYPE zcnmmt0061,
    lt_61      TYPE STANDARD TABLE OF zcnmmt0061,
    lt_po      TYPE STANDARD TABLE OF zcnmmt0060,
    lv_is_lp   TYPE xfeld.

  CONSTANTS: c_objtp TYPE so_obj_tp VALUE 'XLS'.

  CONCATENATE '来源' 'DN号' 'DN行' '散件包' 'PO' 'PO行' '物料' '数量' 'IBD' '消息'
    INTO lv_string SEPARATED BY cl_bcs_convert=>gc_tab.

* 0060 校验/回写失败
  LOOP AT pt_upd INTO DATA(ls_upd) WHERE status = 'E'.
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING ls_upd-pspid_s CHANGING lv_is_lp.
    CHECK lv_is_lp = 'X'.
    lv_lfimg = |{ ls_upd-lfimg }|.
    lv_pos   = |{ ls_upd-posnr }|.
    CONCATENATE 'ZCNMMT0060' ls_upd-vbeln lv_pos ls_upd-pspid_s
                ls_upd-ebeln '' ls_upd-matnr lv_lfimg '' ls_upd-message
      INTO lv_item SEPARATED BY cl_bcs_convert=>gc_tab.
    CONCATENATE lv_string cl_bcs_convert=>gc_crlf lv_item INTO lv_string.
  ENDLOOP.

* 0061 IBD/过账失败（029 不发信，028 读 61 对日志）
  LOOP AT pt_upd INTO ls_upd WHERE ebeln IS NOT INITIAL.
    APPEND ls_upd TO lt_po.
  ENDLOOP.
  SORT lt_po BY ebeln.
  DELETE ADJACENT DUPLICATES FROM lt_po COMPARING ebeln.
  IF lt_po IS NOT INITIAL.
    SELECT *
      FROM zcnmmt0061
      INTO TABLE lt_61
       FOR ALL ENTRIES IN lt_po
     WHERE ebeln = lt_po-ebeln.
    SORT lt_61 BY ebeln ebelp zdatum DESCENDING zuzeit DESCENDING.
    DELETE ADJACENT DUPLICATES FROM lt_61 COMPARING ebeln ebelp.
    LOOP AT lt_61 INTO ls_61 WHERE mblnr IS INITIAL.
      CHECK ls_61-message IS NOT INITIAL OR ls_61-vbeln IS NOT INITIAL.
      lv_pos = |{ ls_61-ebelp }|.
      CONCATENATE 'ZCNMMT0061' '' '' '' ls_61-ebeln lv_pos
                  '' '' ls_61-vbeln ls_61-message
        INTO lv_item SEPARATED BY cl_bcs_convert=>gc_tab.
      CONCATENATE lv_string cl_bcs_convert=>gc_crlf lv_item INTO lv_string.
    ENDLOOP.
  ENDIF.

  CHECK lv_string CS cl_bcs_convert=>gc_crlf.

  TRY.
      cl_bcs_convert=>string_to_solix(
        EXPORTING
          iv_string   = lv_string
          iv_codepage = '4103'      "suitable for ms excel, leave empty
          iv_add_bom  = 'X'         "for other doc types
        IMPORTING
          et_solix    = lt_solix
          ev_size     = lv_size ).
    CATCH cx_bcs.
      MESSAGE e445(so).
  ENDTRY.

  SELECT * FROM zcnmmt0011
    INTO TABLE @DATA(lt_sender)
   WHERE itype    EQ 'MM'
     AND zobjcode EQ 'ZMM0620'
     AND werks    EQ @p_bukrs.
  CHECK sy-subrc = 0.

  LOOP AT lt_sender INTO DATA(ls_sender).
    ls_recipt-recipient = ls_sender-smtp_addr.   "收件人
    APPEND ls_recipt TO lt_recipt.
  ENDLOOP.

* >>> [NEW] 主题与 0011「PO自动收货」区分
  CONCATENATE '散件PO自动收货_' p_bukrs '_' sy-datum INTO lv_des.
  CONCATENATE 'ERROR_ZCNMMR0028_LP_' sy-datum sy-uzeit INTO lv_name.
  lt_attach = VALUE #( (
      binary_content = lt_solix
      type           = c_objtp
      description    = lv_name
      filename       = |{ lv_name }.XLS|
      binary_size    = lv_size ) ).

  SELECT SINGLE smtp_addr
    INTO lv_sender
    FROM adr6 AS a
   INNER JOIN usr21 AS b
      ON a~addrnumber = b~addrnumber
     AND a~persnumber = b~persnumber
   WHERE b~bname = sy-uname.
  IF lv_sender IS INITIAL.
    lv_sender = 'NOREPLY@ENVISION-AESC.COM'.
  ENDIF.

  CALL FUNCTION 'ZSCM_SEND_EMAIL'
    EXPORTING
      iv_subject      = lv_des
      iv_sender       = lv_sender
      iv_template     = 'ZMM0008' "模板 - SMW0维护
      it_recipient    = lt_recipt
      it_attachment   = lt_attach
    CHANGING
      cv_message_text = lv_objtxts.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_upd_pkg_mat
*&---------------------------------------------------------------------*
*& 028 正式处理前：取散件包号写入 ZMATNR_PKG，先回写 0060
*&---------------------------------------------------------------------*
FORM frm_lp_upd_pkg_mat CHANGING ct_new  LIKE gt_zcnmmt0060
                                 ct_save LIKE gt_zcnmmt0060.

  DATA:
    lv_pkg TYPE matnr,
    lv_msg TYPE char200,
    lt_upd TYPE STANDARD TABLE OF zcnmmt0060.

  LOOP AT ct_new ASSIGNING FIELD-SYMBOL(<fs_n>).
    CLEAR: lv_pkg, lv_msg.
    PERFORM frm_lp_get_pkg_mat USING <fs_n>-pspid_s
                                     p_bukrs
                               CHANGING lv_pkg
                                        lv_msg.
    IF lv_pkg IS INITIAL.
      CLEAR <fs_n>-zmatnr_pkg.
      <fs_n>-status = 'E'.
      IF lv_msg IS INITIAL.
        <fs_n>-message = '未找到对应的散件包物料号'.
      ELSE.
        <fs_n>-message = lv_msg.
      ENDIF.
      APPEND <fs_n> TO ct_save.
    ELSE.
      <fs_n>-zmatnr_pkg = lv_pkg.
      APPEND <fs_n> TO lt_upd.
    ENDIF.
  ENDLOOP.

* 只剔除这次没取到包号的行；已有包号但上次状态是 E 的，继续重处理
  DELETE ct_new WHERE zmatnr_pkg IS INITIAL.

  IF lt_upd IS NOT INITIAL.
    MODIFY zcnmmt0060 FROM TABLE lt_upd.
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
    ENDIF.
    LOOP AT lt_upd INTO DATA(ls_upd).
      READ TABLE gt_zcnmmt0060 ASSIGNING FIELD-SYMBOL(<fs_g>)
        WITH KEY vbeln = ls_upd-vbeln
                 posnr = ls_upd-posnr.
      IF sy-subrc = 0.
        <fs_g>-zmatnr_pkg = ls_upd-zmatnr_pkg.
      ENDIF.
    ENDLOOP.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_get_pkg_mat
*&---------------------------------------------------------------------*
*& 散件包物料号，按给定五步，不额外改条件：
*& 1) PSPID_S 按 / 拆：前=项目号，后=参考点
*& 2) PROJ 外码精确转内部号，再 PRPS：PSPHI+工厂 → PSPNR
*& 3) AFVC：PROJN+RFPNT → AUFPL
*& 4) RESB：AUFPL+工厂+XLOEK<>X → STLNR
*& 5) MAST：STLNR+工厂+STLAN=1 → MATNR
*& 工厂=ZMMT0031-BUKRS_LY。PROJ-PSPID 用外码精确相等，PRPS-PSPHI 用内部号。
*&---------------------------------------------------------------------*
FORM frm_lp_get_pkg_mat USING    pv_pspid TYPE zcnmmt0060-pspid_s
                                 pv_werks TYPE werks_d
                        CHANGING cv_matnr TYPE matnr
                                 cv_msg   TYPE char200.

  DATA:
    lv_psphi_ext TYPE proj-pspid,
    lv_psphi     TYPE prps-psphi,
    lv_rfpnt     TYPE afvc-rfpnt,
    lv_pspnr     TYPE prps-pspnr,
    lv_aufpl     TYPE afvc-aufpl,
    lv_stlnr     TYPE resb-stlnr,
    lv_werks     TYPE werks_d,
    lt_wbs       TYPE STANDARD TABLE OF prps-pspnr,
    lt_aufpl     TYPE STANDARD TABLE OF afvc-aufpl,
    lt_stlnr     TYPE STANDARD TABLE OF resb-stlnr,
    lt_mat       TYPE STANDARD TABLE OF matnr.

  CLEAR: cv_matnr, cv_msg.

  IF pv_pspid IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* Step 1：K-0801/L001 → 项目号 K-0801，参考点 L001
  SPLIT pv_pspid AT '/' INTO lv_psphi_ext lv_rfpnt.
  CONDENSE: lv_psphi_ext, lv_rfpnt.
  IF lv_psphi_ext IS INITIAL OR lv_rfpnt IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* 工厂：前段项目号对应 ZMMT0031-BUKRS_LY
  SELECT SINGLE bukrs_ly
    FROM zmmt0031
    INTO lv_werks
   WHERE project = lv_psphi_ext
     AND bukrs_ly = pv_werks.
  IF sy-subrc <> 0 OR lv_werks IS INITIAL.
    SELECT SINGLE bukrs_ly
      FROM zmmt0031
      INTO lv_werks
     WHERE project = lv_psphi_ext.
  ENDIF.
  IF lv_werks IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* Step 2：外码 K-0801 不能直接查 PRPS-PSPHI，先按 PROJ-PSPID 精确取内部号
  SELECT SINGLE pspnr
    FROM proj
    INTO lv_psphi
   WHERE pspid = lv_psphi_ext.
  IF sy-subrc <> 0 OR lv_psphi IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

  SELECT pspnr
    FROM prps
    INTO TABLE lt_wbs
   WHERE werks = lv_werks
     AND psphi = lv_psphi.
  IF lt_wbs IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* Step 3：AFVC-PROJN = WBS 且 AFVC-RFPNT = 参考点，输出 AUFPL
  LOOP AT lt_wbs INTO lv_pspnr.
    SELECT aufpl
      FROM afvc
      APPENDING TABLE lt_aufpl
     WHERE projn = lv_pspnr
       AND rfpnt = lv_rfpnt.
  ENDLOOP.
  SORT lt_aufpl.
  DELETE ADJACENT DUPLICATES FROM lt_aufpl.
  IF lt_aufpl IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* Step 4：RESB-AUFPL = AUFPL 且工厂，且 RESB-XLOEK <> X，输出 RESB-STLNR
  LOOP AT lt_aufpl INTO lv_aufpl.
    SELECT stlnr
      FROM resb
      APPENDING TABLE lt_stlnr
     WHERE aufpl = lv_aufpl
       AND werks = lv_werks
       AND xloek <> 'X'
       AND stlnr <> space.
  ENDLOOP.
  SORT lt_stlnr.
  DELETE ADJACENT DUPLICATES FROM lt_stlnr.
  DELETE lt_stlnr WHERE table_line IS INITIAL.
  IF lt_stlnr IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.

* Step 5：MAST-STLNR + 工厂 + STLAN = 1，输出 MATNR
  LOOP AT lt_stlnr INTO lv_stlnr.
    SELECT matnr
      FROM mast
      APPENDING TABLE lt_mat
     WHERE stlnr = lv_stlnr
       AND werks = lv_werks
       AND stlan = '1'.
  ENDLOOP.
  SORT lt_mat.
  DELETE ADJACENT DUPLICATES FROM lt_mat.
  DELETE lt_mat WHERE table_line IS INITIAL.
  IF lt_mat IS INITIAL.
    cv_msg = '未找到对应的散件包物料号'.
    RETURN.
  ENDIF.
  READ TABLE lt_mat INTO cv_matnr INDEX 1.

  PERFORM frm_lp_norm_mat CHANGING cv_matnr.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_is_loose
*&---------------------------------------------------------------------*
*& 散件：PSPID_S 有值，且无'/'，或'/'后第一位不是 P
*& 大部件：K-0801/P001 这类 /P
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
