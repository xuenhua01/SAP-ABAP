*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0033_F01
*& 相对你 2026-11-26 粘贴版：仅改取价
*& 1) frm_create_po 不再调用 price_components
*& 2) frm_bapi_create 循环用信息记录净价，不再写死 net_price = 1
*& 3) 文末增加 frm_get_pir_price
*&---------------------------------------------------------------------*
FORM frm_get_data .
  IF gv_flg IS INITIAL.
    PERFORM read_headers.
  ELSE.
    PERFORM read_old_data.
  ENDIF .

ENDFORM.

FORM read_old_data .
  SELECT matnr, werks, stlan, MAX( stlal ) AS stlal
    FROM mast
   WHERE matnr IN @s_pack
     AND werks  = @p_werks
     AND stlan  = '1'
   GROUP BY matnr, werks, stlan
    INTO TABLE @DATA(lt_max_mast).

  IF lt_max_mast IS NOT INITIAL.
    SELECT a~*,
           a~zstatus AS status2,
           a~message AS status_text,
           b~bdter,
           c~stlan,
           c~stlnr,
           c~stlal
      FROM zmmt0033_head AS a
     INNER JOIN resb AS b
        ON b~rsnum = a~rsnum
       AND b~xloek IS INITIAL
      LEFT JOIN mast AS c
        ON  c~matnr = a~zpackage
       AND c~werks = @p_werks
       AND c~stlan = '1'
      FOR ALL ENTRIES IN @lt_max_mast
     WHERE c~matnr = @lt_max_mast-matnr
       AND c~werks = @lt_max_mast-werks
       AND c~stlan = @lt_max_mast-stlan
       AND c~stlal = @lt_max_mast-stlal
       AND a~werks = @p_werks
       AND a~zpackage IN @s_pack
       AND a~rsnum    IN @s_rsnum
       AND a~ebeln    IN @s_ebeln
       AND a~zstatus  IN @s_status
     INTO CORRESPONDING FIELDS OF TABLE @gt_header.
  ENDIF.

  LOOP AT gt_header ASSIGNING FIELD-SYMBOL(<hdr>).
    PERFORM frm_wbs_by_rsnum USING <hdr>-rsnum CHANGING <hdr>-pspel.
    PERFORM frm_status2_txt USING <hdr>-status2 CHANGING <hdr>-status2_txt.
    CLEAR <hdr>-zvbeln_ir.
    SELECT zpir
      FROM zcnppt0024
      INTO <hdr>-zvbeln_ir
      UP TO 1 ROWS
      WHERE rsnum = <hdr>-rsnum
        AND zpir <> ''
      ORDER BY ztsqr DESCENDING ztssj DESCENDING.
    ENDSELECT.
  ENDLOOP.

ENDFORM.

FORM frm_wbs_by_rsnum USING iv_rsnum TYPE rsnum
                      CHANGING cv_pspel TYPE aufk-pspel.
  DATA lv_aufnr TYPE aufnr.
  CLEAR cv_pspel.
  SELECT SINGLE aufnr
    FROM resb
    INTO @lv_aufnr
    WHERE rsnum = @iv_rsnum
      AND xloek = @space
      AND aufnr <> @space.
  IF lv_aufnr IS INITIAL.
    RETURN.
  ENDIF.
  SELECT SINGLE pspel
    FROM aufk
    INTO @cv_pspel
    WHERE aufnr = @lv_aufnr.
ENDFORM.

