*&---------------------------------------------------------------------*
*& Include          ZCNMMR0028_F02
*&---------------------------------------------------------------------*
*& Loose parts (LP) goods receipt, v0.3:
*&   PSPID_S has '/' -> standard (F01). No slash -> LP, value = package material.
*&   Find PO by original PSPID_S on EKKO-SUBMI (one package, one valid PO).
*&   DN vs PO matched by MATNR+UoM totals, not line-to-line. DN qty <= open PO qty.
*&   Partial GR allowed. Whole PO blocked only if all ELIKZ=X or all deleted.
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form frm_lp_handoff
*&   Remove loose-parts rows from the original selection and process them.
*&---------------------------------------------------------------------*
FORM frm_lp_handoff CHANGING ct_sel LIKE gt_alv.

  DATA:
    lt_lp   TYPE STANDARD TABLE OF typ_alv,
    lt_0060 TYPE STANDARD TABLE OF zcnmmt0060,
    ls_0060 TYPE zcnmmt0060.

* >>> [NEW] Standard = PSPID_S empty or contains '/'. LP = filled and no slash.
  lt_lp = ct_sel.
  DELETE lt_lp WHERE pspid_s IS INITIAL.
  DELETE lt_lp WHERE pspid_s CS '/'.
  DELETE ct_sel WHERE pspid_s IS NOT INITIAL AND pspid_s NS '/'.
  CHECK lt_lp IS NOT INITIAL.

  LOOP AT lt_lp INTO DATA(ls_lp).
    READ TABLE gt_zcnmmt0060 INTO ls_0060
      WITH KEY vbeln = ls_lp-vbeln
               posnr = ls_lp-posnr.
    IF sy-subrc = 0.
      APPEND ls_0060 TO lt_0060.
    ENDIF.
  ENDLOOP.

  CHECK lt_0060 IS NOT INITIAL.
  PERFORM frm_lp_process USING lt_0060.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_po_of  PO number of an LP row (EBELN)
*&---------------------------------------------------------------------*
FORM frm_lp_po_of USING ps_0060 TYPE zcnmmt0060
                  CHANGING cv_po TYPE ebeln.

  cv_po = ps_0060-ebeln.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = cv_po
    IMPORTING
      output = cv_po.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_is_lp  PSPID_S filled and has no '/'
*&---------------------------------------------------------------------*
FORM frm_lp_is_lp USING pv_pspid_s TYPE zcnmmt0060-pspid_s
                  CHANGING cv_lp TYPE xfeld.

  CLEAR cv_lp.
  IF pv_pspid_s IS NOT INITIAL AND pv_pspid_s NS '/'.
    cv_lp = 'X'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_ibd_of  inbound delivery of a PO, from LIPS
*&---------------------------------------------------------------------*
FORM frm_lp_ibd_of USING pv_po TYPE ebeln
                         pv_posnr TYPE zcnmmt0060-posnr
                   CHANGING cv_vbeln TYPE lips-vbeln
                            cv_posnr TYPE lips-posnr.

  DATA: lv_vgpos TYPE lips-vgpos.

  CLEAR: cv_vbeln, cv_posnr.
  CHECK pv_po IS NOT INITIAL.
  lv_vgpos = pv_posnr.
  IF lv_vgpos IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_vgpos
      IMPORTING
        output = lv_vgpos.
    SELECT SINGLE vbeln, posnr
      FROM lips
      INTO (@cv_vbeln, @cv_posnr)
     WHERE vgbel = @pv_po
       AND vgpos = @lv_vgpos.
  ENDIF.
  IF cv_vbeln IS INITIAL.
    SELECT SINGLE vbeln
      FROM lips
      INTO @cv_vbeln
     WHERE vgbel = @pv_po.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_process  LP entry
*&---------------------------------------------------------------------*
FORM frm_lp_process USING pt_lp LIKE gt_zcnmmt0060.

  DATA:
    lt_new       TYPE STANDARD TABLE OF zcnmmt0060,
    lt_done      TYPE STANDARD TABLE OF zcnmmt0060,
    lt_ok        TYPE STANDARD TABLE OF zcnmmt0060,
    lt_one       TYPE STANDARD TABLE OF zcnmmt0060,
    lt_retry     TYPE STANDARD TABLE OF zcnmmt0060,
    lt_save      TYPE STANDARD TABLE OF zcnmmt0060,
    lt_po        TYPE STANDARD TABLE OF ebeln,
    lt_po_retry  TYPE STANDARD TABLE OF ebeln,
    lt_pkg       TYPE STANDARD TABLE OF zcnmmt0060-pspid_s,
    ls_new       TYPE zcnmmt0060,
    ls_retry     TYPE zcnmmt0060,
    lv_ok        TYPE xfeld,
    lv_po        TYPE ebeln,
    lv_po2       TYPE ebeln,
    lv_ibd       TYPE lips-vbeln,
    lv_ibdp      TYPE lips-posnr,
    lv_posnr     TYPE zcnmmt0060-posnr.

  LOOP AT pt_lp INTO DATA(ls_0060)
    WHERE pspid_s <> space
      AND pspid_s NS '/'
      AND ( status = space OR status = 'E' OR status = '1' ).
    CLEAR: lv_po, lv_ibd, lv_ibdp, lv_posnr.
    IF ls_0060-status = 'E'.
      PERFORM frm_lp_po_of USING ls_0060 CHANGING lv_po.
      PERFORM frm_lp_ibd_of USING lv_po lv_posnr
                            CHANGING lv_ibd lv_ibdp.
      IF lv_ibd IS NOT INITIAL.
        APPEND ls_0060 TO lt_retry.
        CONTINUE.
      ENDIF.
    ENDIF.
    APPEND ls_0060 TO lt_new.
  ENDLOOP.

