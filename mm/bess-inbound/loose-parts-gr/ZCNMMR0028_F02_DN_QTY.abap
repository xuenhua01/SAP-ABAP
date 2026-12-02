*&---------------------------------------------------------------------*
*& Include          ZCNMMR0028_F02
*&---------------------------------------------------------------------*
*& Loose parts (LP) goods receipt, v0.3:
*&   PSPID_S has '/' -> standard (F01). No slash -> LP, value = package material.
*&   Find PO by original PSPID_S on EKKO-SUBMI (one package, one valid PO).
*&   DN vs PO matched by MATNR+UoM totals, not line-to-line. DN qty <= open PO qty.
*&   Partial GR allowed. Whole PO blocked only if all ELIKZ=X or all deleted.
*&   ZCNMMR0029 is never changed. LP does not SUBMIT 0029: 0029 always
*&   creates IBD with EKPO-MENGE (full PO line). F02 creates IBD + GR
*&   with the incoming DN quantity allocated onto open PO lines.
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

* -- 2 one IBD+GR per PO, quantity = DN (not EKPO-MENGE / 0029)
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
*& Form frm_lp_submit_one
*&   Create IBD + GR for one package PO. Quantity = DN, not EKPO-MENGE.
*&   ZCNMMR0029 is not called (it always posts the full PO line).
*&---------------------------------------------------------------------*
FORM frm_lp_submit_one USING pv_po TYPE ebeln
                       CHANGING ct_lines LIKE gt_zcnmmt0060.

  TYPES: BEGIN OF ty_qty,
           matnr TYPE matnr,
           meins TYPE meins,
           qty   TYPE menge_d,
         END OF ty_qty,
         BEGIN OF ty_gr,
           ebeln TYPE ebeln,
           ebelp TYPE ebelp,
           wemng TYPE menge_d,
         END OF ty_gr,
         BEGIN OF ty_req,
           ebelp TYPE ebelp,
           matnr TYPE matnr,
           meins TYPE meins,
           menge TYPE menge_d,
           werks TYPE werks_d,
           lgort TYPE lgort_d,
         END OF ty_req,
         BEGIN OF ty_ser,
           matnr TYPE matnr,
           sernr TYPE zcnmmt0060_i-sernr,
           used  TYPE xfeld,
         END OF ty_ser.

  DATA:
    lt_dn_q     TYPE STANDARD TABLE OF ty_qty,
    lt_dn_left  TYPE STANDARD TABLE OF ty_qty,
    ls_qty      TYPE ty_qty,
    ls_left     TYPE ty_qty,
    lt_ekpo     TYPE STANDARD TABLE OF ekpo,
    ls_ekpo     TYPE ekpo,
    lt_eket     TYPE STANDARD TABLE OF ty_gr,
    lt_eket_raw TYPE STANDARD TABLE OF ty_gr,
    ls_eket     TYPE ty_gr,
    lt_req      TYPE STANDARD TABLE OF ty_req,
    ls_req      TYPE ty_req,
    lt_ser      TYPE STANDARD TABLE OF ty_ser,
    ls_ser      TYPE ty_ser,
    ls_line     TYPE zcnmmt0060,
    ls_0060_i   TYPE zcnmmt0060_i,
    lv_ebelp    TYPE ebelp,
    lv_matnr    TYPE matnr,
    lv_meins    TYPE meins,
    lv_wemng    TYPE eket-wemng,
    lv_open     TYPE menge_d,
    lv_take     TYPE menge_d,
    lv_need     TYPE menge_d,
    lv_tabix    TYPE sy-tabix,
    lv_idx      TYPE sy-tabix,
    lv_msg      TYPE char200,
    lv_ibd      TYPE vbeln_vl,
    lv_ok       TYPE xfeld,
    lv_bdc_err  TYPE char1,
    lt_ibd      TYPE STANDARD TABLE OF vbeln_vl.

  DATA:
    lt_request TYPE TABLE OF bapideliciousrequest,
    ls_request TYPE bapideliciousrequest,
    lt_created TYPE TABLE OF bapideliciouscreateditems,
    ls_created TYPE bapideliciouscreateditems,
    lt_serial  TYPE TABLE OF bapiobdlvitmserno,
    ls_serial  TYPE bapiobdlvitmserno,
    lt_return  TYPE TABLE OF bapiret2,
    ls_return  TYPE bapiret2.

  FIELD-SYMBOLS:
    <fs_new> TYPE zcnmmt0060.

