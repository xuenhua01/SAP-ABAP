*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0035_F01
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form frm_run
*&---------------------------------------------------------------------*
*& 读配置和有效价格，同一物料取最低价，加成后建信息记录
*&---------------------------------------------------------------------*
FORM frm_run.

  DATA: lv_val TYPE zcnmmcp01-value1,
        lv_txt TYPE string.

  CLEAR: gv_plant, gv_lifnr, gv_tax, gv_mail, gv_ratio, gv_decode, gv_standqu, gv_plandel,
         gv_seq, gv_ok, gv_err,
         gt_matnr, gt_comp, gt_price, gt_out, gt_err.

  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INPLANT'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL AND strlen( lv_val ) <= 4.
      gv_plant = lv_val.
    ENDIF.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INVENDOR'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING
          input  = lv_val
        IMPORTING
          output = gv_lifnr.
    ENDIF.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INTAXCODE'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    gv_tax = lv_val.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO gv_mail
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INMAILINFO'
     AND rec_no    = '00000001'.
  IF sy-subrc <> 0.
    CLEAR gv_mail.
  ENDIF.
  CONDENSE gv_mail NO-GAPS.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INPRIRATIO'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL.
      gv_ratio = lv_val.
    ENDIF.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'INDECODE'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL.
      gv_decode = lv_val.
    ENDIF.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'STANDQU'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL.
      gv_standqu = lv_val.
    ENDIF.
  ENDIF.

  CLEAR lv_val.
  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0035'
     AND sele_key  = 'PLANDEL'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL.
      gv_plandel = lv_val.
    ENDIF.
  ENDIF.

  SELECT MAX( seq )
    FROM zcnmmt0034log
    INTO gv_seq.

  WRITE: / '动力工厂', p_werks, '能源工厂', gv_plant, '日期', p_datum,
           '加成%', gv_ratio.

  IF gv_plant IS INITIAL.
    CONCATENATE '动力工厂' p_werks '未配置能源工厂(INPLANT)'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING '' '' '' 'E001' lv_txt.
    PERFORM frm_end.
    RETURN.
  ENDIF.

  IF gv_lifnr IS INITIAL.
    CONCATENATE '动力工厂' p_werks '未配置供应商(INVENDOR)'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING '' '' '' 'E001' lv_txt.
    PERFORM frm_end.
    RETURN.
  ENDIF.

  IF gv_decode <= 0.
    CONCATENATE '动力工厂' p_werks '未配置解密系数(INDECODE)'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING '' '' '' 'E001' lv_txt.
    PERFORM frm_end.
    RETURN.
  ENDIF.

  PERFORM frm_comp.
  IF gt_matnr IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E003' '没有未清散件包组件'.
    PERFORM frm_end.
    RETURN.
  ENDIF.

  SELECT *
    FROM zcnmmt0034
    INTO TABLE gt_price
    FOR ALL ENTRIES IN gt_matnr
   WHERE dlwrk = p_werks
     AND matnr = gt_matnr-table_line
     AND matnr IN s_matnr
     AND datef <= p_datum
     AND datet >= p_datum.
  IF gt_price IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E003' '没有有效价格'.
    PERFORM frm_end.
    RETURN.
  ENDIF.

  PERFORM frm_pick.
  PERFORM frm_save.
  PERFORM frm_end.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_comp