FORM frm_create_po CHANGING cs_header TYPE ty_header.
  DATA lv_bom_json TYPE string.
  DATA lt_adapter_errors TYPE tt_messages.

  IF cs_header-status2 = '20' OR cs_header-status2 = '40' OR cs_header-flg = 'X'.
    cs_header-status = 'E'.
    cs_header-msg = '当前状态不允许创建PO'.
    RETURN.
  ENDIF.

  SELECT SINGLE ebeln
    FROM zmmt0033_head
    WHERE rsnum = @cs_header-rsnum
      AND ebeln <> @space
    INTO @DATA(lv_existing).

  IF sy-subrc = 0.
    cs_header-status = 'E'.
    cs_header-msg = '历史已存在PO，请核对处理记录'.
    RETURN.
  ENDIF.

  PERFORM frm_read_reservation USING cs_header.

  zcl_pkg_adapter=>read_bom(
    EXPORTING
      iv_werks    = cs_header-werks
      iv_material = cs_header-zpackage
      iv_stlan    = cs_header-stlan
      iv_stlal    = cs_header-stlal
      iv_date     = sy-datum
    IMPORTING
      ev_json     = lv_bom_json
      et_errors   = lt_adapter_errors ).

  APPEND LINES OF lt_adapter_errors TO gt_errors.

  IF lt_adapter_errors IS INITIAL.
    TRY.
        /ui2/cl_json=>deserialize(
          EXPORTING
            json = lv_bom_json
          CHANGING
            data = gt_detail ).
      CATCH cx_root INTO DATA(lx_json).
        APPEND lx_json->get_text( ) TO gt_errors.
    ENDTRY.
  ENDIF.

  IF gt_detail IS NOT INITIAL.
    DATA: BEGIN OF ls_frven,
            matnr TYPE c LENGTH 40,
          END OF ls_frven,
          lt_frven LIKE STANDARD TABLE OF ls_frven,
          lv_fr_in TYPE matnr.
    SELECT matnr
      FROM zmatfrven
      INTO TABLE @lt_frven
     WHERE werks = @cs_header-werks
       AND sele_func = 'MATFRVEN'.
    LOOP AT lt_frven INTO ls_frven.
      CLEAR lv_fr_in.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = ls_frven-matnr
        IMPORTING
          output = lv_fr_in
        EXCEPTIONS
          OTHERS = 1.
      IF sy-subrc = 0 AND lv_fr_in IS NOT INITIAL.
        DELETE gt_detail WHERE matnr = lv_fr_in.
      ENDIF.
    ENDLOOP.
  ENDIF.

  IF gt_detail IS INITIAL.
    APPEND '散件包没有可创建的有效BOM组件行' TO gt_errors.
  ELSE.
    SELECT SINGLE * FROM resb INTO  @DATA(ls_resb) WHERE rsnum = @cs_header-rsnum.
    IF sy-subrc = 0 .
      SELECT SINGLE * FROM afpo  INTO @DATA(ls_afpo) WHERE aufnr = @ls_resb-aufnr.
      IF sy-subrc = 0 OR ls_afpo-psmng IS NOT INITIAL.
        LOOP AT gt_detail ASSIGNING FIELD-SYMBOL(<ls_component>).
          IF <ls_component>-matnr IS INITIAL
             OR <ls_component>-quantity <= 0
             OR <ls_component>-unit IS INITIAL.
            APPEND |BOM行{ <ls_component>-bom_ref }物料、数量或单位无效| TO gt_errors.
          ELSE.
            <ls_component>-quantity = <ls_component>-quantity * ls_afpo-psmng.
          ENDIF.
        ENDLOOP.

        SELECT SINGLE * FROM aufk INTO @DATA(ls_aufk) WHERE aufnr = @ls_resb-aufnr.
        IF ls_aufk-pspel IS INITIAL.
          APPEND '预留WBS无有效数据' TO gt_errors.
        ELSE.
          DATA: lv_psphi TYPE prps-psphi,
                lv_proj  TYPE ps_pspid.
          SELECT SINGLE posid, psphi
            FROM prps
            WHERE pspnr = @ls_aufk-pspel
            INTO (@gv_wbs, @lv_psphi).
          IF sy-subrc <> 0.
            APPEND '预留WBS内部编号无法转换为外部编码' TO gt_errors.
          ENDIF.
          IF lv_psphi IS NOT INITIAL.
            CALL FUNCTION 'CONVERSION_EXIT_KONPD_OUTPUT'
              EXPORTING
                input  = lv_psphi
              IMPORTING
                output = lv_proj.
          ENDIF.
          SELECT SINGLE k~bukrs
            FROM t001w AS w
            INNER JOIN t001k AS k ON k~bwkey = w~bwkey
            WHERE w~werks = @p_werks
            INTO @DATA(lv_bukrs).
          IF lv_proj IS NOT INITIAL AND lv_bukrs IS NOT INITIAL.
            SELECT SINGLE lgort
              FROM zmmt0031
              WHERE project = @lv_proj
                AND bukrs_ly = @lv_bukrs
              INTO @gv_lgort.
          ENDIF.
          IF gv_lgort IS INITIAL.
            APPEND '未取到履约公司库位' TO gt_errors.
          ENDIF.
        ENDIF.

      ELSE.
        APPEND |预留单对应订单项目计划总数量无有效数据| TO gt_errors.
      ENDIF.
    ELSE.
      APPEND |预留单对应订单号无有效数据| TO gt_errors.
    ENDIF.
  ENDIF.

* 价格接口已改为独立 Job 更新信息记录，创建 PO 不再调 REST 取价
*  IF gt_errors IS INITIAL.
*    PERFORM price_components CHANGING cs_header.
*  ENDIF.

  IF gt_errors IS NOT INITIAL.
    cs_header-status2 = '30'.
    cs_header-status = 'E'.
    cs_header-msg    = '创建失败'.
    PERFORM frm_save_result CHANGING cs_header.
    RETURN.
  ENDIF.

  IF lines( gt_detail ) > 9999.
    APPEND 'BOM行数超出采购订单行号容量' TO gt_errors.
    cs_header-status = 'E'.
    cs_header-msg    = 'BOM行数超出采购订单行号容量'.
    cs_header-status2 = '30'.
    PERFORM frm_save_result CHANGING cs_header.
    RETURN.
  ENDIF.

  PERFORM frm_bapi_create CHANGING cs_header.

  IF gt_errors IS NOT INITIAL OR cs_header-ebeln IS INITIAL.
    cs_header-status2 = '30'.
    cs_header-status  = 'E'.
    cs_header-msg     = '创建失败'.
  ELSE.
    " 黄字：创建 PO 成功 → 独立需求状态=活动
    IF cs_header-zir_stat IS INITIAL.
      cs_header-zir_stat = '活动'.
    ENDIF.
  ENDIF.
  PERFORM frm_save_result CHANGING cs_header.

ENDFORM.