* -- 1 per package material: find PO, ELIKZ/LOEKZ, then MATNR totals
  LOOP AT lt_new INTO ls_new.
    APPEND ls_new-pspid_s TO lt_pkg.
  ENDLOOP.
  SORT lt_pkg.
  DELETE ADJACENT DUPLICATES FROM lt_pkg.

  LOOP AT lt_pkg INTO DATA(lv_pkg).
    CLEAR: lt_one, lv_ok.
    LOOP AT lt_new INTO ls_new WHERE pspid_s = lv_pkg.
      APPEND ls_new TO lt_one.
    ENDLOOP.
    PERFORM frm_lp_pkg_check CHANGING lt_one lv_ok.
    LOOP AT lt_one INTO ls_new.
      IF ls_new-status = 'E'.
        APPEND ls_new TO lt_done.
      ELSEIF lv_ok = 'X'.
        APPEND ls_new TO lt_ok.
      ENDIF.
    ENDLOOP.
  ENDLOOP.

* -- 2 one SUBMIT ZCNMMR0029 per PO after the whole package passed
  LOOP AT lt_ok INTO ls_new.
    APPEND ls_new-ebeln TO lt_po.
  ENDLOOP.
  SORT lt_po ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_po.

  LOOP AT lt_po INTO lv_po.
    CLEAR lt_one.
    LOOP AT lt_ok INTO ls_new WHERE ebeln = lv_po.
      APPEND ls_new TO lt_one.
    ENDLOOP.

    CLEAR lv_ok.
    LOOP AT lt_retry INTO ls_retry.
      PERFORM frm_lp_po_of USING ls_retry CHANGING lv_po2.
      IF lv_po2 = lv_po.
        lv_ok = 'X'.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_ok = 'X'.
      CONTINUE.
    ENDIF.

    PERFORM frm_lp_submit_one USING lv_po CHANGING lt_one.
    APPEND LINES OF lt_one TO lt_done.
  ENDLOOP.

* -- 3 one GR per PO/IBD. Every line of that PO gets the same result.
  CLEAR lt_po_retry.
  LOOP AT lt_retry INTO ls_retry.
    PERFORM frm_lp_po_of USING ls_retry CHANGING lv_po.
    CHECK lv_po IS NOT INITIAL.
    APPEND lv_po TO lt_po_retry.
  ENDLOOP.
  SORT lt_po_retry.
  DELETE ADJACENT DUPLICATES FROM lt_po_retry.

  LOOP AT lt_po_retry INTO lv_po.
    CLEAR ls_retry.
    LOOP AT lt_retry INTO ls_retry.
      PERFORM frm_lp_po_of USING ls_retry CHANGING lv_po2.
      IF lv_po2 = lv_po.
        EXIT.
      ENDIF.
    ENDLOOP.
    CHECK lv_po2 = lv_po.
    PERFORM frm_lp_gr_retry CHANGING ls_retry.
    LOOP AT lt_retry ASSIGNING FIELD-SYMBOL(<fs_retry>).
      PERFORM frm_lp_po_of USING <fs_retry> CHANGING lv_po2.
      IF lv_po2 = lv_po.
        <fs_retry>-status  = ls_retry-status.
        <fs_retry>-message = ls_retry-message.
      ENDIF.
    ENDLOOP.
  ENDLOOP.

* >>> [NEW] Save here. Do not use the original update table or the original mail.
  LOOP AT lt_done INTO ls_new.
    PERFORM frm_lp_stamp CHANGING ls_new.
    APPEND ls_new TO lt_save.
  ENDLOOP.
  LOOP AT lt_retry INTO ls_retry.
    PERFORM frm_lp_stamp CHANGING ls_retry.
    APPEND ls_retry TO lt_save.
  ENDLOOP.

  IF lt_save IS NOT INITIAL.
    MODIFY zcnmmt0060 FROM TABLE lt_save.
    COMMIT WORK AND WAIT.
    PERFORM frm_lp_send_mail TABLES lt_save.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_stamp  write processor / time