*&---------------------------------------------------------------------*
*& 与 34 相同：ZFLAG=S 的最新推送，用途 1 最大替代，预留未删除且未发货，一个包一条预留
*&---------------------------------------------------------------------*
FORM frm_comp.

  TYPES: BEGIN OF ty_log,
           zpackage TYPE matnr,
           werks    TYPE werks_d,
           ztsqr    TYPE zcnppt0024-ztsqr,
           ztssj    TYPE zcnppt0024-ztssj,
         END OF ty_log,
         BEGIN OF ty_pkg,
           zpackage TYPE matnr,
           werks    TYPE werks_d,
         END OF ty_pkg,
         BEGIN OF ty_alt,
           stlal TYPE stlal,
           stlnr TYPE stnum,
         END OF ty_alt,
         BEGIN OF ty_res,
           rsnum TYPE rsnum,
           rspos TYPE rspos,
           bdter TYPE bdter,
           aufnr TYPE aufnr,
         END OF ty_res,
         BEGIN OF ty_key,
           rsnum TYPE rsnum,
         END OF ty_key,
         BEGIN OF ty_auf,
           aufnr TYPE aufnr,
         END OF ty_auf,
         BEGIN OF ty_ps,
           psmng TYPE afpo-psmng,
         END OF ty_ps.

  DATA: lt_log   TYPE STANDARD TABLE OF ty_log,
        ls_log   TYPE ty_log,
        lt_alt   TYPE STANDARD TABLE OF ty_alt,
        ls_alt   TYPE ty_alt,
        lt_pkg   TYPE STANDARD TABLE OF ty_pkg,
        ls_pkg   TYPE ty_pkg,
        lt_scr   TYPE STANDARD TABLE OF matnr,
        lt_one   TYPE STANDARD TABLE OF matnr,
        lt_res   TYPE STANDARD TABLE OF ty_res,
        ls_res   TYPE ty_res,
        lt_key   TYPE SORTED TABLE OF ty_key WITH UNIQUE KEY rsnum,
        ls_key   TYPE ty_key,
        lt_auf   TYPE SORTED TABLE OF ty_auf WITH UNIQUE KEY aufnr,
        ls_auf   TYPE ty_auf,
        lt_ps    TYPE STANDARD TABLE OF ty_ps,
        lt_head  TYPE TABLE OF stko_api02,
        lt_stpo  TYPE STANDARD TABLE OF stpo_api02,
        ls_comp  TYPE ty_comp,
        lv_stlal TYPE stlal,
        lv_stlnr TYPE stnum,
        lv_date  TYPE char10,
        lv_n     TYPE i,
        lv_txt   TYPE string,
        lv_show  TYPE string,
        lv_wrk   TYPE string,
        lv_rs    TYPE string,
        lv_in    TYPE matnr,
        BEGIN OF ls_ex,
          matnr TYPE c LENGTH 40,
        END OF ls_ex,
        lt_ex LIKE STANDARD TABLE OF ls_ex.

  SELECT matnr_k AS zpackage, werks, ztsqr, ztssj
    FROM zcnppt0024
    INTO TABLE @lt_log
   WHERE matnr_k <> @space
     AND werks = @p_werks
     AND zflag = 'S'.
  IF lt_log IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E003' '没有预留'.
    RETURN.
  ENDIF.
  SORT lt_log BY zpackage ztsqr DESCENDING ztssj DESCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_log COMPARING zpackage.
  CLEAR lt_pkg.
  LOOP AT lt_log INTO ls_log.
    ls_pkg-zpackage = ls_log-zpackage.
    ls_pkg-werks    = ls_log-werks.
    APPEND ls_pkg TO lt_pkg.
  ENDLOOP.

  LOOP AT lt_pkg INTO ls_pkg.
    CLEAR: lv_stlal, lv_stlnr, lt_alt, lt_res, lt_key, lt_auf, lt_ps, lt_head, lt_stpo.
    lv_show = ls_pkg-zpackage.
    CONDENSE lv_show NO-GAPS.
    lv_wrk = ls_pkg-werks.
    CONDENSE lv_wrk NO-GAPS.

    SELECT stlal, stlnr
      FROM mast
      INTO TABLE @lt_alt
     WHERE matnr = @ls_pkg-zpackage
       AND werks = @ls_pkg-werks
       AND stlan = '1'.
    SORT lt_alt BY stlal DESCENDING.
    READ TABLE lt_alt INTO ls_alt INDEX 1.
    IF sy-subrc <> 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk
                  '单层有效BOM读取失败，请检查用途、替代和物料'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E003' lv_txt.
      CONTINUE.
    ENDIF.
    lv_stlal = ls_alt-stlal.
    lv_stlnr = ls_alt-stlnr.

    SELECT rsnum rspos bdter aufnr
      FROM resb
      INTO TABLE lt_res
     WHERE stlnr = lv_stlnr
       AND stlal = lv_stlal
       AND werks = ls_pkg-werks
       AND xloek = space
       AND kzear = space.
    LOOP AT lt_res INTO ls_res.
      IF ls_res-rsnum IS INITIAL.
        CONTINUE.
      ENDIF.
      ls_key-rsnum = ls_res-rsnum.
      INSERT ls_key INTO TABLE lt_key.
      IF ls_res-aufnr IS NOT INITIAL.
        ls_auf-aufnr = ls_res-aufnr.
        INSERT ls_auf INTO TABLE lt_auf.
      ENDIF.
    ENDLOOP.
    DESCRIBE TABLE lt_key LINES lv_n.
    IF lv_n = 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '没有预留'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E003' lv_txt.
      CONTINUE.
    ENDIF.
    IF lv_n > 1.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '预留不唯一'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E004' lv_txt.
      CONTINUE.
    ENDIF.

    WRITE p_datum TO lv_date.
    CALL FUNCTION 'CSAP_MAT_BOM_READ'
      EXPORTING
        material    = ls_pkg-zpackage
        plant       = ls_pkg-werks
        bom_usage   = '1'
        alternative = lv_stlal
        valid_from  = lv_date
      TABLES
        t_stko      = lt_head
        t_stpo      = lt_stpo
      EXCEPTIONS
        error       = 1
        OTHERS      = 2.
    IF sy-subrc <> 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk
                  '单层有效BOM读取失败，请检查用途、替代和物料'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E005' lv_txt.
      CONTINUE.
    ENDIF.
    CLEAR lt_one.
    LOOP AT lt_stpo INTO DATA(ls_stpo).
      IF ls_stpo-component IS INITIAL.
        CONTINUE.
      ENDIF.
      CLEAR lv_in.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = ls_stpo-component
        IMPORTING
          output = lv_in
        EXCEPTIONS
          OTHERS = 1.
      IF sy-subrc <> 0 OR lv_in IS INITIAL.
        lv_in = ls_stpo-component.
      ENDIF.
      IF lv_in IS INITIAL.
        CONTINUE.
      ENDIF.
      APPEND lv_in TO lt_one.
      READ TABLE gt_comp TRANSPORTING NO FIELDS
        WITH KEY matnr = lv_in.
      IF sy-subrc <> 0.
        CLEAR ls_comp.
        ls_comp-matnr = lv_in.
        ls_comp-zpackage = ls_pkg-zpackage.
        APPEND ls_comp TO gt_comp.
      ENDIF.
    ENDLOOP.
    IF lt_one IS INITIAL.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '有效BOM中没有组件物料行'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E005' lv_txt.
      CONTINUE.
    ENDIF.

    READ TABLE lt_key INTO ls_key INDEX 1.
    lv_rs = ls_key-rsnum.
    CONDENSE lv_rs NO-GAPS.
    IF lt_auf IS NOT INITIAL.
      SELECT psmng
        FROM afpo
        INTO TABLE lt_ps
        FOR ALL ENTRIES IN lt_auf
       WHERE aufnr = lt_auf-aufnr.
    ENDIF.
    DESCRIBE TABLE lt_ps LINES lv_n.
    IF lv_n > 1.
      CONCATENATE '散件包' lv_show '预留' lv_rs '一条预留多条订单'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E004' lv_txt.
      CONTINUE.
    ENDIF.
    APPEND LINES OF lt_one TO gt_matnr.
  ENDLOOP.

  SORT gt_matnr.
  DELETE ADJACENT DUPLICATES FROM gt_matnr.

  SELECT matnr
    FROM zmatfrven
    INTO TABLE lt_ex
   WHERE werks = p_werks
     AND sele_func = 'MATFRVEN'.
  LOOP AT lt_ex INTO ls_ex.
    CLEAR lv_in.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = ls_ex-matnr
      IMPORTING
        output = lv_in
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc = 0 AND lv_in IS NOT INITIAL.
      DELETE gt_matnr WHERE table_line = lv_in.
    ENDIF.
  ENDLOOP.

  IF s_matnr[] IS NOT INITIAL.
    CLEAR lt_scr.
    LOOP AT s_matnr.
      IF s_matnr-sign <> 'I' OR s_matnr-option <> 'EQ'.
        CONTINUE.
      ENDIF.
      CLEAR lv_in.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = s_matnr-low
        IMPORTING
          output = lv_in
        EXCEPTIONS
          OTHERS = 1.
      IF sy-subrc <> 0 OR lv_in IS INITIAL.
        lv_in = s_matnr-low.
      ENDIF.
      READ TABLE gt_matnr WITH KEY table_line = lv_in
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        lv_show = s_matnr-low.
        CONDENSE lv_show NO-GAPS.
        CONCATENATE '组件物料' lv_show '不在清单内'
          INTO lv_txt SEPARATED BY space.
        PERFORM frm_log USING lv_in '' '' 'E003' lv_txt.
        CONTINUE.
      ENDIF.
      APPEND lv_in TO lt_scr.
    ENDLOOP.
    SORT lt_scr.
    DELETE ADJACENT DUPLICATES FROM lt_scr.
    LOOP AT gt_matnr INTO lv_in.
      READ TABLE lt_scr WITH KEY table_line = lv_in
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        DELETE gt_matnr.
      ENDIF.
    ENDLOOP.
    IF gt_matnr IS INITIAL.
      PERFORM frm_log USING '' '' '' 'E003' '组件物料不在清单内'.
      RETURN.
    ENDIF.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_pick