* DN quantity by material + UoM
  LOOP AT ct_lines INTO ls_line.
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
  lt_dn_left = lt_dn_q.

  SELECT *
    FROM ekpo
    INTO TABLE lt_ekpo
   WHERE ebeln = pv_po.

  SELECT ebeln ebelp wemng
    FROM eket
    INTO TABLE lt_eket_raw
   WHERE ebeln = pv_po.
  LOOP AT lt_eket_raw INTO ls_eket.
    COLLECT ls_eket INTO lt_eket.
  ENDLOOP.

* Allocate DN qty onto open PO lines (same material + UoM, earlier ebelp first)
  SORT lt_ekpo BY ebelp.
  LOOP AT lt_ekpo INTO ls_ekpo
    WHERE loekz IS INITIAL
      AND elikz <> 'X'.
    CLEAR: lv_ebelp, lv_matnr, lv_meins, lv_wemng, lv_open, lv_take, ls_left.
    lv_ebelp = ls_ekpo-ebelp.
    lv_matnr = ls_ekpo-matnr.
    lv_meins = ls_ekpo-meins.
    PERFORM frm_lp_norm CHANGING lv_ebelp lv_matnr lv_meins.
    READ TABLE lt_eket INTO ls_eket
      WITH KEY ebeln = ls_ekpo-ebeln
               ebelp = ls_ekpo-ebelp.
    IF sy-subrc = 0.
      lv_wemng = ls_eket-wemng.
    ENDIF.
    lv_open = ls_ekpo-menge - lv_wemng.
    IF lv_open <= 0.
      CONTINUE.
    ENDIF.
    READ TABLE lt_dn_left INTO ls_left
      WITH KEY matnr = lv_matnr
               meins = lv_meins.
    lv_idx = sy-tabix.
    IF sy-subrc <> 0 OR ls_left-qty <= 0.
      CONTINUE.
    ENDIF.
    IF ls_left-qty < lv_open.
      lv_take = ls_left-qty.
    ELSE.
      lv_take = lv_open.
    ENDIF.
    CLEAR ls_req.
    ls_req-ebelp = ls_ekpo-ebelp.
    ls_req-matnr = lv_matnr.
    ls_req-meins = lv_meins.
    ls_req-menge = lv_take.
    ls_req-werks = ls_ekpo-werks.
    ls_req-lgort = ls_ekpo-lgort.
    APPEND ls_req TO lt_req.
    ls_left-qty = ls_left-qty - lv_take.
    MODIFY lt_dn_left FROM ls_left INDEX lv_idx.
  ENDLOOP.

  LOOP AT lt_dn_left INTO ls_left WHERE qty > 0.
    lv_msg = |[建IBD]物料 { ls_left-matnr } 无法按DN数量分配到散件PO行|.
    PERFORM frm_lp_mark_all USING lv_msg CHANGING ct_lines.
    RETURN.
  ENDLOOP.
  IF lt_req IS INITIAL.
    lv_msg = |[建IBD]DN数量未能分配到散件PO行|.
    PERFORM frm_lp_mark_all USING lv_msg CHANGING ct_lines.
    RETURN.
  ENDIF.