*&---------------------------------------------------------------------*
FORM frm_lp_stamp CHANGING cs_0060 TYPE zcnmmt0060.
  cs_0060-zdatum = sy-datum.
  cs_0060-zuzeit = sy-uzeit.
  cs_0060-zuname = sy-uname.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_pkg_check  v0.3 package PO + material totals
*&---------------------------------------------------------------------*
FORM frm_lp_pkg_check CHANGING ct_dn LIKE gt_zcnmmt0060
                               cv_ok TYPE xfeld.

  TYPES: BEGIN OF ty_qty,
           matnr TYPE matnr,
           meins TYPE meins,
           qty   TYPE menge_d,
         END OF ty_qty,
         BEGIN OF ty_gr,
           ebeln TYPE ebeln,
           ebelp TYPE ebelp,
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
    lv_meins    TYPE meins,
    lv_ebelp    TYPE ebelp,
    lv_open     TYPE xfeld,
    lv_inpo     TYPE xfeld,
    lv_fail     TYPE xfeld,
    lv_wemng    TYPE eket-wemng.

  FIELD-SYMBOLS:
    <fs_e>  TYPE zcnmmt0060,
    <fs_po> TYPE zcnmmt0060,
    <fs_ok> TYPE zcnmmt0060.

  CLEAR cv_ok.
  READ TABLE ct_dn INTO ls_first INDEX 1.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.

  PERFORM frm_lp_find_pkg_po USING ls_first-pspid_s ls_first-ebeln
                             CHANGING lv_po lv_msg.
  IF lv_po IS INITIAL.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = lv_msg.
    ENDLOOP.
    RETURN.
  ENDIF.

  LOOP AT ct_dn ASSIGNING <fs_po>.
    <fs_po>-ebeln = lv_po.
    CLEAR <fs_po>-message.
  ENDLOOP.

  SELECT *
    FROM ekpo
    INTO TABLE lt_ekpo
   WHERE ebeln = lv_po.

  SELECT ebeln ebelp wemng
    FROM eket
    INTO TABLE lt_eket_raw
   WHERE ebeln = lv_po.
  LOOP AT lt_eket_raw INTO ls_eket.
    COLLECT ls_eket INTO lt_eket.
  ENDLOOP.

  CLEAR lv_open.
  LOOP AT lt_ekpo INTO ls_ekpo WHERE elikz <> 'X'.
    lv_open = 'X'.
    EXIT.
  ENDLOOP.
  IF lv_open <> 'X'.
    LOOP AT ct_dn ASSIGNING <fs_e>.
      <fs_e>-status  = 'E'.
      <fs_e>-message = |[校验]散件包PO已完成整单收货|.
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

* deliverable PO lines: not deleted, not delivery-complete; open qty
  LOOP AT lt_ekpo INTO ls_ekpo
    WHERE loekz IS INITIAL
      AND elikz <> 'X'.
    CLEAR ls_qty.
    ls_qty-matnr = ls_ekpo-matnr.
    ls_qty-meins = ls_ekpo-meins.
    CLEAR lv_wemng.
    READ TABLE lt_eket INTO ls_eket
      WITH KEY ebeln = ls_ekpo-ebeln
               ebelp = ls_ekpo-ebelp.
    IF sy-subrc = 0.
      lv_wemng = ls_eket-wemng.
    ENDIF.
    ls_qty-qty = ls_ekpo-menge - lv_wemng.
    IF ls_qty-qty > 0.
      COLLECT ls_qty INTO lt_po_q.
    ENDIF.
  ENDLOOP.

  LOOP AT ct_dn INTO ls_line.
    CLEAR: lv_ebelp, lv_matnr, lv_meins, ls_qty.
    lv_ebelp = ls_line-posnr.
    lv_matnr = ls_line-matnr.
    lv_meins = ls_line-kmein.
    PERFORM frm_lp_norm CHANGING lv_ebelp lv_matnr lv_meins.
    ls_qty-matnr = lv_matnr.
    ls_qty-meins = lv_meins.
    ls_qty-qty   = ls_line-lfimg.
    COLLECT ls_qty INTO lt_dn_q.
  ENDLOOP.

  lv_fail = space.
  LOOP AT lt_dn_q INTO ls_qty.
    CLEAR: lv_inpo, lv_open, lv_msg, ls_poq.

    LOOP AT lt_ekpo INTO ls_ekpo WHERE matnr = ls_qty-matnr.
      lv_inpo = 'X'.
      EXIT.
    ENDLOOP.
    IF lv_inpo <> 'X'.
      lv_msg = |[匹配]DN行项目的物料不存在于散件包PO中|.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr ls_qty-meins lv_msg
                              CHANGING ct_dn.
      CONTINUE.
    ENDIF.

    READ TABLE lt_po_q INTO ls_poq
      WITH KEY matnr = ls_qty-matnr
               meins = ls_qty-meins.
    IF sy-subrc <> 0.
      READ TABLE lt_po_q INTO ls_poq
        WITH KEY matnr = ls_qty-matnr.
      IF sy-subrc = 0.
        lv_msg = |[校验]该物料号行的散件PO单位和DN单位不一致|.
      ELSE.
        lv_msg = |[匹配]散件包PO无该物料的可交货行|.
      ENDIF.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr ls_qty-meins lv_msg
                              CHANGING ct_dn.
      CONTINUE.
    ENDIF.

    IF ls_qty-qty > ls_poq-qty.
      lv_msg = |[校验]该物料的散件包PO的可交货数量小于DN的交货数量|.
      lv_fail = 'X'.
      PERFORM frm_lp_mark_mat USING ls_qty-matnr ls_qty-meins lv_msg
                              CHANGING ct_dn.
      CONTINUE.
    ENDIF.
  ENDLOOP.

  IF lv_fail = 'X'.
    RETURN.
  ENDIF.

  LOOP AT ct_dn ASSIGNING <fs_ok>.
    <fs_ok>-status = '2'.
    CLEAR <fs_ok>-message.
  ENDLOOP.
  cv_ok = 'X'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_mark_mat  same error on every DN line of this material