*&---------------------------------------------------------------------*
*& 同一物料多条价取净价最小的一行，加成后写入价，工厂用动力工厂，供应商用配置
*&---------------------------------------------------------------------*
FORM frm_pick.

  DATA: ls_pr   TYPE zcnmmt0034,
        ls_out  TYPE ty_out,
        ls_comp TYPE ty_comp,
        lv_mat  TYPE matnr,
        lv_n    TYPE i,
        lv_txt  TYPE string.

  SORT gt_price BY matnr netpr.
  LOOP AT gt_price INTO ls_pr.
    IF ls_pr-matnr <> lv_mat.
      IF lv_mat IS NOT INITIAL AND lv_n > 1.
        CONCATENATE '物料' lv_mat '有多条价，取最小价'
          INTO lv_txt SEPARATED BY space.
        PERFORM frm_log USING lv_mat '' '' 'I001' lv_txt.
      ENDIF.
      CLEAR ls_out.
      ls_out-matnr = ls_pr-matnr.
      ls_out-werks = p_werks.
*     采购组织不用价格表的 EKORG，frm_save 写 T024W-EKORG
      READ TABLE gt_comp INTO ls_comp WITH KEY matnr = ls_pr-matnr.
      IF sy-subrc = 0.
        ls_out-zpackage = ls_comp-zpackage.
      ENDIF.
      ls_out-lifnr = gv_lifnr.
      ls_out-waers = ls_pr-waers.
      ls_out-peinh = ls_pr-peinh.
      ls_out-meins = ls_pr-meins.
      ls_out-datef = ls_pr-datef.
      ls_out-datet = ls_pr-datet.
*     价格表净价先除解密系数，再按加成比
      ls_out-netpr = ls_pr-netpr / gv_decode * ( 100 + gv_ratio ) / 100.
      APPEND ls_out TO gt_out.
      lv_mat = ls_pr-matnr.
      lv_n = 1.
    ELSE.
      lv_n = lv_n + 1.
    ENDIF.
  ENDLOOP.
  IF lv_mat IS NOT INITIAL AND lv_n > 1.
    CONCATENATE '物料' lv_mat '有多条价，取最小价'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING lv_mat '' '' 'I001' lv_txt.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_save