* Serials of this DN, later attached to the PO line that took the qty
  IF ct_lines IS NOT INITIAL.
    SELECT *
      FROM zcnmmt0060_i
      INTO TABLE @DATA(lt_0060_i)
       FOR ALL ENTRIES IN @ct_lines
     WHERE vbeln = @ct_lines-vbeln
       AND posnr = @ct_lines-posnr.
    LOOP AT ct_lines INTO ls_line.
      CLEAR: lv_ebelp, lv_matnr, lv_meins.
      lv_ebelp = ls_line-posnr.
      lv_matnr = ls_line-matnr.
      lv_meins = ls_line-kmein.
      PERFORM frm_lp_norm CHANGING lv_ebelp lv_matnr lv_meins.
      LOOP AT lt_0060_i INTO ls_0060_i
        WHERE vbeln = ls_line-vbeln
          AND posnr = ls_line-posnr.
        CLEAR ls_ser.
        ls_ser-matnr = lv_matnr.
        ls_ser-sernr = ls_0060_i-sernr.
        APPEND ls_ser TO lt_ser.
      ENDLOOP.
    ENDLOOP.
  ENDIF.

  LOOP AT lt_req INTO ls_req.
    lv_tabix = sy-tabix.
    CLEAR ls_request.
    ls_request-id                 = lv_tabix.
    ls_request-document_type      = 'B'.
    ls_request-document_numb      = pv_po.
    ls_request-document_item      = ls_req-ebelp.
    ls_request-quantity_base__uom = ls_req-menge.   "DN qty, not EKPO-MENGE
    ls_request-plant              = ls_req-werks.
    ls_request-stge_loc           = ls_req-lgort.
    ls_request-delivery_date      = sy-datum.
    APPEND ls_request TO lt_request.

    lv_need = ls_req-menge.
    LOOP AT lt_ser INTO ls_ser
      WHERE matnr = ls_req-matnr
        AND used  = space.
      IF lv_need <= 0.
        EXIT.
      ENDIF.
      CLEAR ls_serial.
      ls_serial-ref_doc    = pv_po.
      ls_serial-ref_doc_it = ls_req-ebelp.
      ls_serial-serialno   = ls_ser-sernr.
      APPEND ls_serial TO lt_serial.
      ls_ser-used = 'X'.
      MODIFY lt_ser FROM ls_ser.
      lv_need = lv_need - 1.
    ENDLOOP.
  ENDLOOP.

  CALL FUNCTION 'BAPI_DELIVERYPROCESSING_EXEC'
    TABLES
      request        = lt_request
      createditems   = lt_created
      return         = lt_return
      item_serial_no = lt_serial.

  CLEAR lv_msg.
  LOOP AT lt_return INTO ls_return WHERE type CA 'EAX'.
    MESSAGE ID ls_return-id TYPE ls_return-type NUMBER ls_return-number
      INTO DATA(lv_msg_bapi)
      WITH ls_return-message_v1 ls_return-message_v2
           ls_return-message_v3 ls_return-message_v4.
    lv_msg = |{ lv_msg }/{ lv_msg_bapi }|.
  ENDLOOP.

  IF lv_msg IS NOT INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    lv_msg = |[建IBD]创建内向交货单失败: { lv_msg }|.
    PERFORM frm_lp_mark_all USING lv_msg CHANGING ct_lines.
    PERFORM frm_lp_write_0061 USING pv_po space lv_msg lt_req.
    RETURN.
  ENDIF.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.

  CLEAR lt_ibd.
  LOOP AT lt_created INTO ls_created.
    CHECK ls_created-document_numb IS NOT INITIAL.
    APPEND ls_created-document_numb TO lt_ibd.
  ENDLOOP.
  SORT lt_ibd.
  DELETE ADJACENT DUPLICATES FROM lt_ibd.
  READ TABLE lt_ibd INTO lv_ibd INDEX 1.
  IF lv_ibd IS INITIAL.
    lv_msg = |[建IBD]BAPI未返回内向交货单号|.
    PERFORM frm_lp_mark_all USING lv_msg CHANGING ct_lines.
    PERFORM frm_lp_write_0061 USING pv_po space lv_msg lt_req.
    RETURN.
  ENDIF.

  LOOP AT lt_ibd INTO lv_ibd.
    CLEAR: lv_bdc_err, lv_ok, lv_msg.
    PERFORM frm_lp_bdc_hsdat USING lv_ibd
                             CHANGING lv_bdc_err lv_msg.
    PERFORM frm_lp_gr_one_ibd USING lv_ibd
                              CHANGING lv_ok lv_msg.
    IF lv_ok <> 'X'.
      lv_msg = |[收货]收货失败(IBD { lv_ibd }, 下轮从收货步骤重试): { lv_msg }|.
      PERFORM frm_lp_mark_all USING lv_msg CHANGING ct_lines.
      PERFORM frm_lp_write_0061 USING pv_po lv_ibd lv_msg lt_req.
      RETURN.
    ENDIF.
  ENDLOOP.

  LOOP AT ct_lines ASSIGNING <fs_new>.
    <fs_new>-status = 'S'.
    CLEAR <fs_new>-message.
  ENDLOOP.
  PERFORM frm_lp_write_0061 USING pv_po lv_ibd space lt_req.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_mark_all
*&---------------------------------------------------------------------*
FORM frm_lp_mark_all USING pv_msg TYPE char200
                     CHANGING ct_dn LIKE gt_zcnmmt0060.
  FIELD-SYMBOLS <fs_a> TYPE zcnmmt0060.
  LOOP AT ct_dn ASSIGNING <fs_a>.
    <fs_a>-status  = 'E'.
    <fs_a>-message = pv_msg.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_write_0061  log IBD/GR like 0029, without calling 0029