FORM frm_bapi_create CHANGING is_header TYPE ty_header.
  DATA: ls_head     TYPE bapimepoheader,
        ls_headx    TYPE bapimepoheaderx,
        lt_items    TYPE STANDARD TABLE OF bapimepoitem,
        lt_itemsx   TYPE STANDARD TABLE OF bapimepoitemx,
        lt_sched    TYPE STANDARD TABLE OF bapimeposchedule,
        lt_schedx   TYPE STANDARD TABLE OF bapimeposchedulx,
        lt_account  TYPE STANDARD TABLE OF bapimepoaccount,
        lt_accountx TYPE STANDARD TABLE OF bapimepoaccountx,
        lt_return   TYPE STANDARD TABLE OF bapiret2,
        lv_item     TYPE ebelp.
  DATA: lv_taxcode TYPE mwskz,
        lv_vendor  TYPE lifnr,
        lv_ekorg   TYPE ekorg,
        lv_ekgrp   TYPE ekgrp,
        lv_netpr   TYPE bapimepoitem-net_price,
        lv_peinh   TYPE bapimepoitem-price_unit,
        lv_bprme   TYPE bapimepoitem-po_unit,
        lv_waers   TYPE waers,
        lv_subrc   TYPE sysubrc.

  SELECT SINGLE k~bukrs
    FROM t001w AS w
    INNER JOIN t001k AS k ON k~bwkey = w~bwkey
    WHERE w~werks = @p_werks
    INTO @ls_head-comp_code.

  SELECT SINGLE value1 FROM zcnmmcp01
    INTO lv_vendor
    WHERE bukrs     = ls_head-comp_code
      AND sele_func = 'ZCNMMR0033'
      AND sele_key  = 'VENDOR'
      AND rec_no    = '00000001'.
  IF lv_vendor IS INITIAL.
    lv_vendor = '1000'.
  ENDIF.

  SELECT SINGLE value1 FROM zcnmmcp01
    INTO lv_taxcode
    WHERE bukrs     = ls_head-comp_code
      AND sele_func = 'ZCNMMR0033'
      AND sele_key  = 'TAXCODE'
      AND rec_no    = '00000001'.

  SELECT SINGLE ekorg
    FROM t024w
    INTO lv_ekorg
    WHERE werks = p_werks.

  SELECT SINGLE ekgrp
    FROM marc
    INTO lv_ekgrp
   WHERE matnr = is_header-zpackage
     AND werks = p_werks.
  IF lv_ekgrp IS INITIAL.
    APPEND |散件包 { is_header-zpackage } 工厂 { p_werks } 未维护采购组 MARC-EKGRP| TO gt_errors.
    is_header-status2 = '30'.
    is_header-status  = 'E'.
    RETURN.
  ENDIF.

  ls_head-doc_type  = 'Z001'.
  ls_head-vendor    = |{ lv_vendor ALPHA = IN }|.
  ls_head-purch_org = lv_ekorg.
  ls_head-pur_group = lv_ekgrp.                 " 黄字：散件包 MARC-EKGRP，不写死 277
  ls_head-doc_date  = sy-datum.
  ls_head-collect_no = is_header-zpackage.      " EKKO-SUBMI，仅 10 位，超长截断待业务定

  LOOP AT gt_detail ASSIGNING FIELD-SYMBOL(<line>).
    CLEAR: lv_netpr, lv_peinh, lv_bprme, lv_waers, lv_subrc.
    PERFORM frm_get_pir_price
      USING    p_werks
               <line>-matnr
               ls_head-vendor
               lv_ekorg
      CHANGING lv_netpr
               lv_peinh
               lv_bprme
               lv_waers
               lv_subrc.
    IF lv_subrc <> 0.
      CONTINUE.
    ENDIF.
    <line>-price      = lv_netpr.
    <line>-price_unit = lv_peinh.
    <line>-currency   = lv_waers.
  ENDLOOP.

  IF gt_errors IS NOT INITIAL.
    RETURN.
  ENDIF.

  READ TABLE gt_detail INDEX 1 INTO DATA(ls_first).
  ls_head-currency = ls_first-currency.
  IF ls_head-currency IS INITIAL.
    ls_head-currency = lv_waers.
  ENDIF.

  ls_headx = VALUE #( comp_code  = 'X'
                      doc_type   = 'X'
                      vendor     = 'X'
                      purch_org  = 'X'
                      pur_group  = 'X'
                      doc_date   = 'X'
                      currency   = 'X'
                      collect_no = 'X' ).

  LOOP AT gt_detail ASSIGNING <line>.
    lv_item = lv_item + 10.
    <line>-ebelp = lv_item.

    APPEND VALUE #( po_item    = lv_item
                    material   = <line>-matnr
                    plant      = p_werks
                    stge_loc   = gv_lgort
                    quantity   = <line>-quantity
                    po_unit    = <line>-unit
                    orderpr_un = <line>-unit
                    net_price  = <line>-price
                    price_unit = <line>-price_unit
                    acctasscat = 'P'
                    tax_code   = lv_taxcode
                    po_price   = '1' ) TO lt_items.

    APPEND VALUE #( po_item    = lv_item
                    po_itemx   = 'X'
                    material   = 'X'
                    plant      = 'X'
                    stge_loc   = 'X'
                    quantity   = 'X'
                    po_unit    = 'X'
                    orderpr_un = 'X'
                    net_price  = 'X'
                    price_unit = 'X'
                    acctasscat = 'X'
                    tax_code   = 'X'
                    po_price   = 'X' ) TO lt_itemsx.

    APPEND VALUE #( po_item       = lv_item
                    sched_line    = '0001'
                    delivery_date = is_header-bdter
                    quantity      = <line>-quantity ) TO lt_sched.

    APPEND VALUE #( po_item       = lv_item
                    sched_line    = '0001'
                    po_itemx      = 'X'
                    sched_linex   = 'X'
                    delivery_date = 'X'
                    quantity      = 'X' ) TO lt_schedx.

    APPEND VALUE #( po_item     = lv_item
                    serial_no   = '01'
                    quantity    = <line>-quantity
                    wbs_element = gv_wbs ) TO lt_account.

    APPEND VALUE #( po_item     = lv_item
                    serial_no   = '01'
                    po_itemx    = 'X'
                    serial_nox  = 'X'
                    quantity    = 'X'
                    wbs_element = 'X' ) TO lt_accountx.
  ENDLOOP.

  CALL FUNCTION 'BAPI_PO_CREATE1'
    EXPORTING
      poheader         = ls_head
      poheaderx        = ls_headx
    IMPORTING
      exppurchaseorder = gv_po
    TABLES
      return           = lt_return
      poitem           = lt_items
      poitemx          = lt_itemsx
      poschedule       = lt_sched
      poschedulex      = lt_schedx
      poaccount        = lt_account
      poaccountx       = lt_accountx.

  LOOP AT lt_return INTO DATA(ls_return) WHERE type CA 'AEX'.
    APPEND |{ ls_return-id } { ls_return-number } { ls_return-message }|
      TO gt_errors.
    CLEAR ls_return.
  ENDLOOP.

  IF gt_errors IS NOT INITIAL OR gv_po IS INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    CLEAR gv_po.
    IF gt_errors IS INITIAL.
      APPEND '采购订单创建未返回有效PO号' TO gt_errors.
    ENDIF.
    is_header-status2 = '30'.
    is_header-status  = 'E'.
    is_header-msg     = '创建失败'.
    RETURN.
  ENDIF.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait   = 'X'
    IMPORTING
      return = ls_return.
  IF gv_po IS NOT INITIAL.
    is_header-ebeln   = gv_po.
    is_header-status2 = '20'.
    is_header-status  = 'S'.
    is_header-msg     = 'PO创建成功'.
  ELSE.
    is_header-status2 = '30'.
    is_header-status  = 'E'.
    is_header-msg     = '创建失败'.
  ENDIF.