*&---------------------------------------------------------------------*
FORM frm_lp_mark_mat USING pv_matnr TYPE matnr
                           pv_meins TYPE meins
                           pv_msg TYPE char200
                     CHANGING ct_dn LIKE gt_zcnmmt0060.

  DATA: lv_ebelp TYPE ebelp,
        lv_matnr TYPE matnr,
        lv_meins TYPE meins.

  LOOP AT ct_dn ASSIGNING FIELD-SYMBOL(<fs_m>).
    lv_ebelp = <fs_m>-posnr.
    lv_matnr = <fs_m>-matnr.
    lv_meins = <fs_m>-kmein.
    PERFORM frm_lp_norm CHANGING lv_ebelp lv_matnr lv_meins.
    IF lv_matnr = pv_matnr AND lv_meins = pv_meins.
      <fs_m>-status  = 'E'.
      <fs_m>-message = pv_msg.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_find_pkg_po  original PSPID_S = EKKO-SUBMI
*&---------------------------------------------------------------------*
FORM frm_lp_find_pkg_po USING pv_pkg TYPE zcnmmt0060-pspid_s
                              pv_ebeln TYPE ebeln
                        CHANGING cv_po TYPE ebeln
                                 cv_msg TYPE char200.

  DATA:
    lv_submi TYPE ekko-submi,
    lv_sub2  TYPE ekko-submi,
    lv_out   TYPE matnr,
    lt_po    TYPE STANDARD TABLE OF ebeln,
    lv_po    TYPE ebeln,
    lv_ok    TYPE xfeld,
    lv_cnt   TYPE i,
    lv_all_c TYPE xfeld,
    lv_all_d TYPE xfeld,
    lv_has_c TYPE xfeld,
    lv_has_d TYPE xfeld.

  CLEAR: cv_po, cv_msg.

  IF pv_ebeln IS NOT INITIAL.
    cv_po = pv_ebeln.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = cv_po
      IMPORTING
        output = cv_po.
    RETURN.
  ENDIF.

* Original incoming PSPID (package number) -> EKKO collective number
  lv_submi = pv_pkg.
  CONDENSE lv_submi NO-GAPS.
  SELECT ebeln
    FROM ekko
    INTO TABLE lt_po
   WHERE submi = lv_submi.

  IF lt_po IS INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = pv_pkg
      IMPORTING
        output = lv_out
      EXCEPTIONS
        length_error = 1
        OTHERS       = 2.
    IF sy-subrc = 0.
      lv_sub2 = lv_out.
      CONDENSE lv_sub2 NO-GAPS.
      IF lv_sub2 IS NOT INITIAL AND lv_sub2 <> lv_submi.
        SELECT ebeln
          FROM ekko
          INTO TABLE lt_po
         WHERE submi = lv_sub2.
      ENDIF.
    ENDIF.
  ENDIF.

  SORT lt_po.
  DELETE ADJACENT DUPLICATES FROM lt_po.

  IF lt_po IS INITIAL.
    cv_msg = |[匹配]未找到散件包对应的采购订单(EKKO-SUBMI)|.
    RETURN.
  ENDIF.

  lv_all_c = 'X'.
  lv_all_d = 'X'.
  LOOP AT lt_po INTO lv_po.
    PERFORM frm_lp_po_valid USING lv_po
                            CHANGING lv_ok lv_has_c lv_has_d.
    IF lv_has_c <> 'X'.
      lv_all_c = space.
    ENDIF.
    IF lv_has_d <> 'X'.
      lv_all_d = space.
    ENDIF.
    IF lv_ok = 'X'.
      lv_cnt = lv_cnt + 1.
      cv_po = lv_po.
    ENDIF.
  ENDLOOP.

  IF lv_cnt = 1.
    CLEAR cv_msg.
    RETURN.
  ENDIF.
  CLEAR cv_po.
  IF lv_cnt > 1.
    cv_msg = |[匹配]散件包对应多张有效采购订单|.
  ELSEIF lv_all_c = 'X'.
    cv_msg = |[校验]散件包PO已完成整单收货|.
  ELSEIF lv_all_d = 'X'.
    cv_msg = |[校验]散件PO已删除，无法收货|.
  ELSE.
    cv_msg = |[匹配]未找到散件包对应的采购订单(EKKO-SUBMI)|.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_po_valid  at least one open ELIKZ and one not deleted