*&---------------------------------------------------------------------*
FORM frm_lp_write_0061 USING pv_po TYPE ebeln
                             pv_ibd TYPE vbeln_vl
                             pv_msg TYPE char200
                             pt_req TYPE STANDARD TABLE.

  DATA:
    ls_0061  TYPE zcnmmt0061,
    lt_0061  TYPE STANDARD TABLE OF zcnmmt0061,
    lv_mblnr TYPE mblnr,
    lv_mjahr TYPE mjahr,
    lv_zeile TYPE zeile,
    ls_ekbe  TYPE ekbe.

  FIELD-SYMBOLS:
    <fs_r>    TYPE any,
    <fs_ebelp> TYPE ebelp.

  IF pv_ibd IS NOT INITIAL.
    SELECT *
      FROM ekbe
      INTO TABLE @DATA(lt_ekbe)
     WHERE ( bwart = 'Z07' OR bwart = '101' )
       AND vbeln_st = @pv_ibd.
    SORT lt_ekbe BY belnr DESCENDING gjahr DESCENDING.
    READ TABLE lt_ekbe INTO ls_ekbe INDEX 1.
    IF sy-subrc = 0.
      lv_mblnr = ls_ekbe-belnr.
      lv_mjahr = ls_ekbe-gjahr.
      lv_zeile = ls_ekbe-buzei.
    ENDIF.
  ENDIF.

  LOOP AT pt_req ASSIGNING <fs_r>.
    UNASSIGN <fs_ebelp>.
    ASSIGN COMPONENT 'EBELP' OF STRUCTURE <fs_r> TO <fs_ebelp>.
    CLEAR ls_0061.
    ls_0061-ebeln   = pv_po.
    IF <fs_ebelp> IS ASSIGNED.
      ls_0061-ebelp = <fs_ebelp>.
    ENDIF.
    ls_0061-vbeln   = pv_ibd.
    ls_0061-mblnr   = lv_mblnr.
    ls_0061-mjahr   = lv_mjahr.
    ls_0061-zeile   = lv_zeile.
    ls_0061-message = pv_msg.
    ls_0061-zdatum  = sy-datum.
    ls_0061-zuzeit  = sy-uzeit.
    ls_0061-zuname  = sy-uname.
    APPEND ls_0061 TO lt_0061.
  ENDLOOP.
  IF lt_0061 IS INITIAL.
    CLEAR ls_0061.
    ls_0061-ebeln   = pv_po.
    ls_0061-vbeln   = pv_ibd.
    ls_0061-mblnr   = lv_mblnr.
    ls_0061-mjahr   = lv_mjahr.
    ls_0061-message = pv_msg.
    ls_0061-zdatum  = sy-datum.
    ls_0061-zuzeit  = sy-uzeit.
    ls_0061-zuname  = sy-uname.
    APPEND ls_0061 TO lt_0061.
  ENDIF.
  MODIFY zcnmmt0061 FROM TABLE lt_0061.
  COMMIT WORK AND WAIT.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_gr_retry  GR every open IBD of this PO (qty already on LIPS)
*&---------------------------------------------------------------------*
FORM frm_lp_gr_retry CHANGING cs_0060 TYPE zcnmmt0060.

  DATA:
    lv_po    TYPE ebeln,
    lv_ibd   TYPE lips-vbeln,
    lv_ok    TYPE xfeld,
    lv_msg   TYPE char200,
    lv_any   TYPE xfeld,
    lv_fail  TYPE xfeld,
    lt_ibd   TYPE STANDARD TABLE OF lips-vbeln.

  PERFORM frm_lp_po_of USING cs_0060 CHANGING lv_po.
  SELECT vbeln
    FROM lips
    INTO TABLE lt_ibd
   WHERE vgbel = lv_po.
  SORT lt_ibd.
  DELETE ADJACENT DUPLICATES FROM lt_ibd.
  IF lt_ibd IS INITIAL.
    cs_0060-status  = 'E'.
    cs_0060-message = |[收货]PO { lv_po } 无内向交货单, 无法重试收货|.
    RETURN.
  ENDIF.

  LOOP AT lt_ibd INTO lv_ibd.
    CLEAR: lv_ok, lv_msg.
    lv_any = 'X'.
    PERFORM frm_lp_gr_one_ibd USING lv_ibd
                              CHANGING lv_ok lv_msg.
    IF lv_ok <> 'X'.
      lv_fail = 'X'.
      cs_0060-status  = 'E'.
      cs_0060-message = |[收货]收货重试失败(IBD { lv_ibd }): { lv_msg }|.
    ENDIF.
  ENDLOOP.

  IF lv_fail <> 'X' AND lv_any = 'X'.
    cs_0060-status = 'S'.
    CLEAR cs_0060-message.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_gr_one_ibd  WS_DELIVERY_UPDATE, quantity = LIPS-LFIMG