ENDFORM.

FORM check_authority .
ENDFORM.

FORM read_headers .

  SELECT DISTINCT
         mast~matnr AS zpackage,
         mast~werks,
         mast~stlan,
         mast~stlnr,
         mast~stlal,
         resb~rsnum,
         resb~bdter
    FROM mast
    LEFT JOIN resb
      ON  resb~stlnr  = mast~stlnr
      AND resb~xloek  IS INITIAL
    WHERE EXISTS ( SELECT * FROM zcnppt0024
                     WHERE zcnppt0024~rsnum   = resb~rsnum
                       AND zcnppt0024~matnr_k = mast~matnr )
      AND mast~matnr IN @s_pack
      AND mast~werks  = @p_werks
      AND mast~stlan  = '1'
      AND mast~stlal  = ( SELECT MAX( m2~stlal )
                            FROM mast AS m2
                           WHERE m2~matnr = mast~matnr
                             AND m2~werks = mast~werks
                             AND m2~stlan = mast~stlan )

    INTO TABLE @DATA(lt_data).

  IF lt_data IS NOT INITIAL.
    SELECT *
      INTO TABLE @DATA(lt_zmmt0033_h)
      FROM zmmt0033_head
      WHERE werks = @p_werks
        AND zpackage IN @s_pack.

    SORT lt_data BY zpackage rsnum.
    DELETE ADJACENT DUPLICATES FROM lt_data COMPARING zpackage rsnum.

    LOOP AT lt_data INTO DATA(ls_data)
                                  GROUP BY ( zpackage = ls_data-zpackage
                                             size  = GROUP SIZE )
                                  INTO DATA(ls_group).
      LOOP AT GROUP ls_group INTO DATA(ls_member).
        MOVE-CORRESPONDING ls_member TO gs_header.
        EXIT.
      ENDLOOP.
      MOVE-CORRESPONDING ls_member TO gs_header.
      READ TABLE lt_zmmt0033_h INTO DATA(ls_zmmt0033_h) WITH KEY zpackage = gs_header-zpackage
                                                                 rsnum    = gs_header-rsnum.
      gs_header-status2     = ls_zmmt0033_h-zstatus.
      gs_header-status_text = ls_zmmt0033_h-message.
      PERFORM frm_status2_txt USING gs_header-status2 CHANGING gs_header-status2_txt.
      gs_header-ebeln       = ls_zmmt0033_h-ebeln.
      gs_header-zvbeln_so   = ls_zmmt0033_h-zvbeln_so.

      CLEAR gs_header-zvbeln_ir.
      SELECT zpir
        FROM zcnppt0024
        INTO gs_header-zvbeln_ir
        UP TO 1 ROWS
        WHERE rsnum = gs_header-rsnum
          AND zpir <> ''
        ORDER BY ztsqr DESCENDING ztssj DESCENDING.
      ENDSELECT.

      PERFORM frm_wbs_by_rsnum USING gs_header-rsnum CHANGING gs_header-pspel.