*&---------------------------------------------------------------------*
FORM frm_lp_po_valid USING pv_po TYPE ebeln
                     CHANGING cv_ok TYPE xfeld
                              cv_all_comp TYPE xfeld
                              cv_all_del TYPE xfeld.

  DATA: lt_ekpo TYPE STANDARD TABLE OF ekpo,
        ls_ekpo TYPE ekpo,
        lv_open TYPE xfeld,
        lv_alive TYPE xfeld.

  CLEAR: cv_ok, cv_all_comp, cv_all_del.
  SELECT *
    FROM ekpo
    INTO TABLE @lt_ekpo
   WHERE ebeln = @pv_po.
  IF lt_ekpo IS INITIAL.
    cv_all_del = 'X'.
    RETURN.
  ENDIF.

  cv_all_comp = 'X'.
  cv_all_del  = 'X'.
  LOOP AT lt_ekpo INTO ls_ekpo.
    IF ls_ekpo-elikz <> 'X'.
      CLEAR cv_all_comp.
      lv_open = 'X'.
    ENDIF.
    IF ls_ekpo-loekz IS INITIAL.
      CLEAR cv_all_del.
      lv_alive = 'X'.
    ENDIF.
  ENDLOOP.

  IF lv_open = 'X' AND lv_alive = 'X'.
    cv_ok = 'X'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_norm  internal format for PO line, material and unit
*&---------------------------------------------------------------------*
FORM frm_lp_norm CHANGING cv_ebelp TYPE ebelp
                          cv_matnr TYPE matnr
                          cv_meins TYPE meins.

  DATA: lv_in_matnr  TYPE matnr,
        lv_in_meins  TYPE meins,
        lv_out_matnr TYPE matnr,
        lv_out_meins TYPE meins.

  lv_in_matnr = cv_matnr.
  lv_in_meins = cv_meins.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = cv_ebelp
    IMPORTING
      output = cv_ebelp.

  CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
    EXPORTING
      input  = lv_in_matnr
    IMPORTING
      output = lv_out_matnr
    EXCEPTIONS
      length_error = 1
      OTHERS       = 2.
  IF sy-subrc = 0.
    cv_matnr = lv_out_matnr.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_CUNIT_INPUT'
    EXPORTING
      input    = lv_in_meins
      language = sy-langu
    IMPORTING
      output   = lv_out_meins
    EXCEPTIONS
      unit_not_found = 1
      OTHERS         = 2.
  IF sy-subrc = 0.
    cv_meins = lv_out_meins.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_submit_one  submit 0029 for one PO and read 0061 by MATNR