*&---------------------------------------------------------------------*
*& 只调 ME_INFORECORD_MAINTAIN_MULTI。传参见本目录 README，不要再改回两步函数或直接 UPDATE。
*& 创建 CHANGE_ID = I：EINE_INDX = 01，SERIAL_ID 把有效期和条件串起来，COND_VALUE 给金额。
*& 两张标识结构 MEWIEINAX_TY、MEWIEINEX_TY 的 INFO_RECN 给已有信息记录号。INFO_REC 只是一位更新标识。
*&---------------------------------------------------------------------*
FORM frm_save.

  TYPES: BEGIN OF ty_pek,
           zpackage TYPE matnr,
           ekgrp    TYPE ekgrp,
         END OF ty_pek,
         BEGIN OF ty_kn,
           knumh TYPE knumh,
           werks TYPE werks_d,
           datab TYPE datab,
           datbi TYPE datbi,
         END OF ty_kn,
         BEGIN OF ty_upd,
           knumh TYPE knumh,
           kopos TYPE konp-kopos,
           werks TYPE werks_d,
           datab TYPE datab,
           datbi TYPE datbi,
         END OF ty_upd.

  FIELD-SYMBOLS <out> TYPE ty_out.
  DATA: lv_infnr TYPE infnr,
        lv_eine  TYPE infnr,
        lv_ekorg TYPE ekorg,
        lv_ekgrp TYPE ekgrp,
        lv_plifz TYPE plifz,
        lv_marc  TYPE c,
        lv_meins TYPE meins,
        lv_upd   TYPE c,
        lv_org   TYPE c,
        lv_cmp   TYPE c,
        lv_diff  TYPE c,
        lv_chg   TYPE c,
        lv_txt   TYPE string,
        lv_from  TYPE datum,
        lv_fromc TYPE char10,
        lv_knumh TYPE knumh,
        lv_kschl TYPE konp-kschl,
        lv_kopos TYPE konp-kopos,
        lv_new   TYPE c,
        lv_same  TYPE c,
        lv_ser   TYPE n LENGTH 2,
        lv_kbetr TYPE konp-kbetr,
        lv_kpein TYPE konp-kpein,
        lv_kmein TYPE konp-kmein,
        lv_konwa TYPE konp-konwa,
        lv_base  TYPE konp-kpein,
        lv_peinh TYPE zcnmmt0034-peinh,
        lv_left  TYPE p LENGTH 16 DECIMALS 4,
        lv_right TYPE p LENGTH 16 DECIMALS 4,
        lt_knumh TYPE STANDARD TABLE OF knumh WITH EMPTY KEY,
        lt_kn    TYPE STANDARD TABLE OF ty_kn,
        ls_kn    TYPE ty_kn,
        lt_upd   TYPE STANDARD TABLE OF ty_upd,
        ls_upd   TYPE ty_upd,
        lt_pek   TYPE STANDARD TABLE OF ty_pek,
        ls_pek   TYPE ty_pek,
        lt_eina  TYPE mewieina_mig_t,
        lt_einax TYPE mewieinax_t,
        lt_eine  TYPE mewieine_t,
        lt_einex TYPE mewieinex_t,
        lt_ret   TYPE fs4mig_t_bapiret2,
        ls_eina  TYPE mewieina_mig,
        ls_einax TYPE mewieinax_ty,
        ls_eine  TYPE mewieine_ty,
        ls_einex TYPE mewieinex_ty,
        ls_val   TYPE mewivalidity_ty,
        ls_cond  TYPE mewicondition_ty,
        lt_val   TYPE mewivalidity_tt,
        lt_cond  TYPE mewicondition_tt,
        lv_datab TYPE datum,
        lv_datbi TYPE datum,
        ls_ret   TYPE fs4mig_s_bapiret2,
        lv_test  TYPE c,
        lv_hdr   TYPE c.

  IF p_test = 'X'.
    lv_test = 'X'.
  ENDIF.

* 采购组织取工厂对应的 T024W-EKORG，必输。空则每个物料记错并跳过，不调函数
  CLEAR lv_ekorg.
  SELECT SINGLE ekorg
    FROM t024w
    INTO lv_ekorg
   WHERE werks = p_werks.

  LOOP AT gt_out ASSIGNING <out>.
    CLEAR: lv_infnr, lv_eine, lv_ekgrp, lv_plifz, lv_marc, lv_meins,
           lv_upd, lv_org, lv_hdr, lv_cmp, lv_diff, lv_chg, lv_txt, lv_from, lv_fromc, lv_knumh,
           lv_kschl, lv_kopos, lv_new, lv_same, lv_ser.
    CLEAR: lt_eina, lt_einax, lt_eine, lt_einex, lt_ret, lt_knumh, lt_kn, lt_upd.

    <out>-ekorg = lv_ekorg.
    IF lv_ekorg IS INITIAL.
      CONCATENATE '物料' <out>-matnr '工厂' p_werks '没有采购组织(T024W-EKORG)'
        INTO lv_txt SEPARATED BY space.
      <out>-status = '报错'.
      <out>-msg = lv_txt.
      PERFORM frm_log USING <out>-matnr '' <out>-lifnr 'E006' lv_txt.
      CONTINUE.
    ENDIF.

*   采购组：组件在动力工厂的 MARC-EKGRP，空则用散件包的 MARC-EKGRP。仍空不报错
    SELECT SINGLE ekgrp plifz
      FROM marc
      INTO (lv_ekgrp, lv_plifz)
     WHERE matnr = <out>-matnr
       AND werks = p_werks.
    IF sy-subrc = 0.
      lv_marc = 'X'.
    ELSE.
      CLEAR: lv_ekgrp, lv_plifz.
    ENDIF.

    IF lv_ekgrp IS INITIAL AND <out>-zpackage IS NOT INITIAL.
      READ TABLE lt_pek INTO ls_pek WITH KEY zpackage = <out>-zpackage.
      IF sy-subrc <> 0.
        CLEAR ls_pek.
        ls_pek-zpackage = <out>-zpackage.
        SELECT SINGLE ekgrp
          FROM marc
          INTO ls_pek-ekgrp
         WHERE matnr = <out>-zpackage
           AND werks = p_werks.
        IF sy-subrc <> 0.
          CLEAR ls_pek-ekgrp.
        ENDIF.
        APPEND ls_pek TO lt_pek.
      ENDIF.
      lv_ekgrp = ls_pek-ekgrp.
    ENDIF.
    <out>-ekgrp = lv_ekgrp.