*     日志已是 50：直接显示日志状态和订单，不再做创建前检查
      IF gs_header-status2 = '50'.
        APPEND gs_header TO gt_header.
        CLEAR:ls_group,ls_zmmt0033_h,gs_header,ls_member.
        CONTINUE.
      ENDIF.

      IF ls_group-size > 1.
        gs_header-status = 'E'.
        gs_header-msg    = '找到多个不同的预留号,禁止创建PO'.
        gs_header-flg    = 'X'.
      ENDIF.
      APPEND gs_header TO gt_header.
      CLEAR:ls_group,ls_zmmt0033_h,gs_header,ls_member.
    ENDLOOP.

  ELSE.
    MESSAGE '未找到任何符合条件的预留号，请确认!' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
  ENDIF.

  SORT gt_header BY zpackage rsnum.
ENDFORM.

FORM display_details .
  TYPES: BEGIN OF ty_display,
           rsnum      TYPE rsnum,
           package    TYPE matnr,
           matnr      TYPE matnr,
           quantity   TYPE menge_d,
           unit       TYPE meins,
           price      TYPE netpr,
           price_unit TYPE bapimepoitem-price_unit,
           currency   TYPE waers,
           ebeln      TYPE ebeln,
           ebelp      TYPE ebelp,
         END OF ty_display.

  DATA lt_display TYPE STANDARD TABLE OF ty_display WITH EMPTY KEY.

  LOOP AT gt_header INTO DATA(ls_header) WHERE sel = 'X'.
    zcl_pkg_adapter=>get_detail(
      EXPORTING
        iv_werks       = ls_header-werks
        iv_package     = ls_header-zpackage
        iv_stlan       = ls_header-stlan
        iv_stlal       = ls_header-stlal
        iv_reservation = ls_header-rsnum
        iv_po          = ls_header-ebeln
      IMPORTING
        et_lines       = DATA(lt_lines)
        et_errors      = DATA(lt_errors) ).

    IF lt_errors IS NOT INITIAL.
      READ TABLE lt_errors INDEX 1 INTO DATA(lv_error).
      MESSAGE lv_error TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    DATA lv_waers TYPE waers.
    IF ls_header-ebeln IS NOT INITIAL.
      SELECT SINGLE waers
        FROM ekko
        WHERE ebeln = @ls_header-ebeln
        INTO @lv_waers.
    ENDIF.

    LOOP AT lt_lines INTO DATA(ls_line).
      DATA(ls_display) = CORRESPONDING ty_display( ls_line ).
      ls_display-rsnum   = ls_header-rsnum.
      ls_display-package = ls_header-zpackage.
      IF ls_display-currency IS INITIAL.
        ls_display-currency = lv_waers.
      ENDIF.
      APPEND ls_display TO lt_display.
    ENDLOOP.
  ENDLOOP.

  IF lt_display IS INITIAL.
    MESSAGE '请先选择有明细的预留' TYPE 'S'.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = DATA(lo_alv)
        CHANGING
          t_table      = lt_display ).

      lo_alv->get_columns( )->set_optimize( abap_true ).
      lo_alv->get_functions( )->set_all( abap_true ).
      lo_alv->display( ).

    CATCH cx_salv_msg INTO DATA(lx_alv).
      MESSAGE lx_alv->get_text( ) TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
ENDFORM.

FORM frm_execute  USING iv_action TYPE c.
  LOOP AT gt_header ASSIGNING FIELD-SYMBOL(<header>)
    WHERE sel = 'X'.
    CLEAR: gt_errors, gt_detail, gv_po, gv_locked.
    CALL FUNCTION 'ENQUEUE_EMRKPF'
      EXPORTING
        mandt          = sy-mandt
        rsnum          = <header>-rsnum
        _scope         = '1'
        _wait          = abap_false
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.
    IF sy-subrc <> 0.
      <header>-status = 'E'.
      <header>-msg = '该预留正在由其他会话处理，请稍后重试'.
      CONTINUE.
    ENDIF.
    gv_locked = abap_true.
    gv_action = iv_action.
    IF iv_action = 'AUTO'.
      CASE <header>-status2.
        WHEN '' OR '50'.
          gv_action = '&POST'.
        WHEN '20' OR '30'.
          gv_action = '&SEND'.
        WHEN OTHERS.
          CLEAR gv_action.
      ENDCASE.
    ENDIF.
    CASE gv_action.
      WHEN '&POST'.
        PERFORM frm_create_po CHANGING <header>.
      WHEN '&SEND'.
        PERFORM frm_send_po CHANGING <header>.
    ENDCASE.

    CALL FUNCTION 'DEQUEUE_EMRKPF'
      EXPORTING
        mandt = sy-mandt
        rsnum = <header>-rsnum.
  ENDLOOP.
ENDFORM.