*&---------------------------------------------------------------------*
FORM frm_lp_submit_one USING pv_po TYPE ebeln
                       CHANGING ct_lines LIKE gt_zcnmmt0060.

  TYPES: BEGIN OF ty_po_m,
           ebelp TYPE ebelp,
           matnr TYPE matnr,
           meins TYPE meins,
         END OF ty_po_m.

  DATA:
    lt_selscr    TYPE TABLE OF rsparams,
    ls_selscr    TYPE rsparams,
    lv_run_datum TYPE sy-datum,
    lv_run_uzeit TYPE sy-uzeit,
    lv_ebelp     TYPE ebelp,
    lv_matnr     TYPE matnr,
    lv_meins     TYPE meins,
    lv_ibd       TYPE lips-vbeln,
    lv_hit       TYPE xfeld,
    lv_has_gr    TYPE xfeld,
    lv_has_ibd   TYPE xfeld,
    lv_msg_gr    TYPE char200,
    lv_msg_ibd   TYPE char200,
    lt_po_m      TYPE STANDARD TABLE OF ty_po_m,
    ls_po_m      TYPE ty_po_m,
    ls_0061      TYPE zcnmmt0061.

  CLEAR ls_selscr.
  ls_selscr-selname = 'S_EBELN'.
  ls_selscr-sign    = 'I'.
  ls_selscr-option  = 'EQ'.
  ls_selscr-low     = |{ pv_po ALPHA = OUT }|.
  APPEND ls_selscr TO lt_selscr.

  lv_run_datum = sy-datum.
  lv_run_uzeit = sy-uzeit.
  SUBMIT zcnmmr0029
    WITH SELECTION-TABLE lt_selscr
    AND RETURN.

  SELECT *
    FROM zcnmmt0061
    INTO TABLE @DATA(lt_0061)
   WHERE ebeln = @pv_po
     AND ( ( zdatum = @lv_run_datum AND zuzeit >= @lv_run_uzeit )
        OR zdatum > @lv_run_datum ).
  SORT lt_0061 BY zdatum DESCENDING zuzeit DESCENDING.

  SELECT ebelp, matnr, meins
    FROM ekpo
    INTO TABLE @lt_po_m
   WHERE ebeln = @pv_po.

  LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<fs_new>) WHERE status = '2'.
    CLEAR: lv_ebelp, lv_matnr, lv_meins, lv_hit, lv_has_gr, lv_has_ibd,
           lv_ibd, lv_msg_gr, lv_msg_ibd.
    lv_ebelp = <fs_new>-posnr.
    lv_matnr = <fs_new>-matnr.
    lv_meins = <fs_new>-kmein.
    PERFORM frm_lp_norm CHANGING lv_ebelp lv_matnr lv_meins.

    LOOP AT lt_0061 INTO ls_0061.
      READ TABLE lt_po_m INTO ls_po_m
        WITH KEY ebelp = ls_0061-ebelp.
      IF sy-subrc <> 0 OR ls_po_m-matnr <> lv_matnr.
        CONTINUE.
      ENDIF.
      lv_hit = 'X'.
      IF ls_0061-mblnr IS NOT INITIAL.
        lv_has_gr = 'X'.
      ELSEIF ls_0061-vbeln IS NOT INITIAL.
        lv_has_ibd = 'X'.
        lv_ibd     = ls_0061-vbeln.
        lv_msg_gr  = ls_0061-message.
      ELSE.
        lv_msg_ibd = ls_0061-message.
      ENDIF.
    ENDLOOP.

    IF lv_hit <> 'X'.
      <fs_new>-status  = 'E'.
      <fs_new>-message = |[运行]0029未产出物料 { <fs_new>-matnr } 的结果, 下轮重试|.
    ELSEIF lv_has_gr = 'X'.
      <fs_new>-status = 'S'.
      CLEAR <fs_new>-message.
    ELSEIF lv_has_ibd = 'X'.
      <fs_new>-status  = 'E'.
      <fs_new>-message = |[收货]收货失败(IBD { lv_ibd }, 下轮从收货步骤重试): { lv_msg_gr }|.
    ELSE.
      <fs_new>-status  = 'E'.
      <fs_new>-message = |[建IBD]创建内向交货单失败: { lv_msg_ibd }|.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_gr_retry  GR retry (from 0029 GR part, input = existing IBD)
*&   failed rows with an IBD in LIPS only redo WS_DELIVERY_UPDATE
*&---------------------------------------------------------------------*
FORM frm_lp_gr_retry CHANGING cs_0060 TYPE zcnmmt0060.

  DATA:
    ls_vbkok TYPE vbkok,
    lt_vbpok TYPE TABLE OF vbpok,
    ls_vbpok TYPE vbpok,
    lt_prott TYPE TABLE OF prott,
    ls_prott TYPE prott,
    lv_error TYPE xfeld,
    lv_msg   TYPE char200,
    lv_msgtx TYPE char220,
    lv_po    TYPE ebeln,
    lv_ibd   TYPE lips-vbeln,
    lv_ibdp  TYPE lips-posnr,
    lv_posnr TYPE zcnmmt0060-posnr.

  PERFORM frm_lp_po_of USING cs_0060 CHANGING lv_po.
  CLEAR lv_posnr.
  PERFORM frm_lp_ibd_of USING lv_po lv_posnr
                        CHANGING lv_ibd lv_ibdp.
  IF lv_ibd IS INITIAL.
    cs_0060-status  = 'E'.
    cs_0060-message = |[收货]PO { lv_po } 无内向交货单, 无法重试收货|.
    RETURN.
  ENDIF.

  SELECT SINGLE wbstk
    FROM likp
    INTO @DATA(lv_wbstk)
   WHERE vbeln = @lv_ibd.
  IF lv_wbstk = 'C'.
    cs_0060-status = 'S'.
    CLEAR cs_0060-message.
    RETURN.
  ENDIF.

  SELECT vbeln, posnr, matnr, werks, lfimg, meins
    FROM lips
    INTO TABLE @DATA(lt_lips)
   WHERE vbeln = @lv_ibd.
  IF lt_lips IS INITIAL.
    cs_0060-status  = 'E'.
    cs_0060-message = |[收货]IBD { lv_ibd } 无行项目, 无法重试收货|.
    RETURN.
  ENDIF.

* HEADER
  ls_vbkok-vbeln_vl = lv_ibd.
  ls_vbkok-wabuc    = 'X'.
