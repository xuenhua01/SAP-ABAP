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

  CLEAR: gv_plant, gv_lifnr, gv_tax, gv_mail, gv_ratio, gv_standqu, gv_plandel,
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
  SHIFT gv_mail LEFT DELETING LEADING space.
  SHIFT gv_mail RIGHT DELETING TRAILING space.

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

* 标准数量 STANDQU，值在 VALUE1，截图里是空的，不写死数字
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

* 计划交货时间 PLANDEL，值在 VALUE1，不写死数字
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

*& 按 33 的取数：散件包 + 最新 BOM + 唯一预留，再展开组件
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
*& 与 33 的 read_headers 相同：动力工厂、用途 1、最大替代，一个包只留一个预留
*&---------------------------------------------------------------------*
FORM frm_comp.

  TYPES: BEGIN OF ty_pack,
           zpackage TYPE matnr,
           werks    TYPE werks_d,
           stlan    TYPE stlan,
           stlal    TYPE stlal,
           rsnum    TYPE rsnum,
         END OF ty_pack.

  DATA: lt_pack TYPE STANDARD TABLE OF ty_pack,
        ls_pack TYPE ty_pack,
        ls_one  TYPE ty_pack,
        lv_pack TYPE matnr,
        lv_n    TYPE i,
        lv_txt  TYPE string.

  SELECT DISTINCT
         mast~matnr AS zpackage,
         mast~werks,
         mast~stlan,
         mast~stlal,
         resb~rsnum
    FROM mast
    LEFT JOIN resb
      ON  resb~stlnr = mast~stlnr
      AND resb~xloek IS INITIAL
    WHERE EXISTS ( SELECT * FROM zcnppt0024
                     WHERE zcnppt0024~rsnum   = resb~rsnum
                       AND zcnppt0024~matnr_k = mast~matnr )
      AND mast~werks = @p_werks
      AND mast~stlan = '1'
      AND mast~stlal = ( SELECT MAX( m2~stlal )
                           FROM mast AS m2
                          WHERE m2~matnr = mast~matnr
                            AND m2~werks = mast~werks
                            AND m2~stlan = mast~stlan )
    INTO TABLE @lt_pack.

  SORT lt_pack BY zpackage rsnum.
  DELETE ADJACENT DUPLICATES FROM lt_pack COMPARING zpackage rsnum.

  LOOP AT lt_pack INTO ls_pack.
    IF ls_pack-zpackage <> lv_pack.
      IF lv_pack IS NOT INITIAL.
        IF lv_n = 1.
          PERFORM frm_bom USING ls_one-zpackage ls_one-werks
                                ls_one-stlan ls_one-stlal.
        ELSE.
          CONCATENATE '散件包' lv_pack '找到多个预留号，不建信息记录'
            INTO lv_txt SEPARATED BY space.
          PERFORM frm_log USING lv_pack '' '' 'E004' lv_txt.
        ENDIF.
      ENDIF.
      lv_pack = ls_pack-zpackage.
      ls_one = ls_pack.
      lv_n = 1.
    ELSE.
      lv_n = lv_n + 1.
    ENDIF.
  ENDLOOP.

  IF lv_pack IS NOT INITIAL.
    IF lv_n = 1.
      PERFORM frm_bom USING ls_one-zpackage ls_one-werks
                            ls_one-stlan ls_one-stlal.
    ELSE.
      CONCATENATE '散件包' lv_pack '找到多个预留号，不建信息记录'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_pack '' '' 'E004' lv_txt.
    ENDIF.
  ENDIF.

  SORT gt_matnr.
  DELETE ADJACENT DUPLICATES FROM gt_matnr.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_bom