FORM frm_status2_txt USING iv_status2 TYPE zmmt0033_head-zstatus
                     CHANGING cv_txt TYPE char20.
  CASE iv_status2.
    WHEN '10'.
      cv_txt = '未创建PO'.
    WHEN '20'.
      cv_txt = '已创建PO未发送'.
    WHEN '30'.
      cv_txt = '创建报错'.
    WHEN '40'.
      cv_txt = '发送报错'.
    WHEN '50'.
      cv_txt = '已创建PO已发送'.
    WHEN OTHERS.
      CLEAR cv_txt.
  ENDCASE.
ENDFORM.

FORM status_text CHANGING cs_header TYPE ty_header.
  CASE cs_header-status2.
    WHEN '10'.
      cs_header-status_text = '未创建PO'.
    WHEN '20'.
      cs_header-status_text = '已创建PO未发送'.
    WHEN '30'.
      cs_header-status_text = '创建报错'.
    WHEN '40'.
      cs_header-status_text = '发送报错'.
    WHEN '50'.
      cs_header-status_text = '已创建PO已发送'.
    WHEN OTHERS.
      cs_header-status_text = '技术待核对'.
  ENDCASE.
ENDFORM.

FORM frm_read_reservation  USING is_header TYPE ty_header.
  CLEAR: gv_date, gv_wbs, gv_lgort.

  SELECT *
    FROM resb
    WHERE rsnum = @is_header-rsnum
    INTO TABLE @DATA(lt_resb).

  READ TABLE lt_resb INTO DATA(ls_first) WITH KEY xloek = space.
  IF sy-subrc <> 0.
    APPEND '原预留不存在' TO gt_errors.
    RETURN.
  ENDIF.

*  LOOP AT lt_resb INTO DATA(ls_resb).
*    IF ls_resb-xloek = 'X'.
*      APPEND |预留行{ ls_resb-rspos }已标记删除| TO gt_errors.
*    ENDIF.
*
*    IF ls_resb-werks <> is_header-werks
*       OR ls_resb-bdter <> ls_first-bdter
*       OR ls_resb-pspel <> ls_first-pspel
*       OR ls_resb-lgort <> ls_first-lgort.
*      APPEND |预留行{ ls_resb-rspos }的工厂、日期、WBS或库位不一致| TO gt_errors.
*    ENDIF.
*  ENDLOOP.

  IF ls_first-bdter IS INITIAL.
    APPEND '预留需求日期为空' TO gt_errors.
    RETURN.
  ENDIF.

  gv_date  = ls_first-bdter.
ENDFORM.

FORM frm_save_result   CHANGING cs_header TYPE ty_header.
  DATA: ls_headlog TYPE zmmt0033_head,
        lt_itemlog TYPE TABLE OF zmmt0033_item,
        ls_itemlog TYPE zmmt0033_item,
        lv_datum   TYPE sy-datum,
        lv_uzeit   TYPE sy-uzeit,
        lv_text    TYPE string.
  CLEAR lv_text.
  lv_datum  = sy-datum.
  lv_uzeit  = sy-uzeit.
  PERFORM status_text CHANGING cs_header.
  PERFORM frm_status2_txt USING cs_header-status2 CHANGING cs_header-status2_txt.

  MOVE-CORRESPONDING cs_header TO ls_headlog.
  ls_headlog-zstatus = cs_header-status2.
  ls_headlog-message = cs_header-status_text .
* 黄字：ZMMT0033_HEAD 加 ZVBELN_SO/ZVBELN_IR/ZIR_STAT/ZMSGNO 后，MOVE-CORRESPONDING 会带出

  ls_headlog-datum   = lv_datum.
  ls_headlog-uzeit   = lv_uzeit.
  ls_headlog-uname   = sy-uname.

  LOOP AT gt_errors INTO DATA(lv_error).
    lv_text = |{ lv_text } { lv_error }|.
  ENDLOOP.
  IF gt_errors IS NOT INITIAL.