*   计划交货时间：组件 MARC-PLIFZ。没有 MARC 或 PLIFZ 为空，用配置 PLANDEL。都空则留空
    IF lv_marc IS INITIAL OR lv_plifz IS INITIAL.
      lv_plifz = gv_plandel.
    ENDIF.

*   工厂、物料、采购组织、供应商四个都有才更新，缺了就创建
*   抬头：物料、供应商。采购组织数据：信息记录、采购组织、工厂、标准
    SELECT SINGLE infnr
      FROM eina
      INTO lv_infnr
     WHERE matnr = <out>-matnr
       AND lifnr = gv_lifnr
       AND loekz = space.
    IF lv_infnr IS NOT INITIAL.
      lv_hdr = 'X'.
      <out>-infnr = lv_infnr.
      SELECT SINGLE infnr
        FROM eine
        INTO lv_eine
       WHERE infnr = lv_infnr
         AND ekorg = <out>-ekorg
         AND werks = p_werks
         AND esokz = '0'.
      IF sy-subrc = 0.
        lv_org = 'X'.
        lv_upd = 'X'.
      ENDIF.
    ENDIF.

*   当月重叠的 PB00。工厂级在 A017，采购组织级在 A018
    lv_datab = p_datum.
    lv_datab+6(2) = '01'.
    lv_datbi = lv_datab + 31.
    lv_datbi+6(2) = '01'.
    lv_datbi = lv_datbi - 1.
    lv_from = lv_datab.

    SELECT knumh werks datab datbi
      FROM a017
      INTO CORRESPONDING FIELDS OF TABLE lt_kn
     WHERE kappl = 'M'
       AND kschl = 'PB00'
       AND lifnr = gv_lifnr
       AND matnr = <out>-matnr
       AND ekorg = lv_ekorg
       AND werks = p_werks
       AND esokz = '0'
       AND datab <= lv_datbi
       AND datbi >= lv_datab.

    SELECT knumh datab datbi
      FROM a017
      APPENDING CORRESPONDING FIELDS OF TABLE lt_kn
     WHERE kappl = 'M'
       AND kschl = 'PB00'
       AND lifnr = gv_lifnr
       AND matnr = <out>-matnr
       AND ekorg = lv_ekorg
       AND werks = space
       AND esokz = '0'
       AND datab <= lv_datbi
       AND datbi >= lv_datab.

    SELECT knumh datab datbi
      FROM a018
      APPENDING CORRESPONDING FIELDS OF TABLE lt_kn
     WHERE kappl = 'M'
       AND kschl = 'PB00'
       AND lifnr = gv_lifnr
       AND matnr = <out>-matnr
       AND ekorg = lv_ekorg
       AND esokz = '0'
       AND datab <= lv_datbi
       AND datbi >= lv_datab.
    SORT lt_kn BY knumh.
    DELETE ADJACENT DUPLICATES FROM lt_kn COMPARING knumh.
    CLEAR lt_knumh.
    LOOP AT lt_kn INTO ls_kn.
      APPEND ls_kn-knumh TO lt_knumh.
    ENDLOOP.

    LOOP AT lt_knumh INTO lv_knumh.
      CLEAR: lv_kbetr, lv_kpein, lv_kmein, lv_konwa, lv_kschl, lv_kopos.
      SELECT SINGLE kschl kopos kbetr kpein kmein konwa
        FROM konp
        INTO (lv_kschl, lv_kopos, lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
       WHERE knumh = lv_knumh
         AND kopos = '01'
         AND loevm_ko = space.
      IF sy-subrc <> 0.
        SELECT SINGLE kschl kopos kbetr kpein kmein konwa
          FROM konp
          INTO (lv_kschl, lv_kopos, lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
         WHERE knumh = lv_knumh
           AND loevm_ko = space.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
      ENDIF.
      IF lv_kschl = 'PB00'.
        READ TABLE lt_kn INTO ls_kn WITH KEY knumh = lv_knumh.
        IF sy-subrc = 0 AND ls_kn-werks = p_werks.
          CLEAR ls_upd.
          ls_upd-knumh = lv_knumh.
          ls_upd-kopos = lv_kopos.
          IF ls_upd-kopos IS INITIAL.
            ls_upd-kopos = '01'.
          ENDIF.
          ls_upd-werks = ls_kn-werks.
          ls_upd-datab = ls_kn-datab.
          ls_upd-datbi = ls_kn-datbi.
          APPEND ls_upd TO lt_upd.

*         只比工厂级 PB00。KPEIN 和价格单位交叉相乘，货币、单位必须相同
          lv_base = lv_kpein.
          IF lv_base IS INITIAL.
            lv_base = 1.
          ENDIF.
          lv_peinh = <out>-peinh.
          IF lv_peinh IS INITIAL.
            lv_peinh = 1.
          ENDIF.
          IF lv_konwa = <out>-waers AND lv_kmein = <out>-meins.
            lv_cmp = 'X'.
            lv_left = lv_kbetr * lv_peinh.
            lv_right = <out>-netpr * lv_base.
            IF lv_left <> lv_right.
              lv_diff = 'X'.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF lt_knumh IS NOT INITIAL AND lv_cmp = 'X' AND lv_diff IS INITIAL.
      lv_same = 'X'.
      LOOP AT lt_upd INTO ls_upd.
        IF ls_upd-datab <> lv_datab OR ls_upd-datbi <> lv_datbi.
          CLEAR lv_same.
        ENDIF.
      ENDLOOP.
      IF lv_same = 'X'.
        <out>-status = '已存在'.
        <out>-msg = '价格条件已存在且金额一致'.
        gv_ok = gv_ok + 1.
        CONTINUE.
      ENDIF.
    ENDIF.

    IF lines( lt_upd ) > 1.
      READ TABLE lt_upd INTO ls_upd WITH KEY datab = lv_datab datbi = lv_datbi.
      IF sy-subrc <> 0.
        SORT lt_upd BY datab DESCENDING.
        READ TABLE lt_upd INTO ls_upd INDEX 1.
      ENDIF.
      CLEAR lt_upd.
      APPEND ls_upd TO lt_upd.
    ENDIF.

    IF lt_upd IS NOT INITIAL.
      lv_chg = 'X'.
    ENDIF.

    SELECT SINGLE meins FROM mara INTO lv_meins WHERE matnr = <out>-matnr.
    IF lv_meins IS INITIAL.
      lv_meins = <out>-meins.
    ENDIF.

    CLEAR ls_eina.
    ls_eina-info_rec = lv_infnr.
    ls_eina-vendor   = gv_lifnr.
    ls_eina-material = <out>-matnr.
    ls_eina-base_uom = lv_meins.
    ls_eina-po_unit  = <out>-meins.
    ls_eina-conv_num1 = 1.
    ls_eina-conv_den1 = 1.
    APPEND ls_eina TO lt_eina.

    CLEAR ls_einax.
    ls_einax-info_rec  = lv_hdr.
*   INFO_RECN 是 10 位信息记录号。标识结构有两张，抬头和采购组织都要给
    ls_einax-info_recn = lv_infnr.
    ls_einax-vendor    = 'X'.
    ls_einax-material  = 'X'.
    ls_einax-base_uom  = 'X'.
    ls_einax-po_unit   = 'X'.
    ls_einax-conv_num1 = 'X'.
    ls_einax-conv_den1 = 'X'.
    APPEND ls_einax TO lt_einax.

    IF <out>-peinh IS INITIAL.
      <out>-peinh = 1.
    ENDIF.

    CLEAR ls_eine.
    ls_eine-eine_indx = '01'.
    IF lv_hdr = 'X'.
      ls_eine-info_rec = lv_infnr.
    ENDIF.
    ls_eine-purch_org  = <out>-ekorg.
    ls_eine-plant      = p_werks.
    ls_eine-info_type  = '0'.
    ls_eine-net_price  = <out>-netpr.
    ls_eine-price_unit = <out>-peinh.
    ls_eine-orderpr_un = <out>-meins.
    ls_eine-currency   = <out>-waers.
    ls_eine-price_date = lv_datbi.
    ls_eine-pur_group  = lv_ekgrp.
    ls_eine-tax_code   = gv_tax.
    ls_eine-plnd_delry = lv_plifz.
    ls_eine-nrm_po_qty = gv_standqu.
    ls_eine-conv_num1  = 1.
    ls_eine-conv_den1  = 1.
    APPEND ls_eine TO lt_eine.

    CLEAR ls_einex.
    ls_einex-eine_indx  = '01'.
    ls_einex-info_rec   = lv_org.
    ls_einex-info_recn  = lv_infnr.
    ls_einex-purch_org  = 'X'.
    ls_einex-plant      = 'X'.
    ls_einex-info_type  = 'X'.
    ls_einex-net_price  = 'X'.
    ls_einex-price_unit = 'X'.
    ls_einex-orderpr_un = 'X'.
    ls_einex-currency   = 'X'.
    ls_einex-price_date = 'X'.
    IF lv_ekgrp IS NOT INITIAL.
      ls_einex-pur_group = 'X'.
    ENDIF.
    ls_einex-tax_code   = 'X'.
    IF lv_plifz IS NOT INITIAL.
      ls_einex-plnd_delry = 'X'.
    ENDIF.
    IF gv_standqu IS NOT INITIAL.
      ls_einex-nrm_po_qty = 'X'.
    ENDIF.
    ls_einex-conv_num1  = 'X'.
    ls_einex-conv_den1  = 'X'.
    APPEND ls_einex TO lt_einex.

    IF lt_upd IS INITIAL.
      lv_new = 'X'.
      CLEAR ls_upd.
      ls_upd-knumh = '1'.
      ls_upd-kopos = '01'.
      ls_upd-werks = p_werks.
      APPEND ls_upd TO lt_upd.
    ENDIF.

    CLEAR: ls_val, ls_cond, lt_val, lt_cond.
    LOOP AT lt_upd INTO ls_upd.
      IF lv_new = 'X'.
        CLEAR ls_val.
        ls_val-info_rec   = lv_infnr.
        ls_val-eine_indx  = '01'.
        ls_val-serial_id  = ls_upd-knumh.
        ls_val-plant      = ls_upd-werks.
        ls_val-valid_from = lv_datab.
        ls_val-valid_to   = lv_datbi.
        APPEND ls_val TO lt_val.

        CLEAR ls_cond.
        ls_cond-info_rec    = lv_infnr.
        ls_cond-eine_indx   = '01'.
        ls_cond-serial_id   = ls_upd-knumh.
        ls_cond-cond_count  = ls_upd-kopos.
        ls_cond-cond_type   = 'PB00'.
        ls_cond-cond_value  = <out>-netpr.
        ls_cond-currency    = <out>-waers.
        ls_cond-cond_p_unt  = <out>-peinh.
        ls_cond-cond_unit   = <out>-meins.
        ls_cond-numerator   = 1.
        ls_cond-denominator = 1.
        ls_cond-change_id   = 'I'.
        APPEND ls_cond TO lt_cond.
      ELSE.
        IF ls_upd-datab IS INITIAL.
          ls_upd-datab = lv_datab.
        ENDIF.
        IF ls_upd-datbi IS INITIAL.
          ls_upd-datbi = lv_datbi.
        ENDIF.
        CLEAR ls_val.
        ls_val-info_rec   = lv_infnr.
        ls_val-eine_indx  = '01'.
        ls_val-serial_id  = ls_upd-knumh.
        ls_val-plant      = ls_upd-werks.
        ls_val-valid_from = ls_upd-datab.
        ls_val-valid_to   = ls_upd-datbi.
        APPEND ls_val TO lt_val.

        CLEAR ls_cond.
        ls_cond-info_rec    = lv_infnr.
        ls_cond-eine_indx   = '01'.
        ls_cond-serial_id   = ls_upd-knumh.
        ls_cond-cond_count  = ls_upd-kopos.
        ls_cond-cond_type   = 'PB00'.
        ls_cond-cond_value  = <out>-netpr.
        ls_cond-currency    = <out>-waers.
        ls_cond-cond_p_unt  = <out>-peinh.
        ls_cond-cond_unit   = <out>-meins.
        ls_cond-numerator   = 1.
        ls_cond-denominator = 1.
        ls_cond-change_id   = 'U'.
        APPEND ls_cond TO lt_cond.
      ENDIF.
    ENDLOOP.

*   创建：CHANGE_ID = I，SERIAL_ID 新建用 1，有效期当月 1 号到月末，COND_VALUE / 货币 / 价格单位 / 条件单位都要给，EINE-NET_PRICE 同时给。
*   更新：CHANGE_ID = U，SERIAL_ID = 工厂级 A017-KNUMH，COND_COUNT = KONP-KOPOS，有效期用这条条件原来的日期。日期一改就会拆新期间，原金额不动。
    CALL FUNCTION 'ME_INFORECORD_MAINTAIN_MULTI'
      EXPORTING
        testrun = lv_test
      TABLES
        t_eina        = lt_eina
        t_einax       = lt_einax
        t_eine        = lt_eine
        t_einex       = lt_einex
        cond_validity = lt_val
        condition     = lt_cond
        return        = lt_ret.

    LOOP AT lt_ret INTO ls_ret WHERE type CA 'AEX'.
      lv_txt = ls_ret-message.
      EXIT.
    ENDLOOP.
    IF lv_txt IS NOT INITIAL.
      <out>-status = '报错'.
      <out>-msg = lv_txt.
      PERFORM frm_log USING <out>-matnr <out>-ekorg <out>-lifnr 'E009' lv_txt.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      CONTINUE.
    ENDIF.

    READ TABLE lt_eina INTO ls_eina INDEX 1.
    IF sy-subrc = 0 AND ls_eina-info_rec IS NOT INITIAL.
      <out>-infnr = ls_eina-info_rec.
    ENDIF.
    IF <out>-infnr IS INITIAL.
      READ TABLE lt_eine INTO ls_eine INDEX 1.
      IF sy-subrc = 0 AND ls_eine-info_rec IS NOT INITIAL.
        <out>-infnr = ls_eine-info_rec.
      ENDIF.
    ENDIF.

    IF lv_test = 'X'.
      <out>-status = '试运行'.
      <out>-msg = '试运行，未提交信息记录'.
      gv_ok = gv_ok + 1.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      CONTINUE.
    ENDIF.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.

    IF <out>-infnr IS INITIAL.
      SELECT SINGLE infnr
        FROM eina
        INTO <out>-infnr
       WHERE matnr = <out>-matnr
         AND lifnr = gv_lifnr
         AND loekz = space.
    ENDIF.

    IF lv_chg = 'X' OR lv_upd = 'X'.
      <out>-status = '已更新'.
      lv_txt = '已更新价格条件'.
    ELSE.
      <out>-status = '已创建'.
      IF lv_hdr = 'X'.
        lv_txt = '已创建采购组织数据'.
      ELSE.
        lv_txt = '已创建信息记录'.
      ENDIF.
    ENDIF.

    IF lv_chg = 'X'.
      WRITE lv_from TO lv_fromc.
      CONCATENATE lv_txt '有效从' lv_fromc
        INTO <out>-msg SEPARATED BY space.
    ELSE.
      <out>-msg = lv_txt.
    ENDIF.
    gv_ok = gv_ok + 1.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_log
*&---------------------------------------------------------------------*
*& 写一条日志到 ZCNMMT0034LOG，功能固定 FUN。
*& 这里不能 WRITE。报错一多，清单写满就停在屏幕上，后面的保存出不去。结果只在 frm_end 打一行合计。
*&---------------------------------------------------------------------*
FORM frm_log USING iv_matnr TYPE matnr
                   iv_ekorg TYPE ekorg
                   iv_lifnr TYPE lifnr
                   iv_no    TYPE char20
                   iv_msg   TYPE string.

  DATA: ls      TYPE zcnmmt0034log,
        lv_n    TYPE n LENGTH 10,
        lv_line TYPE string,
        lv_mat  TYPE string,
        lv_wrk  TYPE string,
        lv_org  TYPE string,
        lv_ven  TYPE string.

  lv_n = gv_seq.
  lv_n = lv_n + 1.
  gv_seq = lv_n.

  lv_line = iv_msg.
  IF iv_matnr IS NOT INITIAL.
    lv_mat = iv_matnr.
    CONDENSE lv_mat NO-GAPS.
    lv_wrk = p_werks.
    CONDENSE lv_wrk NO-GAPS.
    lv_org = iv_ekorg.
    CONDENSE lv_org NO-GAPS.
    lv_ven = iv_lifnr.
    CONDENSE lv_ven NO-GAPS.
    CONCATENATE '物料' lv_mat '工厂' lv_wrk
                '采购组织' lv_org '供应商' lv_ven lv_line
      INTO lv_line SEPARATED BY space.
  ENDIF.

  ls-mandt  = sy-mandt.
  ls-seq    = gv_seq.
  ls-zfunc  = 'FUN'.
  ls-matnr  = iv_matnr.
  ls-werks  = p_werks.
  ls-ekorg  = iv_ekorg.
  ls-lifnr  = iv_lifnr.
  ls-datum  = sy-datum.
  ls-uzeit  = sy-uzeit.
  ls-zmsgno = iv_no.
  ls-zmsg   = lv_line.
  IF strlen( lv_line ) > 255.
    ls-zmsg = lv_line(255).
  ENDIF.
  INSERT zcnmmt0034log FROM ls.
  IF iv_no(1) = 'E'.
    APPEND lv_line TO gt_err.
    gv_err = gv_err + 1.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_mail
*&---------------------------------------------------------------------*
*& 把本次报错清单合成一封邮件，发给 INMAILINFO
*&---------------------------------------------------------------------*
FORM frm_mail.

  DATA: lt_body TYPE soli_tab,
        lv_msg  TYPE string,
        lv_left TYPE string,
        lv_to   TYPE string,
        lo_send TYPE REF TO cl_bcs,
        lo_doc  TYPE REF TO cl_document_bcs,
        lv_sent TYPE os_boolean,
        lx_mail TYPE REF TO cx_bcs,
        lv_err  TYPE string.

  lv_to = gv_mail.
  CONDENSE lv_to NO-GAPS.
  IF lv_to IS INITIAL.
    RETURN.
  ENDIF.
  FIND REGEX '^[^ @]+@[^ @]+[.][^ @]+$' IN lv_to.
  IF sy-subrc <> 0.
    PERFORM frm_log USING '' '' '' 'E010' '报错邮箱格式不正确(INMAILINFO)'.
    RETURN.
  ENDIF.

* 邮件正文一行最多 255。用 SHIFT 截掉已写入的部分。
* lv_left = lv_left+255 在定长字符上长度不变，WHILE strlen > 255 出不去。
  LOOP AT gt_err INTO lv_msg.
    lv_left = lv_msg.
    WHILE strlen( lv_left ) > 255.
      APPEND VALUE #( line = lv_left(255) ) TO lt_body.
      SHIFT lv_left LEFT BY 255 PLACES.
    ENDWHILE.
    APPEND VALUE #( line = lv_left ) TO lt_body.
  ENDLOOP.

  TRY.
      lo_send = cl_bcs=>create_persistent( ).
      lo_doc = cl_document_bcs=>create_document(
        i_type    = 'RAW'
        i_text    = lt_body
        i_subject = '散件PIR解密建信息记录报错' ).
      lo_send->set_document( lo_doc ).
      lo_send->add_recipient(
        cl_cam_address_bcs=>create_internet_address( CONV #( lv_to ) ) ).
      lv_sent = lo_send->send( i_with_error_screen = abap_false ).
      COMMIT WORK AND WAIT.
      IF lv_sent = abap_false.
        PERFORM frm_log USING '' '' '' 'E010' '邮件未加入发送队列'.
      ENDIF.
    CATCH cx_bcs INTO lx_mail.
      lv_err = lx_mail->get_text( ).
      PERFORM frm_log USING '' '' '' 'E010' lv_err.
  ENDTRY.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_alv
*&---------------------------------------------------------------------*
*& 前台显示本次处理结果
*&---------------------------------------------------------------------*
FORM frm_alv.

  DATA: lt_fcat TYPE lvc_t_fcat,
        ls_fcat TYPE lvc_s_fcat,
        ls_lay  TYPE lvc_s_layo.

  IF sy-batch = 'X' OR gt_out IS INITIAL.
    RETURN.
  ENDIF.

  DEFINE set_col.
    CLEAR ls_fcat.
    ls_fcat-fieldname = &1.
    ls_fcat-scrtext_l = &2.
    ls_fcat-outputlen = &3.
    APPEND ls_fcat TO lt_fcat.
  END-OF-DEFINITION.

  set_col 'STATUS' '状态' 8.
  set_col 'MATNR' '物料' 18.
  set_col 'WERKS' '工厂' 6.
  set_col 'EKORG' '采购组织' 8.
  set_col 'LIFNR' '供应商' 10.
  set_col 'NETPR' '加成价' 15.
  set_col 'WAERS' '货币' 5.
  set_col 'PEINH' '价格单位' 8.
  set_col 'MEINS' '单位' 4.
  set_col 'DATEF' '有效从' 10.
  set_col 'DATET' '有效至' 10.
  set_col 'EKGRP' '采购组' 6.
  set_col 'INFNR' '信息记录' 12.
  set_col 'MSG'   '消息' 40.
  ls_lay-cwidth_opt = 'X'.
  ls_lay-zebra = 'X'.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_callback_program = sy-repid
      is_layout_lvc      = ls_lay
      it_fieldcat_lvc    = lt_fcat
      i_save             = 'A'
    TABLES
      t_outtab           = gt_out
    EXCEPTIONS
      program_error      = 1
      OTHERS             = 2.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_end
*&---------------------------------------------------------------------*
*& 有报错才发邮件，然后显示结果
*&---------------------------------------------------------------------*
FORM frm_end.

  IF gt_err IS NOT INITIAL.
    PERFORM frm_mail.
  ENDIF.
  WRITE: / '成功', gv_ok, '报错', gv_err.
  PERFORM frm_alv.

ENDFORM.