*&---------------------------------------------------------------------*
FORM frm_lp_gr_one_ibd USING pv_ibd TYPE lips-vbeln
                       CHANGING cv_ok TYPE xfeld
                                cv_msg TYPE char200.

  TYPES: BEGIN OF ty_lips,
           vbeln TYPE lips-vbeln,
           posnr TYPE lips-posnr,
           matnr TYPE lips-matnr,
           werks TYPE lips-werks,
           lfimg TYPE lips-lfimg,
           meins TYPE lips-meins,
         END OF ty_lips.

  DATA:
    ls_vbkok TYPE vbkok,
    lt_vbpok TYPE TABLE OF vbpok,
    ls_vbpok TYPE vbpok,
    lt_prott TYPE TABLE OF prott,
    ls_prott TYPE prott,
    lt_lips  TYPE STANDARD TABLE OF ty_lips,
    ls_lips  TYPE ty_lips,
    lv_error TYPE xfeld,
    lv_wbstk TYPE likp-wbstk,
    lv_msgtx TYPE char220.

  CLEAR: cv_ok, cv_msg.
  CHECK pv_ibd IS NOT INITIAL.

  SELECT SINGLE wbstk
    FROM likp
    INTO lv_wbstk
   WHERE vbeln = pv_ibd.
  IF lv_wbstk = 'C'.
    cv_ok = 'X'.
    RETURN.
  ENDIF.

  SELECT vbeln posnr matnr werks lfimg meins
    FROM lips
    INTO TABLE lt_lips
   WHERE vbeln = pv_ibd.
  IF lt_lips IS INITIAL.
    cv_msg = |IBD { pv_ibd } 无行项目|.
    RETURN.
  ENDIF.

  ls_vbkok-vbeln_vl = pv_ibd.
  ls_vbkok-wabuc    = 'X'.
  LOOP AT lt_lips INTO ls_lips.
    CLEAR ls_vbpok.
    ls_vbpok-vbeln_vl = ls_lips-vbeln.
    ls_vbpok-posnr_vl = ls_lips-posnr.
    ls_vbpok-vbeln    = ls_lips-vbeln.
    ls_vbpok-posnn    = ls_lips-posnr.
    ls_vbpok-matnr    = ls_lips-matnr.
    ls_vbpok-werks    = ls_lips-werks.
    ls_vbpok-lfimg    = ls_lips-lfimg.
    ls_vbpok-meins    = ls_lips-meins.
    ls_vbpok-hsdat    = sy-datum.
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
    LOOP AT lt_prott INTO ls_prott WHERE msgty CA 'EA'.
      MESSAGE ID ls_prott-msgid TYPE ls_prott-msgty NUMBER ls_prott-msgno
           WITH ls_prott-msgv1 ls_prott-msgv2
                ls_prott-msgv3 ls_prott-msgv4
           INTO lv_msgtx.
      cv_msg = |{ cv_msg }{ lv_msgtx }|.
    ENDLOOP.
    RETURN.
  ENDIF.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.
  WAIT UP TO 2 SECONDS.
  cv_ok = 'X'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_lp_bdc_hsdat  VL32N production date, same as 0029, local copy
*&---------------------------------------------------------------------*
FORM frm_lp_bdc_hsdat USING uv_vbeln TYPE vbeln_vl
                      CHANGING cv_err TYPE char1
                               cv_message TYPE char200.

  DATA: lt_bdc    TYPE TABLE OF bdcdata,
        lt_bdcmsg TYPE TABLE OF bdcmsgcoll,
        lt_posnr  TYPE TABLE OF lips-posnr,
        ls_bdcmsg TYPE bdcmsgcoll,
        lv_zls    TYPE char2,
        lv_msgtxt TYPE char220,
        lv_mode   TYPE ctu_mode,
        lv_update TYPE ctu_update,
        lv_posnr  TYPE lips-posnr.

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

  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '4104' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_CURSOR' fval = 'LIKP-VBELN' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=ENT2' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'LIKP-VBELN' fval = uv_vbeln ) TO lt_bdc.

  LOOP AT lt_posnr INTO lv_posnr.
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

  APPEND VALUE bdcdata( program = 'SAPMV50A' dynpro = '1000' dynbegin = 'X' ) TO lt_bdc.
  APPEND VALUE bdcdata( fnam = 'BDC_OKCODE' fval = '=SICH_T' ) TO lt_bdc.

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