*   消息与历史消息文本写同一条报错原文。不再把状态短文（如「创建报错」）加在前面
    SHIFT lv_text LEFT DELETING LEADING space.
    ls_headlog-message    = lv_text.
    cs_header-status_text = lv_text.
    cs_header-msg         = lv_text.
  ELSE.
    IF cs_header-zir_stat = '关闭'.
      cs_header-msg         = '独立需求关闭成功'.
      cs_header-status_text = cs_header-msg.
      ls_headlog-message    = cs_header-msg.
    ELSE.
      cs_header-msg = ls_headlog-message && ':' && lv_text.
    ENDIF.
  ENDIF.
  IF cs_header-status2 = '20'.
    LOOP AT gt_detail INTO DATA(ls_line).
      APPEND VALUE #(
        werks    = ls_headlog-werks
        zpackage = ls_headlog-zpackage
        rsnum    = ls_headlog-rsnum
        ebeln    = ls_headlog-ebeln
        matnr    = ls_line-matnr
        quantity = ls_line-quantity
        unit     = ls_line-unit
        ebelp    = COND #( WHEN cs_header-ebeln IS NOT INITIAL
                           THEN ls_line-ebelp
                           ELSE space )
        zedatu   = cs_header-bdter
      ) TO lt_itemlog.
      CLEAR ls_line.
    ENDLOOP.
  ENDIF.

  IF lt_itemlog IS NOT INITIAL.
    MODIFY zmmt0033_head FROM ls_headlog.
    IF sy-subrc = 0.
      TRY.
          INSERT zmmt0033_item FROM TABLE @lt_itemlog.
          IF sy-subrc = 0.
            COMMIT WORK AND WAIT.
          ELSE.
            ROLLBACK WORK.
            APPEND '日志更新提交失败，请核对已产生的业务单据' TO gt_errors.
            MESSAGE  '更新ZMMT0033_ITEM明细表失败，请核对已产生的业务单据' TYPE 'S' DISPLAY LIKE 'E'.
          ENDIF.
        CATCH cx_sy_open_sql_db INTO DATA(lx_sql).
          ROLLBACK WORK.
          APPEND lx_sql->get_text( ) TO gt_errors.
          MESSAGE  '更新ZMMT0033_ITEM明细表失败，请核对已产生的业务单据' TYPE 'S' DISPLAY LIKE 'E'.
      ENDTRY.
    ELSE.
      ROLLBACK WORK.
      MESSAGE  '日志更新提交失败，请核对已产生的业务单据' TYPE 'S' DISPLAY LIKE 'E'.
      APPEND '日志更新提交失败，请核对已产生的业务单据' TO gt_errors.
    ENDIF.

  ELSE.
    MODIFY zmmt0033_head FROM ls_headlog.
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
    ELSE.
      ROLLBACK WORK.
      MESSAGE  '更新ZMMT0033_HEAD抬头表失败，请核对已产生的业务单据' TYPE 'S' DISPLAY LIKE 'E'.
      APPEND '日志更新提交失败，请核对已产生的业务单据' TO gt_errors.
    ENDIF.

  ENDIF.

  IF gt_errors IS NOT INITIAL.
    CLEAR lv_text.
    LOOP AT gt_errors INTO lv_error.
      lv_text = |{ lv_text } { lv_error }|.
    ENDLOOP.
    SHIFT lv_text LEFT DELETING LEADING space.
    ls_headlog-message    = lv_text.
    cs_header-status_text = lv_text.
    cs_header-msg         = lv_text.
    PERFORM frm_mail_errors CHANGING cs_header.
  ENDIF.
ENDFORM.

FORM frm_mail_errors  CHANGING cs_header TYPE  ty_header.
  TYPES: tt_messages TYPE STANDARD TABLE OF string WITH EMPTY KEY.
  DATA: lt_mail_errors TYPE tt_messages.

  SORT gt_errors.
  DELETE ADJACENT DUPLICATES FROM gt_errors.

  zcl_pkg_adapter=>mail_errors(
    EXPORTING
      iv_werks       = cs_header-werks
      iv_package     = cs_header-zpackage
      iv_reservation = cs_header-rsnum
      iv_po          = cs_header-ebeln
      iv_program     = sy-repid
      iv_action      = gv_action
      it_errors      = gt_errors
    IMPORTING
      et_errors      = lt_mail_errors ).

  LOOP AT lt_mail_errors INTO DATA(lv_mail_error).
    IF sy-batch = abap_true.
      WRITE: / '通知异常', lv_mail_error.
    ELSE.
      MESSAGE lv_mail_error TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
  ENDLOOP.
ENDFORM.

FORM frm_initialization .
  CLEAR  gv_flg.
  IF s_ebeln IS NOT INITIAL OR  s_status IS NOT INITIAL.
    gv_flg = 'X'.
  ENDIF.

ENDFORM.

* FORM price_components 已删除：创建 PO 不调价格接口

FORM frm_send_po  CHANGING cs_header TYPE ty_header.
  DATA :lt_errors   TYPE tt_messages,
        lv_json     TYPE string,
        lv_uuid32   TYPE sysuuid_c32,
        lv_vbeln    TYPE vbeln,
        lv_not_appr TYPE c LENGTH 1.
  IF cs_header-status2 <> '20' AND cs_header-status2 <> '40'.
    cs_header-status = 'E'.
    cs_header-msg = '当前状态不允许发送'.
    RETURN.
  ENDIF.

  PERFORM frm_read_reservation USING cs_header.

  SELECT SINGLE *
    FROM ekko
    WHERE ebeln = @cs_header-ebeln
    INTO @DATA(ls_po).

  IF sy-subrc <> 0 OR ls_po-loekz IS NOT INITIAL.
    APPEND '采购订单不存在或已标记删除' TO gt_errors.
  ENDIF.

  SELECT *
    FROM ekpo
    WHERE ebeln = @cs_header-ebeln
    INTO TABLE @DATA(lt_po).

  LOOP AT lt_po INTO DATA(ls_item).
    IF ls_item-loekz IS NOT INITIAL.
      APPEND |采购订单行{ ls_item-ebelp }已标记删除| TO gt_errors.
    ENDIF.
  ENDLOOP.

  IF lt_po IS INITIAL.
    APPEND '采购订单无有效明细' TO gt_errors.
  ENDIF.

  IF gt_errors IS INITIAL AND ls_po-frgsx IS NOT INITIAL.
    IF ls_po-frgzu = 'X' AND ls_po-frgrl IS INITIAL.
    ELSE.
      lv_not_appr = 'X'.
      APPEND '采购订单未审批通过，等待审批' TO gt_errors.
    ENDIF.
  ENDIF.

  IF gt_errors IS INITIAL.

    zcl_pkg_adapter=>build_po_json(
      EXPORTING
        iv_po          = cs_header-ebeln
        iv_package     = cs_header-zpackage
        iv_reservation = cs_header-rsnum
      IMPORTING
        ev_json        = lv_json
        ev_message_id  = lv_uuid32
        et_errors      = lt_errors
    ).
    APPEND LINES OF lt_errors TO gt_errors.

    IF gt_errors IS INITIAL.

      zcl_pkg_adapter=>send_po_json(
        EXPORTING
          iv_werks      = cs_header-werks
          iv_json       = lv_json
          iv_program    = sy-repid
          iv_po         = cs_header-ebeln
          iv_message_id = lv_uuid32
        IMPORTING
          et_errors     = lt_errors
          ev_vbeln      = lv_vbeln
      ).
      APPEND LINES OF lt_errors TO gt_errors.

    ENDIF.
  ENDIF.

  IF gt_errors IS INITIAL.
    cs_header-status    = 'S'.
    cs_header-status2   = '50'.
    cs_header-msg       = '已发送'.
    cs_header-zvbeln_so = lv_vbeln.
    cs_header-zmsgno = lv_uuid32.
    IF cs_header-zir_stat IS INITIAL.
      cs_header-zir_stat = '活动'.
    ENDIF.