*&---------------------------------------------------------------------*
*& 按 33 的 CSAP_MAT_BOM_READ 读单层有效组件
*&---------------------------------------------------------------------*
FORM frm_bom USING iv_matnr TYPE matnr
                   iv_werks TYPE werks_d
                   iv_stlan TYPE stlan
                   iv_stlal TYPE stlal.

  DATA: lt_stko TYPE STANDARD TABLE OF stko_api02 WITH NON-UNIQUE DEFAULT KEY,
        lt_stpo TYPE STANDARD TABLE OF stpo_api02 WITH NON-UNIQUE DEFAULT KEY,
        ls_stpo TYPE stpo_api02,
        lv_date TYPE char10,
        lv_mat  TYPE matnr,
        ls_comp TYPE ty_comp,
        lv_txt  TYPE string.

  WRITE sy-datum TO lv_date.
  CALL FUNCTION 'CSAP_MAT_BOM_READ'
    EXPORTING
      material    = iv_matnr
      plant       = iv_werks
      bom_usage   = iv_stlan
      alternative = iv_stlal
      valid_from  = lv_date
    TABLES
      t_stko      = lt_stko
      t_stpo      = lt_stpo
    EXCEPTIONS
      error       = 1
      OTHERS      = 2.
  IF sy-subrc <> 0.
    CONCATENATE '散件包' iv_matnr '单层有效BOM读取失败'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING iv_matnr '' '' 'E005' lv_txt.
    RETURN.
  ENDIF.

  LOOP AT lt_stpo INTO ls_stpo.
    IF ls_stpo-component IS INITIAL.
      CONTINUE.
    ENDIF.
    CLEAR lv_mat.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input        = ls_stpo-component
      IMPORTING
        output       = lv_mat
      EXCEPTIONS
        length_error = 1
        OTHERS       = 2.
    IF sy-subrc <> 0 OR lv_mat IS INITIAL.
      CONTINUE.
    ENDIF.
    IF lv_mat IN s_matnr.
      APPEND lv_mat TO gt_matnr.
*     记下展开出这个组件的散件包，采购组空时回退到包的 MARC-EKGRP
      READ TABLE gt_comp TRANSPORTING NO FIELDS
        WITH KEY matnr = lv_mat.
      IF sy-subrc <> 0.
        CLEAR ls_comp.
        ls_comp-matnr = lv_mat.
        ls_comp-zpackage = iv_matnr.
        APPEND ls_comp TO gt_comp.
      ENDIF.
    ENDIF.
  ENDLOOP.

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
*     同一物料只留最小净价，加成后的这个价才和 A017 比
      ls_out-netpr = ls_pr-netpr * ( 100 + gv_ratio ) / 100.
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
*& 采购组织、采购组、交期、标准数量写入信息记录；A017 金额一致则跳过
*&---------------------------------------------------------------------*
FORM frm_save.

  TYPES: BEGIN OF ty_pek,
           zpackage TYPE matnr,
           ekgrp    TYPE ekgrp,
         END OF ty_pek.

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
        lv_now   TYPE eine-netpr,
        lv_hdatb TYPE konh-datab,
        lv_hdati TYPE konh-datbi,
        lv_kbetr TYPE konp-kbetr,
        lv_kpein TYPE konp-kpein,
        lv_kmein TYPE konp-kmein,
        lv_konwa TYPE konp-konwa,
        lv_base  TYPE konp-kpein,
        lv_peinh TYPE zcnmmt0034-peinh,
        lv_left  TYPE p LENGTH 16 DECIMALS 4,
        lv_right TYPE p LENGTH 16 DECIMALS 4,
        lt_knumh TYPE STANDARD TABLE OF knumh WITH EMPTY KEY,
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
        ls_ret   TYPE fs4mig_s_bapiret2,
        lv_test  TYPE c,
        lv_sttxt TYPE string,
        lv_cond  TYPE c.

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
           lv_upd, lv_org, lv_cmp, lv_diff, lv_chg, lv_txt, lv_from, lv_fromc, lv_knumh,
           lv_sttxt, lv_cond.
    CLEAR: lt_eina, lt_einax, lt_eine, lt_einex, lt_ret, lt_knumh.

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

*   信息记录供应商用配置 INVENDOR，不用价格表供应商
    SELECT SINGLE infnr
      FROM eina
      INTO lv_infnr
     WHERE matnr = <out>-matnr
       AND lifnr = gv_lifnr
       AND loekz = space.
    IF lv_infnr IS NOT INITIAL.
      lv_upd = 'X'.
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
      ENDIF.
    ENDIF.