* ITEM
  LOOP AT lt_lips INTO DATA(ls_lips).
    CLEAR ls_vbpok.
    ls_vbpok-vbeln_vl = ls_lips-vbeln.    "IBD no
    ls_vbpok-posnr_vl = ls_lips-posnr.    "IBD item
    ls_vbpok-vbeln    = ls_lips-vbeln.
    ls_vbpok-posnn    = ls_lips-posnr.
    ls_vbpok-matnr    = ls_lips-matnr.
    ls_vbpok-werks    = ls_lips-werks.
    ls_vbpok-lfimg    = ls_lips-lfimg.
    ls_vbpok-meins    = ls_lips-meins.
    ls_vbpok-hsdat    = sy-datum.         "production date
    APPEND ls_vbpok TO lt_vbpok.
  ENDLOOP.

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
    CLEAR lv_msg.
    LOOP AT lt_prott INTO ls_prott WHERE msgty CA 'EA'.
      MESSAGE ID ls_prott-msgid TYPE ls_prott-msgty NUMBER ls_prott-msgno
           WITH ls_prott-msgv1 ls_prott-msgv2
                ls_prott-msgv3 ls_prott-msgv4
           INTO lv_msgtx.
      lv_msg = |{ lv_msg }{ lv_msgtx }|.
    ENDLOOP.
    cs_0060-status  = 'E'.
    cs_0060-message = |[收货]收货重试失败: { lv_msg }|.
  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.
    WAIT UP TO 2 SECONDS.
    cs_0060-status = 'S'.
    CLEAR cs_0060-message.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_send_mail  LP DN error mail
*&   same mechanism as frm_send_mail: ZSCM_SEND_EMAIL + template ZMM0008
*&   + tab XLS attach + zcnmmt0011 recipients; own subject + 12 columns;
*&   group by plant (matched PO plant, fallback p_bukrs)
*&---------------------------------------------------------------------*
FORM frm_lp_send_mail TABLES pt_upd STRUCTURE zcnmmt0060.

  TYPES: BEGIN OF ty_lp,
           werks   TYPE werks_d,
           vbeln   TYPE zcnmmt0060-vbeln,
           posnr   TYPE zcnmmt0060-posnr,
           pkgmat  TYPE zcnmmt0060-pspid_s,
           pkgpo   TYPE zcnmmt0060-ebeln,
           ebeln   TYPE zcnmmt0060-ebeln,
           ebelp   TYPE zcnmmt0060-posnr,      "DN line
           matnr   TYPE zcnmmt0060-matnr,
           lfimg   TYPE zcnmmt0060-lfimg,
           kmein   TYPE zcnmmt0060-kmein,
           message TYPE zcnmmt0060-message,
           zibdn   TYPE lips-vbeln,
           zibdp   TYPE lips-posnr,
           zdatum  TYPE zcnmmt0060-zdatum,
           zuzeit  TYPE zcnmmt0060-zuzeit,
         END OF ty_lp.

  DATA:
    lt_lp      TYPE STANDARD TABLE OF ty_lp,
    ls_lp      TYPE ty_lp,
    lt_po      TYPE STANDARD TABLE OF ebeln,
    lt_attach  TYPE wlftt_mail_attachment,
    ls_attach  TYPE wlfs_mail_attachment,
    lt_recipt  TYPE rsra_t_mail_recipient,
    ls_recipt  TYPE rsra_s_mail_recipient,
    lt_solix   TYPE solix_tab,
    lv_size    TYPE so_obj_len,
    lv_objtxts TYPE c,
    lv_string  TYPE string,
    lv_item    TYPE string,
    lv_lfimg   TYPE string,                    "QUAN -> string for CONCATENATE
    lv_time    TYPE string,                    "template result for CONCATENATE
    lv_des     TYPE char50,
    lv_sender  TYPE char50,
    lv_name    TYPE char60,
    lv_po      TYPE ebeln,
    lv_ibd     TYPE lips-vbeln,
    lv_ibdp    TYPE lips-posnr.

  CONSTANTS: c_objtp TYPE so_obj_tp VALUE 'XLS'.

* -- LP error rows of this run only (original mail gated, no double mail)
  LOOP AT pt_upd INTO DATA(ls_upd) WHERE status = 'E'
                                   AND pspid_s <> space
                                   AND pspid_s NS '/'.
    CLEAR: ls_lp, lv_po, lv_ibd, lv_ibdp.
    MOVE-CORRESPONDING ls_upd TO ls_lp.
    ls_lp-pkgmat = ls_upd-pspid_s.
    ls_lp-pkgpo  = ls_upd-ebeln.
    ls_lp-ebelp  = ls_upd-posnr.    "PO line = DN line
    ls_lp-werks  = p_bukrs.         "fallback plant for rows without PO
    PERFORM frm_lp_po_of USING ls_upd CHANGING lv_po.
    PERFORM frm_lp_ibd_of USING lv_po ls_upd-posnr
                          CHANGING lv_ibd lv_ibdp.
    ls_lp-zibdn = lv_ibd.
    ls_lp-zibdp = lv_ibdp.
    APPEND ls_lp TO lt_lp.
  ENDLOOP.
  CHECK lt_lp IS NOT INITIAL.