*   按预留号取日志表最新独立需求号：ZCNPPT0024-ZPIR，推送日期 ZTSQR、时间 ZTSSJ 最新
    CLEAR cs_header-zvbeln_ir.
    SELECT zpir
      FROM zcnppt0024
      INTO cs_header-zvbeln_ir
      UP TO 1 ROWS
      WHERE rsnum = cs_header-rsnum
        AND zpir <> ''
      ORDER BY ztsqr DESCENDING ztssj DESCENDING.
    ENDSELECT.
*   关闭独立需求：不影响已发送结果（仍 50），失败只记消息；成功才「关闭」
    IF cs_header-zvbeln_ir IS NOT INITIAL.
      CLEAR lt_errors.
      zcl_pkg_adapter=>close_ind_req(
        EXPORTING
          iv_werks      = cs_header-werks
          iv_program    = sy-repid
          iv_vbeln_ir   = cs_header-zvbeln_ir
          iv_message_id = lv_uuid32
        IMPORTING
          et_errors     = lt_errors ).
      IF lt_errors IS INITIAL.
        cs_header-zir_stat = '关闭'.
        cs_header-msg      = '独立需求关闭成功'.
      ELSE.
        APPEND LINES OF lt_errors TO gt_errors.
      ENDIF.
    ENDIF.
  ELSEIF lv_not_appr = 'X'.
    cs_header-status = 'E'.
    cs_header-msg    = '采购订单未审批通过，等待审批'.
  ELSE.
    cs_header-status  = 'E'.
    cs_header-status2 = '40'.
    cs_header-msg     = '发送报错'.
  ENDIF.

  PERFORM frm_save_result CHANGING cs_header.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_get_pir_price
*& 供应商+物料+采购组织+工厂，标准信息记录 EINE-NETPR
*&---------------------------------------------------------------------*
FORM frm_get_pir_price
  USING    iv_werks TYPE werks_d
           iv_matnr TYPE matnr
           iv_lifnr TYPE lifnr
           iv_ekorg TYPE ekorg
  CHANGING cv_netpr TYPE bapimepoitem-net_price
           cv_peinh TYPE bapimepoitem-price_unit
           cv_bprme TYPE bapimepoitem-po_unit
           cv_waers TYPE waers
           cv_subrc TYPE sysubrc.

  DATA: lv_lifnr TYPE lifnr,
        lv_infnr TYPE infnr.

  CLEAR: cv_netpr, cv_peinh, cv_bprme, cv_waers, cv_subrc.
  lv_lifnr = iv_lifnr.

  IF lv_lifnr IS INITIAL OR iv_ekorg IS INITIAL.
    cv_subrc = 4.
    APPEND |物料 { iv_matnr } 供应商或采购组织为空，无法读信息记录| TO gt_errors.
    RETURN.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_lifnr
    IMPORTING
      output = lv_lifnr.

  SELECT SINGLE eina~infnr
    INTO lv_infnr
    FROM eina
   WHERE eina~matnr = iv_matnr
     AND eina~lifnr = lv_lifnr.
  IF sy-subrc <> 0 OR lv_infnr IS INITIAL.
    cv_subrc = 4.
    APPEND |无信息记录 物料 { iv_matnr } 供应商 { lv_lifnr }| TO gt_errors.
    RETURN.
  ENDIF.

  SELECT SINGLE netpr peinh bprme waers
    INTO (cv_netpr, cv_peinh, cv_bprme, cv_waers)
    FROM eine
   WHERE infnr = lv_infnr
     AND ekorg = iv_ekorg
     AND esokz = '0'
     AND werks = iv_werks.
  IF sy-subrc <> 0 OR cv_netpr IS INITIAL.
    cv_subrc = 4.
    APPEND |无工厂级净价 物料 { iv_matnr } 工厂 { iv_werks } 采购组织 { iv_ekorg }| TO gt_errors.
    RETURN.
  ENDIF.

ENDFORM.