*   A017 当前有效条件：应用 M、物料、配置供应商、T024W 采购组织、动力工厂
*   信息类别与 info_type '0' 一致。KSCHL 是 A017 的键，本次不限定条件类型
*   币种和单位对得上的条件，折算后金额必须全部一致才算已存在；有一条不同就变更
    SELECT knumh
      FROM a017
      INTO TABLE lt_knumh
     WHERE kappl = 'M'
       AND lifnr = gv_lifnr
       AND matnr = <out>-matnr
       AND ekorg = lv_ekorg
       AND werks = p_werks
       AND esokz = '0'
       AND datab <= p_datum
       AND datbi >= p_datum.

    LOOP AT lt_knumh INTO lv_knumh.
      CLEAR: lv_hdatb, lv_hdati, lv_kbetr, lv_kpein, lv_kmein, lv_konwa.
      SELECT SINGLE datab datbi
        FROM konh
        INTO (lv_hdatb, lv_hdati)
       WHERE knumh = lv_knumh.
      IF sy-subrc <> 0 OR lv_hdatb > p_datum OR lv_hdati < p_datum.
        CONTINUE.
      ENDIF.

      SELECT SINGLE kbetr kpein kmein konwa
        FROM konp
        INTO (lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
       WHERE knumh = lv_knumh
         AND kopos = '01'
         AND loevm_ko = space.
      IF sy-subrc <> 0.
        SELECT SINGLE kbetr kpein kmein konwa
          FROM konp
          INTO (lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
         WHERE knumh = lv_knumh
           AND loevm_ko = space.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
      ENDIF.

*     直接比 KONP-KBETR 的库存值。KPEIN 和价格单位交叉相乘，货币 KONWA、单位 KMEIN 必须相同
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
    ENDLOOP.

    IF lt_knumh IS NOT INITIAL AND lv_cmp = 'X' AND lv_diff IS INITIAL.
      <out>-status = '已存在'.
      <out>-msg = '价格条件已存在且金额一致'.
      gv_ok = gv_ok + 1.
      CONTINUE.
    ENDIF.

*   有有效 A017 但金额不一致：后面用已有 INFNR 变更。没有 EINA 则仍按新建
    IF lt_knumh IS NOT INITIAL.
      lv_chg = 'X'.
      IF <out>-datef >= p_datum.
        lv_from = <out>-datef.
      ELSE.
        lv_from = p_datum.
      ENDIF.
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
    ls_einax-info_rec  = lv_upd.
    ls_einax-vendor    = 'X'.
    ls_einax-material  = 'X'.
    ls_einax-base_uom  = 'X'.
    ls_einax-po_unit   = 'X'.
    ls_einax-conv_num1 = 'X'.
    ls_einax-conv_den1 = 'X'.
    APPEND ls_einax TO lt_einax.

*   价格单位空时按 1，避免函数拒写，也方便后面 A017/KONP 对齐
    IF <out>-peinh IS INITIAL.
      <out>-peinh = 1.
    ENDIF.

    CLEAR ls_eine.
    ls_eine-eine_indx = '01'.
    IF lv_upd = 'X'.
      ls_eine-info_rec = lv_infnr.
    ENDIF.
*   采购组织用 T024W-EKORG，不用价格表 EKORG
    ls_eine-purch_org  = <out>-ekorg.
    ls_eine-plant      = p_werks.
    ls_eine-info_type  = '0'.
    ls_eine-net_price  = <out>-netpr.
    ls_eine-price_unit = <out>-peinh.
    ls_eine-orderpr_un = <out>-meins.
    ls_eine-currency   = <out>-waers.
*   PRICE_DATE 对应 EINE-PRDAT，只放有效至。MEWIEINE_TY 没有 DATAB/DATBI
*   金额不一致时 lv_from 是新有效从：DATEF 不早于 p_datum 就用 DATEF，否则用 p_datum。新有效至是 DATET
*   ME_INFORECORD_MAINTAIN_MULTI 在本系统只落 EINA/EINE，不建 A017；
*   提交后由 frm_ensure_a017 补建或回写条件
    ls_eine-price_date = <out>-datet.
*   采购组为空不报错，仍然调用函数
    ls_eine-pur_group  = lv_ekgrp.
    ls_eine-tax_code   = gv_tax.
*   计划交货时间：组件 MARC-PLIFZ，空则配置 PLANDEL
    ls_eine-plnd_delry = lv_plifz.
*   NRM_PO_QTY 对应信息记录标准数量 EINE-NORBM，来源配置 STANDQU。空则留空，不报错
    ls_eine-nrm_po_qty = gv_standqu.
    ls_eine-conv_num1  = 1.
    ls_eine-conv_den1  = 1.
    APPEND ls_eine TO lt_eine.

    CLEAR ls_einex.
    ls_einex-eine_indx  = '01'.
    ls_einex-info_rec   = lv_org.
    ls_einex-purch_org  = 'X'.
    ls_einex-plant      = 'X'.
    ls_einex-info_type  = 'X'.
    ls_einex-net_price  = 'X'.
    ls_einex-price_unit = 'X'.
    ls_einex-orderpr_un = 'X'.
    ls_einex-currency   = 'X'.
    ls_einex-price_date = 'X'.
*   采购组、交期、标准数量为空时不打 X，避免函数改成空或因此报错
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

    CALL FUNCTION 'ME_INFORECORD_MAINTAIN_MULTI'
      EXPORTING
        testrun = lv_test
      TABLES
        t_eina  = lt_eina
        t_einax = lt_einax
        t_eine  = lt_eine
        t_einex = lt_einex
        return  = lt_ret.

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

*   已有信息记录时，函数返回成功也不会改 EINE-NETPR，ME13 净价保持原值
*   提交后再回写净价和有效至；A017 缺失时必须新建，不能只改 KONP
    IF lv_upd = 'X'.
      SELECT SINGLE netpr
        FROM eine
        INTO lv_now
       WHERE infnr = lv_infnr
         AND ekorg = <out>-ekorg
         AND werks = p_werks
         AND esokz = '0'.
      IF sy-subrc <> 0.
        <out>-status = '报错'.
        lv_txt = '采购组织数据不存在，净价未写入'.
        <out>-msg = lv_txt.
        PERFORM frm_log USING <out>-matnr <out>-ekorg <out>-lifnr 'E009' lv_txt.
        CONTINUE.
      ENDIF.
      IF lv_now <> <out>-netpr.
        IF <out>-datet IS INITIAL.
          UPDATE eine
             SET netpr = <out>-netpr
           WHERE infnr = lv_infnr
             AND ekorg = <out>-ekorg
             AND werks = p_werks
             AND esokz = '0'.
        ELSE.
          UPDATE eine
             SET netpr = <out>-netpr
                 prdat = <out>-datet
           WHERE infnr = lv_infnr
             AND ekorg = <out>-ekorg
             AND werks = p_werks
             AND esokz = '0'.
        ENDIF.
        IF sy-subrc <> 0.
          <out>-status = '报错'.
          lv_txt = '净价未写入信息记录'.
          <out>-msg = lv_txt.
          PERFORM frm_log USING <out>-matnr <out>-ekorg <out>-lifnr 'E009' lv_txt.
          CONTINUE.
        ENDIF.
        COMMIT WORK AND WAIT.
      ENDIF.

      SELECT SINGLE netpr
        FROM eine
        INTO lv_now
       WHERE infnr = lv_infnr
         AND ekorg = <out>-ekorg
         AND werks = p_werks
         AND esokz = '0'.
      IF lv_now <> <out>-netpr.
        <out>-status = '报错'.
        lv_txt = '净价未写入信息记录'.
        <out>-msg = lv_txt.
        PERFORM frm_log USING <out>-matnr <out>-ekorg <out>-lifnr 'E009' lv_txt.
        CONTINUE.
      ENDIF.
      <out>-status = '已更新'.
      lv_txt = '已更新净价'.
    ELSE.
      SELECT SINGLE infnr
        FROM eina
        INTO <out>-infnr
       WHERE matnr = <out>-matnr
         AND lifnr = gv_lifnr
         AND loekz = space.
      IF <out>-infnr IS NOT INITIAL.
        lv_infnr = <out>-infnr.
        SELECT SINGLE netpr
          FROM eine
          INTO lv_now
         WHERE infnr = lv_infnr
           AND ekorg = <out>-ekorg
           AND werks = p_werks
           AND esokz = '0'.
        IF sy-subrc = 0 AND lv_now <> <out>-netpr.
          IF <out>-datet IS INITIAL.
            UPDATE eine
               SET netpr = <out>-netpr
             WHERE infnr = lv_infnr
               AND ekorg = <out>-ekorg
               AND werks = p_werks
               AND esokz = '0'.
          ELSE.
            UPDATE eine
               SET netpr = <out>-netpr
                   prdat = <out>-datet
             WHERE infnr = lv_infnr
               AND ekorg = <out>-ekorg
               AND werks = p_werks
               AND esokz = '0'.
          ENDIF.
          IF sy-subrc = 0.
            COMMIT WORK AND WAIT.
          ENDIF.
        ENDIF.
      ENDIF.
      <out>-status = '已创建'.
      lv_txt = '已创建信息记录'.
    ENDIF.

*   工厂级信息记录价格条件：有 A017 则回写 KONP；没有则号码段新建 A017/KONH/KONP
    lv_sttxt = lv_txt.
    CLEAR: lv_cond, lv_txt.
    PERFORM frm_ensure_a017
      USING <out>-matnr
            <out>-ekorg
            gv_lifnr
            p_werks
            <out>-netpr
            <out>-waers
            <out>-peinh
            <out>-meins
            <out>-datef
            <out>-datet
            p_datum
      CHANGING lv_cond
               lv_txt.
    IF lv_cond IS INITIAL.
      <out>-status = '报错'.
      <out>-msg = lv_txt.
      PERFORM frm_log USING <out>-matnr <out>-ekorg <out>-lifnr 'E009' lv_txt.
      CONTINUE.
    ENDIF.
    CONCATENATE lv_sttxt lv_txt INTO lv_txt SEPARATED BY space.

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
*& Form frm_ensure_a017
*&---------------------------------------------------------------------*
*& 按标准 ME_INFORECORD_MAINTAIN：新价格段建新条件，不改 NET_PRICE
*& 金额一致：已存在。金额不同/缺失：先 FM 建新段；若旧 A017 仍覆盖新起点
*& 再 INSERT 缩短 DATBI 的 A017 并只删旧键行（保留 KONP；不改 KONH-DATBI）
*&---------------------------------------------------------------------*
FORM frm_ensure_a017 USING iv_matnr TYPE matnr
                           iv_ekorg TYPE ekorg
                           iv_lifnr TYPE lifnr
                           iv_werks TYPE werks_d
                           iv_netpr TYPE zcnmmt0034-netpr
                           iv_waers TYPE waers
                           iv_peinh TYPE zcnmmt0034-peinh
                           iv_meins TYPE meins
                           iv_datef TYPE zcnmmt0034-datef
                           iv_datet TYPE zcnmmt0034-datet
                           iv_datum TYPE datum
                  CHANGING cv_ok  TYPE c
                           cv_msg TYPE string.

  DATA: lt_knumh TYPE STANDARD TABLE OF knumh WITH EMPTY KEY,
        lt_split TYPE STANDARD TABLE OF knumh WITH EMPTY KEY,
        lv_knumh TYPE knumh,
        lv_kschl TYPE kschl,
        lv_kbetr TYPE konp-kbetr,
        lv_kpein TYPE konp-kpein,
        lv_kmein TYPE konp-kmein,
        lv_konwa TYPE konp-konwa,
        lv_peinh TYPE zcnmmt0034-peinh,
        lv_base  TYPE konp-kpein,
        lv_left  TYPE p LENGTH 16 DECIMALS 4,
        lv_right TYPE p LENGTH 16 DECIMALS 4,
        lv_same  TYPE c,
        lv_diff  TYPE c,
        lv_split TYPE c,
        lv_datab TYPE datum,
        lv_datbi TYPE datum,
        lv_oldbi TYPE datum,
        lv_datbi_old TYPE datum,
        lv_infnr TYPE infnr,
        ls_a017  TYPE a017,
        ls_eina  TYPE mewieina,
        ls_einax TYPE mewieinax,
        ls_eine  TYPE mewieine,
        ls_einex TYPE mewieinex,
        ls_val   TYPE mewivalidity,
        ls_cond  TYPE mewicondition,
        ls_ret   TYPE bapiret2,
        lt_val   TYPE STANDARD TABLE OF mewivalidity,
        lt_cond  TYPE STANDARD TABLE OF mewicondition,
        lt_ret   TYPE mewi_t_return.

  CLEAR: cv_ok, cv_msg.
  lv_peinh = iv_peinh.
  IF lv_peinh IS INITIAL.
    lv_peinh = 1.
  ENDIF.

* 新段有效从：优先价格表 DATEF；DATEF 空才用选择屏幕日期
  IF iv_datef IS NOT INITIAL.
    lv_datab = iv_datef.
  ELSE.
    lv_datab = iv_datum.
  ENDIF.
  IF iv_datet IS NOT INITIAL.
    lv_datbi = iv_datet.
  ELSE.
    lv_datbi = '99991231'.
  ENDIF.
  IF lv_datbi IS INITIAL OR lv_datbi < lv_datab.
    lv_datbi = '99991231'.
  ENDIF.

* 当前有效的工厂级条件
  SELECT knumh
    FROM a017
    INTO TABLE lt_knumh
   WHERE kappl = 'M'
     AND lifnr = iv_lifnr
     AND matnr = iv_matnr
     AND ekorg = iv_ekorg
     AND werks = iv_werks
     AND esokz = '0'
     AND datab <= iv_datum
     AND datbi >= iv_datum.

  LOOP AT lt_knumh INTO lv_knumh.
    CLEAR: lv_kbetr, lv_kpein, lv_kmein, lv_konwa.
    SELECT SINGLE kbetr kpein kmein konwa
      FROM konp
      INTO (lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
     WHERE knumh = lv_knumh
       AND kopos = '01'
       AND loevm_ko = space.
    IF sy-subrc <> 0.
      SELECT SINGLE kbetr kpein kmein konwa
        FROM konp
        INTO (lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
       WHERE knumh = lv_knumh
         AND loevm_ko = space.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
    ENDIF.

    lv_base = lv_kpein.
    IF lv_base IS INITIAL.
      lv_base = 1.
    ENDIF.
    IF lv_konwa = iv_waers AND lv_kmein = iv_meins.
      lv_same = 'X'.
      lv_left = lv_kbetr * lv_peinh.
      lv_right = iv_netpr * lv_base.
      IF lv_left <> lv_right.
        lv_diff = 'X'.
        APPEND lv_knumh TO lt_split.
      ENDIF.
    ENDIF.
  ENDLOOP.

* 金额已一致：不定界、不新建；仍回写 ME13 抬头净价/价格日期
  IF lt_knumh IS NOT INITIAL AND lv_same = 'X' AND lv_diff IS INITIAL.
    CLEAR lv_infnr.
    SELECT SINGLE infnr
      FROM eina
      INTO lv_infnr
     WHERE matnr = iv_matnr
       AND lifnr = iv_lifnr
       AND loekz = space.
    IF lv_infnr IS INITIAL.
      cv_msg = '信息记录不存在，无法写净价'.
      RETURN.
    ENDIF.

    CLEAR lv_datbi_old.
    READ TABLE lt_knumh INTO lv_knumh INDEX 1.
    IF sy-subrc = 0.
      SELECT SINGLE datbi
        FROM a017
        INTO lv_datbi_old
       WHERE kappl = 'M'
         AND lifnr = iv_lifnr
         AND matnr = iv_matnr
         AND ekorg = iv_ekorg
         AND werks = iv_werks
         AND esokz = '0'
         AND knumh = lv_knumh
         AND datab <= iv_datum
         AND datbi >= iv_datum.
    ENDIF.
    IF lv_datbi_old IS INITIAL.
      IF iv_datet IS NOT INITIAL.
        lv_datbi_old = iv_datet.
      ELSE.
        lv_datbi_old = lv_datbi.
      ENDIF.
    ENDIF.

    IF lv_datbi_old IS INITIAL.
      UPDATE eine
         SET netpr = iv_netpr
       WHERE infnr = lv_infnr
         AND ekorg = iv_ekorg
         AND werks = iv_werks
         AND esokz = '0'.
    ELSE.
      UPDATE eine
         SET netpr = iv_netpr
             prdat = lv_datbi_old
       WHERE infnr = lv_infnr
         AND ekorg = iv_ekorg
         AND werks = iv_werks
         AND esokz = '0'.
    ENDIF.
    IF sy-subrc <> 0.
      cv_msg = '信息记录净价未写入'.
      RETURN.
    ENDIF.
    COMMIT WORK AND WAIT.

    cv_ok = 'X'.
    cv_msg = '价格条件已存在且金额一致'.
    RETURN.
  ENDIF.

  IF lt_split IS NOT INITIAL.
    lv_split = 'X'.
  ENDIF.

* 标准路径：ME_INFORECORD_MAINTAIN 建新条件段（COND_VALIDITY + CONDITION）
* 有条件时不要填 NET_PRICE，否则会报「请维护净价或条件」
  CLEAR lv_kschl.
  SELECT SINGLE kschl
    FROM a017
    INTO lv_kschl
   WHERE kappl = 'M'
     AND lifnr = iv_lifnr
     AND matnr = iv_matnr
     AND ekorg = iv_ekorg
     AND werks = iv_werks
     AND esokz = '0'.
  IF lv_kschl IS INITIAL.
    lv_kschl = 'PB00'.
  ENDIF.

  CLEAR lv_infnr.
  SELECT SINGLE infnr
    FROM eina
    INTO lv_infnr
   WHERE matnr = iv_matnr
     AND lifnr = iv_lifnr
     AND loekz = space.
  IF lv_infnr IS INITIAL.
    cv_msg = '信息记录不存在，无法写价格条件'.
    RETURN.
  ENDIF.

  SELECT SINGLE infnr
    FROM eine
    INTO lv_infnr
   WHERE infnr = lv_infnr
     AND ekorg = iv_ekorg
     AND werks = iv_werks
     AND esokz = '0'.
  IF sy-subrc <> 0.
    cv_msg = '采购组织数据不存在，无法写价格条件'.
    RETURN.
  ENDIF.

  CLEAR: ls_eina, ls_einax, ls_eine, ls_einex, ls_val, ls_cond.
  CLEAR: lt_val, lt_cond, lt_ret.

  ls_eina-info_rec = lv_infnr.
  ls_eina-vendor = iv_lifnr.
  ls_eina-material = iv_matnr.
  ls_einax-info_rec = 'X'.
  ls_einax-vendor = 'X'.
  ls_einax-material = 'X'.

  ls_eine-info_rec = lv_infnr.
  ls_eine-purch_org = iv_ekorg.
  ls_eine-plant = iv_werks.
  ls_eine-info_type = '0'.
  ls_einex-info_rec = 'X'.
  ls_einex-purch_org = 'X'.
  ls_einex-plant = 'X'.
  ls_einex-info_type = 'X'.

  ls_val-plant = iv_werks.
  ls_val-valid_from = lv_datab.
  ls_val-valid_to = lv_datbi.
  APPEND ls_val TO lt_val.

  ls_cond-cond_type = lv_kschl.
  ls_cond-cond_value = iv_netpr.
  ls_cond-currency = iv_waers.
  ls_cond-cond_p_unt = lv_peinh.
  ls_cond-cond_unit = iv_meins.
  APPEND ls_cond TO lt_cond.

  CALL FUNCTION 'ME_INFORECORD_MAINTAIN'
    EXPORTING
      i_eina        = ls_eina
      i_einax       = ls_einax
      i_eine        = ls_eine
      i_einex       = ls_einex
    TABLES
      cond_validity = lt_val
      condition     = lt_cond
      return        = lt_ret.

  CLEAR cv_msg.
  LOOP AT lt_ret INTO ls_ret WHERE type CA 'AEX'.
    cv_msg = ls_ret-message.
    EXIT.
  ENDLOOP.
  IF cv_msg IS NOT INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    RETURN.
  ENDIF.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.

* FM 若未把旧段收到新起点前一天：只改 A017 键（INSERT 缩短行 + 删旧 DATBI 行）
* 保留同一 KNUMH/KONP 旧价；不 UPDATE KONH-DATBI（SAP 提前结束时 KONH 仍保留原结束日）
  IF lv_split = 'X'.
    lv_oldbi = lv_datab - 1.
    LOOP AT lt_split INTO lv_knumh.
      CLEAR ls_a017.
      SELECT SINGLE *
        FROM a017
        INTO ls_a017
       WHERE kappl = 'M'
         AND lifnr = iv_lifnr
         AND matnr = iv_matnr
         AND ekorg = iv_ekorg
         AND werks = iv_werks
         AND esokz = '0'
         AND knumh = lv_knumh
         AND datab <= iv_datum
         AND datbi >= lv_datab.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF lv_oldbi < ls_a017-datab OR lv_oldbi = ls_a017-datbi.
        CONTINUE.
      ENDIF.

      lv_datbi_old = ls_a017-datbi.
      ls_a017-datbi = lv_oldbi.
      INSERT a017 FROM ls_a017.
      IF sy-subrc <> 0.
        cv_msg = '旧价格条件定界失败'.
        ROLLBACK WORK.
        RETURN.
      ENDIF.

      DELETE FROM a017
       WHERE kappl = ls_a017-kappl
         AND kschl = ls_a017-kschl
         AND lifnr = ls_a017-lifnr
         AND matnr = ls_a017-matnr
         AND ekorg = ls_a017-ekorg
         AND werks = ls_a017-werks
         AND esokz = ls_a017-esokz
         AND datbi = lv_datbi_old
         AND datab = ls_a017-datab
         AND knumh = ls_a017-knumh.
      IF sy-subrc <> 0.
        cv_msg = '旧价格条件定界失败'.
        ROLLBACK WORK.
        RETURN.
      ENDIF.
    ENDLOOP.
    COMMIT WORK AND WAIT.
  ENDIF.

* 再读一次，确认新段 A017 已落库且金额正确
  CLEAR: lt_knumh, lv_same, lv_diff.
  SELECT knumh
    FROM a017
    INTO TABLE lt_knumh
   WHERE kappl = 'M'
     AND lifnr = iv_lifnr
     AND matnr = iv_matnr
     AND ekorg = iv_ekorg
     AND werks = iv_werks
     AND esokz = '0'
     AND datab <= iv_datum
     AND datbi >= iv_datum.
  IF lt_knumh IS INITIAL.
    SELECT knumh
      FROM a017
      INTO TABLE lt_knumh
     WHERE kappl = 'M'
       AND lifnr = iv_lifnr
       AND matnr = iv_matnr
       AND ekorg = iv_ekorg
       AND werks = iv_werks
       AND esokz = '0'
       AND datab = lv_datab
       AND datbi = lv_datbi.
  ENDIF.
  IF lt_knumh IS INITIAL.
    cv_msg = '价格条件未写入A017'.
    RETURN.
  ENDIF.

  LOOP AT lt_knumh INTO lv_knumh.
    CLEAR: lv_kbetr, lv_kpein, lv_kmein, lv_konwa.
    SELECT SINGLE kbetr kpein kmein konwa
      FROM konp
      INTO (lv_kbetr, lv_kpein, lv_kmein, lv_konwa)
     WHERE knumh = lv_knumh
       AND loevm_ko = space.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.
    lv_base = lv_kpein.
    IF lv_base IS INITIAL.
      lv_base = 1.
    ENDIF.
    IF lv_konwa = iv_waers AND lv_kmein = iv_meins.
      lv_same = 'X'.
      lv_left = lv_kbetr * lv_peinh.
      lv_right = iv_netpr * lv_base.
      IF lv_left <> lv_right.
        lv_diff = 'X'.
      ENDIF.
    ENDIF.
  ENDLOOP.

  IF lv_same IS INITIAL OR lv_diff = 'X'.
    cv_msg = '价格条件金额未写入'.
    RETURN.
  ENDIF.

* ME13 抬头净价：条件已写好后再改 EINE，不把 NET_PRICE 和条件一起传给 FM
  IF lv_datbi IS INITIAL.
    UPDATE eine
       SET netpr = iv_netpr
     WHERE infnr = lv_infnr
       AND ekorg = iv_ekorg
       AND werks = iv_werks
       AND esokz = '0'.
  ELSE.
    UPDATE eine
       SET netpr = iv_netpr
           prdat = lv_datbi
     WHERE infnr = lv_infnr
       AND ekorg = iv_ekorg
       AND werks = iv_werks
       AND esokz = '0'.
  ENDIF.
  IF sy-subrc <> 0.
    cv_msg = '信息记录净价未写入'.
    RETURN.
  ENDIF.
  COMMIT WORK AND WAIT.

  cv_ok = 'X'.
  IF lv_split = 'X'.
    cv_msg = '已定界旧条件并写入新价格条件'.
  ELSE.
    cv_msg = '已写入价格条件'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_log
*&---------------------------------------------------------------------*
*& 写一条日志到 ZCNMMT0034LOG，功能固定 FUN
*&---------------------------------------------------------------------*
FORM frm_log USING iv_matnr TYPE matnr
                   iv_ekorg TYPE ekorg
                   iv_lifnr TYPE lifnr
                   iv_no    TYPE char20
                   iv_msg   TYPE string.

  DATA: ls   TYPE zcnmmt0034log,
        lv_n TYPE n LENGTH 10.

  lv_n = gv_seq.
  lv_n = lv_n + 1.
  gv_seq = lv_n.

  ls-mandt  = sy-mandt.
  ls-seq    = gv_seq.
  ls-zfunc  = 'FUN'.
  ls-matnr  = iv_matnr.
  ls-werks  = gv_plant.
  ls-ekorg  = iv_ekorg.
  ls-lifnr  = iv_lifnr.
  ls-datum  = sy-datum.
  ls-uzeit  = sy-uzeit.
  ls-zmsgno = iv_no.
  IF strlen( iv_msg ) > 255.
    ls-zmsg = iv_msg(255).
  ELSE.
    ls-zmsg = iv_msg.
  ENDIF.
  INSERT zcnmmt0034log FROM ls.
  IF iv_no(1) = 'E'.
    APPEND iv_msg TO gt_err.
    gv_err = gv_err + 1.
  ENDIF.
  WRITE: / ls-zmsg.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_mail
*&---------------------------------------------------------------------*
*& 把本次报错清单合成一封邮件，发给 INMAILINFO
*&---------------------------------------------------------------------*
FORM frm_mail.

  DATA: ls_doc TYPE sodocchgi1,
        lt_txt TYPE soli_tab,
        ls_txt TYPE soli,
        lt_rec TYPE STANDARD TABLE OF somlreci1,
        ls_rec TYPE somlreci1,
        lv_msg TYPE string,
        lv_cnt TYPE i.

  IF gv_mail IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E010' '未配置报错邮件(INMAILINFO)，未发送邮件'.
    RETURN.
  ENDIF.

  ls_doc-obj_name  = 'ZCNMMR0035'.
  ls_doc-obj_descr = '散件PIR解密建信息记录报错'.
  LOOP AT gt_err INTO lv_msg.
    IF strlen( lv_msg ) > 255.
      ls_txt-line = lv_msg(255).
    ELSE.
      ls_txt-line = lv_msg.
    ENDIF.
    APPEND ls_txt TO lt_txt.
  ENDLOOP.
  DESCRIBE TABLE lt_txt LINES lv_cnt.
  ls_doc-doc_size = lv_cnt * 255.
  ls_rec-receiver = gv_mail.
  ls_rec-rec_type = 'U'.
  APPEND ls_rec TO lt_rec.
  CALL FUNCTION 'SO_NEW_DOCUMENT_SEND_API1'
    EXPORTING
      document_data = ls_doc
      put_in_outbox = 'X'
      commit_work   = ' '
    TABLES
      object_content = lt_txt
      receivers      = lt_rec
    EXCEPTIONS
      OTHERS = 1.
  IF sy-subrc <> 0.
    PERFORM frm_log USING '' '' '' 'E010' '邮件发送失败'.
  ENDIF.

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