* -- plant of matched PO lines
  LOOP AT lt_lp INTO ls_lp WHERE ebeln IS NOT INITIAL.
    APPEND ls_lp-ebeln TO lt_po.
  ENDLOOP.
  SORT lt_po ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_po.
  IF lt_po IS NOT INITIAL.
    SELECT ebeln, werks
      FROM ekpo
      INTO TABLE @DATA(lt_werks)
       FOR ALL ENTRIES IN @lt_po
     WHERE ebeln = @lt_po-table_line.
    LOOP AT lt_lp ASSIGNING FIELD-SYMBOL(<fs_lp>).
      READ TABLE lt_werks INTO DATA(ls_werks)
        WITH KEY ebeln = <fs_lp>-ebeln.
      IF sy-subrc = 0.
        <fs_lp>-werks = ls_werks-werks.
      ENDIF.
    ENDLOOP.
  ENDIF.

  SORT lt_lp BY werks vbeln posnr.

  LOOP AT lt_lp ASSIGNING FIELD-SYMBOL(<fs_g>) GROUP BY ( werks = <fs_g>-werks ).

*   attachment header (12 columns)
    CLEAR lv_string.
    CONCATENATE 'DN号' 'DN行' '散件包物料号' '散件包PO号' 'PO行' '物料'
                '数量' '单位' '步骤及错误原文' 'IBD号' 'IBD行'
                '处理时间'
      INTO lv_string SEPARATED BY cl_bcs_convert=>gc_tab.
*   attachment items
    LOOP AT GROUP <fs_g> INTO DATA(ls_m).
      lv_lfimg = |{ ls_m-lfimg }|.
      lv_time  = |{ ls_m-zdatum } { ls_m-zuzeit TIME = ISO }|.
      CONCATENATE ls_m-vbeln  ls_m-posnr  ls_m-pkgmat ls_m-pkgpo
                  ls_m-ebelp  ls_m-matnr  lv_lfimg     ls_m-kmein
                  ls_m-message
                  ls_m-zibdn  ls_m-zibdp  lv_time
        INTO lv_item SEPARATED BY cl_bcs_convert=>gc_tab.
      CONCATENATE lv_string cl_bcs_convert=>gc_crlf lv_item INTO lv_string.
    ENDLOOP.

    TRY.
        cl_bcs_convert=>string_to_solix(
          EXPORTING
            iv_string   = lv_string
            iv_codepage = '4103'      "suitable for ms excel, leave empty
            iv_add_bom  = 'X'         "for other doc types
          IMPORTING
            et_solix  = lt_solix
            ev_size   = lv_size ).
      CATCH cx_bcs.
        MESSAGE e445(so).
    ENDTRY.

*   recipients: same table as original mail, maintained per plant
    SELECT * FROM zcnmmt0011
      INTO TABLE @DATA(lt_sender)
     WHERE itype EQ 'MM'
       AND zobjcode EQ 'ZMM0620'
       AND werks EQ @<fs_g>-werks.
    IF sy-subrc NE 0.
      CONTINUE.
    ENDIF.
    CLEAR lt_recipt.
    LOOP AT lt_sender INTO DATA(ls_sender).
      ls_recipt-recipient = ls_sender-smtp_addr.
      APPEND ls_recipt TO lt_recipt.
    ENDLOOP.

*   subject: plant + LP text + date
    CONCATENATE <fs_g>-werks
                '散件DN入库处理异常'
                '_' sy-datum
      INTO lv_des.
*   attachment name
    CONCATENATE 'ERROR_'
                'ZCNMMR0028_LP'      "LP processing
                '_' sy-datum
                sy-uzeit
      INTO lv_name.

    CLEAR: lt_attach.
    lt_attach = VALUE #( (
        binary_content = lt_solix
        type           = c_objtp
        description    = lv_name
        filename       = |{ lv_name }.XLS|
        binary_size    = lv_size
        ) ).

    SELECT SINGLE smtp_addr
      INTO lv_sender
      FROM adr6 AS a
     INNER JOIN usr21 AS b
        ON a~addrnumber =  b~addrnumber
       AND a~persnumber =  b~persnumber
      WHERE b~bname =  sy-uname.
    IF lv_sender IS INITIAL.
      lv_sender = 'NOREPLY@ENVISION-AESC.COM'.
    ENDIF.
    CALL FUNCTION 'ZSCM_SEND_EMAIL'
      EXPORTING
        iv_subject      = lv_des
        iv_sender       = lv_sender
        iv_template     = 'ZMM0008' "template - SMW0
        it_recipient    = lt_recipt
        it_attachment   = lt_attach
      CHANGING
        cv_message_text = lv_objtxts.
*   phase 2: log send failure (lv_objtxts), resend mail only

    CLEAR: lv_string, lt_sender, lt_recipt,
           lv_sender, lt_solix, lv_size, lv_des, lv_name.

  ENDLOOP.

ENDFORM.
