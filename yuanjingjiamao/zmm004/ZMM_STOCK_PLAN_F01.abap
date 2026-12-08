*&---------------------------------------------------------------------*
*& 包含               ZMM_STOCK_PLAN_F01
*&---------------------------------------------------------------------*

FORM init_global.
  REFRESH: gt_new_ver, gt_display, gt_detail.
* Begin of Addition-20251204-AEJP
  REFRESH: gt_src, gt_grp.
  CLEAR gv_alv_9001.
* End of Addition-20251204-AEJP
* 取本周最近发布的版本号
  SELECT MAX( zversion )
    FROM zmmt_bh_sum
   WHERE dispo = @p_dispo
     AND zweek = @gs_control-zweek
    INTO @gs_control-zversion.
* 计算下一版本号
  DATA: lv_ver TYPE num2.
  lv_ver = gs_control-zversion+1(2).
  lv_ver = lv_ver + 1.
  gs_control-new_ver = |V{ lv_ver }|.
ENDFORM.

FORM get_weeks.
* 取当前日历周
  CALL FUNCTION 'DATE_GET_WEEK'
    EXPORTING
      date         = sy-datum
    IMPORTING
      week         = gs_control-zweek
    EXCEPTIONS
      date_invalid = 1.
  p_zweek = gs_control-zweek.

  DATA: lv_sdate TYPE datum,
        lv_edate TYPE datum.
* 取当前周的第一天
  CALL FUNCTION 'WEEK_GET_FIRST_DAY'
    EXPORTING
      week         = gs_control-zweek
    IMPORTING
      date         = lv_sdate
    EXCEPTIONS
      week_invalid = 1.
* 取26周的最后一天
  lv_edate = lv_sdate + 155.
  gs_control-r_erdat = VALUE #( sign = 'I' option = 'BT' ( low = lv_sdate high = lv_edate ) ).

ENDFORM.

FORM get_data.

* Begin of Addition-20251204-AEJP
  DATA ls_src TYPE ty_src.
* End of Addition-20251204-AEJP

* 取采购申请-未计划需求
  IF p_pr IS NOT INITIAL."Add by Ryan 26.03.2024
    SELECT a~banfn,
           a~bnfpo,
           a~werks,
           a~menge,
           a~matnr,
           a~meins,
           a~bsmng,
           a~lfdat,
           a~lifnr,
           a~flief,
           a~pstyp,
           ( a~menge - a~bsmng ) AS quantity
      FROM eban AS a INNER JOIN marc AS b
                        ON a~matnr = b~matnr
                       AND a~werks = b~werks
      WHERE a~bsart IN ( 'Z001','Z002','Z003','Z004','Z005' )
        AND b~dispo = @p_dispo
        AND a~lfdat IN @gs_control-r_erdat
        AND a~loekz = @abap_off
        AND a~ebakz = @space
        AND a~ebakz NE @abap_true
        AND a~pstyp NE '7'       "转储
        AND a~menge > a~bsmng    "未清数量
** add by alice 20240115 start
        AND a~werks IN @lr_werks
        AND a~matnr IN @s_matnr
        AND a~lifnr IN @s_lifnr
** add by alice 20240115 end
      INTO TABLE @DATA(lt_eban).
  ENDIF.

  IF p_po IS NOT INITIAL"Add by Ryan 26.03.2024
  OR p_pop IS NOT INITIAL.
    PERFORM frm_get_bsart."Add by Ryan 26.03.2024
* 取采购订单
    SELECT a~ebeln,
           a~ebelp,
           a~etenr,
           a~eindt,
           a~menge,
           a~wemng,
           b~matnr,
           b~werks,
           b~lmein AS meins,
           b~umren,
           b~umrez,
           b~pstyp,
           c~lifnr
      INTO TABLE @DATA(lt_po)
      FROM eket AS a
      JOIN ekpo AS b
        ON a~ebeln = b~ebeln
       AND a~ebelp = b~ebelp
      JOIN ekko AS c
        ON a~ebeln = c~ebeln
      JOIN marc AS d
        ON b~matnr = d~matnr
       AND b~werks = d~werks
      WHERE a~eindt IN @gs_control-r_erdat
        AND a~menge > 0
        AND b~elikz <>  'X'
        AND b~loekz = @space
* Change by Ryan 26.03.2024 start
        AND c~bsart IN @s_bsart
*        AND c~bsart IN ('Z001',
*                        'Z002',
*                        'Z003',
*                        'Z004',
*                        'Z006',
*                        'Z008',
*                        'Z011',
*                        'ZLP')
* Change by Ryan 26.03.2024 end
        AND d~dispo = @p_dispo
** add by alice 20240115 start
        AND b~werks IN @lr_werks
        AND b~matnr IN @s_matnr
        AND c~lifnr IN @s_lifnr.
** add by alice 20240115 end.
  ENDIF.
* 根据日期归集到相应的星期
  DATA: lv_lifnr  TYPE eban-lifnr.

  LOOP AT lt_eban INTO DATA(ls_eban).
* 如果PR没有指定供应商，取固定供应商
    IF ls_eban-lifnr IS NOT INITIAL.
      lv_lifnr = ls_eban-lifnr.
    ELSE.
      lv_lifnr = ls_eban-flief.
    ENDIF.
* 按物料和供应商归集
    PERFORM collect_qty USING ls_eban-matnr
                              lv_lifnr
                              ls_eban-werks
                              ls_eban-meins
                              ls_eban-lfdat
                              ls_eban-quantity.
* 记录明细项
    APPEND INITIAL LINE TO gt_detail ASSIGNING FIELD-SYMBOL(<fs_det>).
    <fs_det> = CORRESPONDING #( ls_eban ).
    IF <fs_det>-lifnr IS INITIAL.
      <fs_det>-lifnr = ls_eban-flief.
    ENDIF.
  ENDLOOP.

  DATA: lv_qty TYPE f.
  LOOP AT lt_po INTO DATA(ls_po).
    IF ls_po-umrez <> 0.
      lv_qty = ( ls_po-menge - ls_po-wemng ) / ls_po-umren * ls_po-umrez.
    ELSE.
      lv_qty = ls_po-menge - ls_po-wemng.
    ENDIF.
* 按物料和供应商归集
    PERFORM collect_qty USING ls_po-matnr
                              ls_po-lifnr
                              ls_po-werks
                              ls_po-meins
                              ls_po-eindt
                              lv_qty.
    APPEND INITIAL LINE TO gt_detail ASSIGNING <fs_det>.
    <fs_det> = CORRESPONDING #( ls_po ).
    IF ls_po-umrez <> 0.
      <fs_det>-quantity = ls_po-menge / ls_po-umren * ls_po-umrez.
    ELSE.
      <fs_det>-quantity = ls_po-menge.
    ENDIF.
  ENDLOOP.

* Begin of Addition-20251204-AEJP
* 原 SELECT 不改。这里只把已经取到的凭证号留住，后面用来认计划协议。
  CLEAR gt_src.
  LOOP AT lt_eban INTO ls_eban.
    CLEAR ls_src.
    ls_src-src_kind = 'PR'.
    ls_src-ebeln = ls_eban-banfn.
    ls_src-ebelp = ls_eban-bnfpo.
    ls_src-matnr = ls_eban-matnr.
    ls_src-werks = ls_eban-werks.
    IF ls_eban-lifnr IS NOT INITIAL.
      ls_src-lifnr = ls_eban-lifnr.
    ELSE.
      ls_src-lifnr = ls_eban-flief.
    ENDIF.
    APPEND ls_src TO gt_src.
  ENDLOOP.
  LOOP AT lt_po INTO ls_po.
    CLEAR ls_src.
    ls_src-src_kind = 'PO'.
    ls_src-ebeln = ls_po-ebeln.
    ls_src-ebelp = ls_po-ebelp.
    ls_src-etenr = ls_po-etenr.
    ls_src-matnr = ls_po-matnr.
    ls_src-werks = ls_po-werks.
    ls_src-lifnr = ls_po-lifnr.
    APPEND ls_src TO gt_src.
  ENDLOOP.
* End of Addition-20251204-AEJP

  IF gt_detail IS INITIAL.
    MESSAGE ID 'ZMM' TYPE 'S' NUMBER '000'
      DISPLAY LIKE 'E'.
    STOP.
  ENDIF.

ENDFORM.

FORM collect_qty USING iv_matnr iv_lifnr iv_werks iv_meins iv_date iv_qty.
  DATA: lv_week   TYPE scal-week,
        lv_week_s TYPE scal-week,
        lv_week_i TYPE i,
        lv_fdnam  TYPE name_feld.

  DATA: lv_date TYPE scal-date.

  DATA(lv_tabix) = line_index( gt_display[ matnr = iv_matnr lifnr = iv_lifnr ] ).
  IF lv_tabix > 0.
    ASSIGN gt_display[ lv_tabix ] TO FIELD-SYMBOL(<fs_display>).
  ELSE.
    APPEND INITIAL LINE TO gt_display ASSIGNING <fs_display>.
    <fs_display>-matnr = iv_matnr.
    <fs_display>-lifnr = iv_lifnr.
    <fs_display>-werks = iv_werks.
    <fs_display>-meins = iv_meins.
  ENDIF.
  CLEAR: gv_week_s.
  "marked by wxq 20241220---start
*  IF iv_date+0(4) = gs_control-zweek+0(4).
*    CALL FUNCTION 'DATE_GET_WEEK'
*      EXPORTING
*        date         = iv_date
*      IMPORTING
*        week         = lv_week
*      EXCEPTIONS
*        date_invalid = 1.
*    IF sy-subrc = 0.
*      lv_week = lv_week - gs_control-zweek + 1.
*      lv_week_i = lv_week+4(2).
*      lv_fdnam = |W{ lv_week_i }|.
*        ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_display> TO FIELD-SYMBOL(<fs_qty>).
*        <fs_qty> = <fs_qty> + iv_qty.
*    ENDIF.
*  ELSE.
  "marked by wxq 20241220---end
    CLEAR: lv_date, lv_week_s, gv_week_s.
*    lv_date = gs_control-zweek+0(4) && '1231'."marked by wxq 20241220
    lv_date = sy-datum."add by wxq 20241220
    CALL FUNCTION 'DATE_GET_WEEK'
      EXPORTING
        date         = lv_date
      IMPORTING
        week         = lv_week_s
      EXCEPTIONS
        date_invalid = 1.
    IF sy-subrc = 0.
      gv_week_s = lv_week_s.
      CALL FUNCTION 'DATE_GET_WEEK'
        EXPORTING
          date         = iv_date
        IMPORTING
          week         = lv_week
        EXCEPTIONS
          date_invalid = 1.
      IF sy-subrc = 0.
        IF lv_week+(4) = gs_control-zweek+0(4).
          lv_week = lv_week - gs_control-zweek + 1.
          lv_week_i = lv_week+4(2).
          lv_fdnam = |W{ lv_week_i }|.
          IF lv_week_i <= 26."add by wxq 解决dump20241220
            ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_display> TO field-symbol(<fs_qty>).
            <fs_qty> = <fs_qty> + iv_qty.
          ENDIF."add by wxq 解决dump20241220
        ELSE.
          lv_week = lv_week_s - gs_control-zweek + 1 + lv_week+4(2).
          lv_week_i = lv_week+4(2).
          lv_fdnam = |W{ lv_week_i }|.
          IF lv_week_i <= 26."add by wxq 解决dump20241220
            ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_display> TO <fs_qty>.
            <fs_qty> = <fs_qty> + iv_qty.
          ENDIF."add by wxq 解决dump20241220

        ENDIF.
      ENDIF.
    ENDIF.
*  ENDIF."marked by wxq 20241220
ENDFORM.

FORM further_data.
  LOOP AT gt_display ASSIGNING FIELD-SYMBOL(<fs_display>).
* 没有分配供应商的行标亮
    IF <fs_display>-lifnr IS INITIAL.
      <fs_display>-row_color = 'C710'.
    ENDIF.
* 物料工厂视图数据
    SELECT SINGLE a~dispo, a~dismm, a~sobsl, b~dsnam
      FROM marc AS a INNER JOIN t024d AS b
                        ON a~dispo = b~dispo
     WHERE a~matnr = @<fs_display>-matnr
       AND a~werks = @<fs_display>-werks
      INTO CORRESPONDING FIELDS OF @<fs_display>.
    CASE <fs_display>-sobsl.
      WHEN '10'.
        <fs_display>-ztype = 'VMI'.
      WHEN OTHERS.
        <fs_display>-ztype = '普通'.
    ENDCASE.
* 物料描述
    SELECT SINGLE maktx
      FROM makt
     WHERE matnr = @<fs_display>-matnr
       AND spras = '1'
      INTO @<fs_display>-maktx.
* 供应商名称
    SELECT SINGLE b~name1
      FROM lfa1 AS a INNER JOIN adrc AS b
        ON a~adrnr = b~addrnumber
     WHERE a~lifnr = @<fs_display>-lifnr
      INTO @<fs_display>-name1.
* 准备新版本数据
    IF p_gen = abap_true.
      <fs_display>-zweek = gs_control-zweek.
      <fs_display>-zversion = gs_control-new_ver.
      <fs_display>-c_box = 'X'.
      APPEND <fs_display> TO gt_new_ver.
    ENDIF.
** add by alice 20240116 start
    CLEAR <fs_display>-zversion.
    PERFORM frm_non_editable USING 'C_BOX' <fs_display>.
** add by alice 20240116 start
  ENDLOOP.

** 取历史数据
*  IF p_gen = abap_true AND gs_control-zversion IS NOT INITIAL.
*    SELECT a~* FROM zmmt_bh_sum AS a
*      INNER JOIN mara AS b ON a~matnr = b~matnr
*     WHERE a~zweek = @gs_control-zweek
*       AND a~dispo = @p_dispo
*      INTO TABLE @DATA(lt_sum)
*      .
*    LOOP AT lt_sum INTO DATA(ls_sum).
*      APPEND INITIAL LINE TO gt_display ASSIGNING <fs_display>.
*      <fs_display> = CORRESPONDING #( ls_sum ).
** 历史记录排序在后
*      <fs_display>-sort1 = 1.
** 标记颜色
*      <fs_display>-row_color = 'C510'.
*    ENDLOOP.
*  ENDIF.

  SORT gt_display BY werks matnr lifnr sort1 zversion DESCENDING.

ENDFORM.

FORM alv_9000.
  IF go_cont_9000 IS INITIAL.
    CREATE OBJECT go_cont_9000
      EXPORTING
        container_name              = 'CONT_9000'
      EXCEPTIONS
        cntl_error                  = 1
        cntl_system_error           = 2
        create_error                = 3
        lifetime_error              = 4
        lifetime_dynpro_dynpro_link = 5.
    CHECK sy-subrc = 0.
    PERFORM layo_9000 CHANGING gs_layo_9000.
* Begin of Addition-20251204-AEJP
    CLEAR gv_alv_9001.
* End of Addition-20251204-AEJP
    PERFORM fcat_9000 USING gt_display CHANGING gt_fcat_9000.
    CREATE OBJECT go_alv_9000
      EXPORTING
        i_parent = go_cont_9000.

    SET HANDLER:
        lcl_evt_9000=>handle_toolbar FOR go_alv_9000,
        lcl_evt_9000=>handle_hotspot_click FOR go_alv_9000,
        lcl_evt_9000=>handle_user_command FOR go_alv_9000.

    PERFORM frm_exclude_tools.  " 排除部分标准工具栏  " add  by alice 20240115

    go_alv_9000->set_toolbar_interactive(  ).
    go_alv_9000->set_table_for_first_display(
        EXPORTING
            it_toolbar_excluding         = gt_tools  " add  by alice 20240115
            is_layout = gs_layo_9000
        CHANGING
            it_outtab = gt_display
            it_fieldcatalog = gt_fcat_9000
    ).
  ELSE.
    go_alv_9000->refresh_table_display( ).
    cl_gui_cfw=>flush( ) .
  ENDIF.
ENDFORM.

*构建ALV_9000的格式
FORM layo_9000 CHANGING cs_layo TYPE lvc_s_layo.
  IF gs_control-zversion IS INITIAL.
    cs_layo-grid_title = '未发布'.
  ELSE.
    cs_layo-grid_title = gs_control-zversion.
  ENDIF.
  cs_layo-grid_title = |计划号 { gs_control-zweek } 版本 { cs_layo-grid_title }|.
  cs_layo-info_fname = 'ROW_COLOR'.
  cs_layo-no_rowmark = abap_true.
  cs_layo-cwidth_opt = abap_true.
  cs_layo-stylefname = 'STYLE'.   "add by alice 20240117
ENDFORM.

FORM fcat_9000 USING itab TYPE STANDARD TABLE
            CHANGING ct_fcat TYPE lvc_t_fcat.
  DATA: table TYPE REF TO data.
  CREATE DATA table LIKE itab.
  ASSIGN table->* TO FIELD-SYMBOL(<table>).
  TRY.
      cl_salv_table=>factory( IMPORTING
                                r_salv_table   = DATA(salv_table)
                              CHANGING
                                t_table        = <table>  ).
      ct_fcat = cl_salv_controller_metadata=>get_lvc_fieldcatalog(
          r_columns      = salv_table->get_columns( ) " ALV Filter
          r_aggregations = salv_table->get_aggregations( ) " ALV Aggregations
  ).
    CATCH cx_root.
  ENDTRY.
* 不显示的栏位
  ct_fcat[ fieldname = 'SOBSL' ]-tech = abap_true.
  ct_fcat[ fieldname = 'SORT1' ]-tech = abap_true.
* 更改栏位标题
  ct_fcat[ fieldname = 'ZTYPE' ]-coltext = '类型'.
  ct_fcat[ fieldname = 'ZWEEK' ]-coltext = '计划号'.
  ct_fcat[ fieldname = 'MEINS' ]-coltext = '基本单位'.

** ADD BY ALICE 20240115  START.
*  ct_fcat[ fieldname = 'C_BOX' ]-tech = abap_true.
  ct_fcat[ fieldname = 'C_BOX']-coltext  = '选择'.
  ct_fcat[ fieldname = 'C_BOX']-edit = 'X'.
  ct_fcat[ fieldname = 'C_BOX']-checkbox = 'X'.
** ADD BY ALICE 20240115  end.

* Begin of Addition-20251204-AEJP
  ct_fcat[ fieldname = 'ZAEJP_LIFNR' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_WERKS' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZCFG_HIT' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_OK' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZLGORT' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZWWJGBS' ]-coltext = '委外标识'.
  ct_fcat[ fieldname = 'AEJP_EBELN' ]-coltext = 'AEJP-SA'.
  ct_fcat[ fieldname = 'AEJP_EBELP' ]-coltext = 'AEJP-SA行'.
  IF gv_alv_9001 IS INITIAL.
    ct_fcat[ fieldname = 'ZWWJGBS' ]-tech = abap_true.
    ct_fcat[ fieldname = 'AEJP_EBELN' ]-tech = abap_true.
    ct_fcat[ fieldname = 'AEJP_EBELP' ]-tech = abap_true.
  ENDIF.
* End of Addition-20251204-AEJP

  DATA: lv_week   TYPE scal-week,
        lv_week_s TYPE scal-week,
        lv_year   TYPE gjahr,
        lv_date   TYPE scal-date.
  DATA  lv_date1 TYPE scal-date.
  DATA: lv_type TYPE c.

* 如果指定了查询计划号，则日期以该计划号为基准
  IF p_zweek IS NOT INITIAL.
    lv_week = p_zweek.
  ELSE.
* 否则以当前日期为基准
    lv_week = gs_control-zweek.
  ENDIF.


  CLEAR: lv_date1, lv_week_s, lv_year, lv_type.
  lv_year = lv_week+0(4) + 1.
  lv_date1 = lv_week+0(4) && '1231'.
  CALL FUNCTION 'DATE_GET_WEEK'
    EXPORTING
      date         = lv_date1
    IMPORTING
      week         = lv_week_s
    EXCEPTIONS
      date_invalid = 1.

  LOOP AT ct_fcat ASSIGNING FIELD-SYMBOL(<fs_fcat>)
    WHERE fieldname CP 'W++'.
    " 发布时的标题用每周第一天标识
    CALL FUNCTION 'WEEK_GET_FIRST_DAY'
      EXPORTING
        week         = lv_week
      IMPORTING
        date         = lv_date
      EXCEPTIONS
        week_invalid = 1
        OTHERS       = 2.
    IF sy-subrc <> 0.
    ENDIF.
    WRITE lv_date TO <fs_fcat>-coltext.
    lv_week = lv_week + 1.
    "add  by wxq 20241220---START
    IF lv_week+4(2) > 52.
      DATA(lv_year1) = lv_week(4) + 1.
      lv_week = lv_year1  && '01'.
    ENDIF.
    "add  by wxq 20241220----END
    <fs_fcat>-no_zero = abap_true.
    IF lv_week <= lv_week_s.
      CONTINUE.
      "marked by wxq 20241220---start
*    ELSEIF lv_type = ''.
*      lv_week = lv_year && '01'.
*      lv_type = 'X'.
      "marked by wxq 20241220---end
    ENDIF.
  ENDLOOP.
ENDFORM.

*构建ALV_9000的格式
FORM layo_9001 CHANGING cs_layo TYPE lvc_s_layo.
  cs_layo-grid_title = |计划号 { gs_control-zweek } 版本 { gs_control-new_ver }|.
  cs_layo-info_fname = 'ROW_COLOR'.
  cs_layo-no_rowmark = abap_true.
  cs_layo-cwidth_opt = abap_true.
ENDFORM.

FORM frm_click USING i_row TYPE lvc_s_row i_col TYPE lvc_s_col.
  CASE i_col-fieldname.
    WHEN 'LIFNR'.

  ENDCASE.
ENDFORM.

FORM alv_9001.
  IF go_cont_9001 IS INITIAL.
    CREATE OBJECT go_cont_9001
      EXPORTING
        container_name              = 'CONT_9001'
      EXCEPTIONS
        cntl_error                  = 1
        cntl_system_error           = 2
        create_error                = 3
        lifetime_error              = 4
        lifetime_dynpro_dynpro_link = 5.
    CHECK sy-subrc = 0.
    PERFORM layo_9001 CHANGING gs_layo_9001.
* 栏位没有变化，复用9000的目录
* Begin of Addition-20251204-AEJP
    gv_alv_9001 = 'X'.
* End of Addition-20251204-AEJP
    PERFORM fcat_9000 USING gt_new_ver CHANGING gt_fcat_9001.
    CREATE OBJECT go_alv_9001
      EXPORTING
        i_parent = go_cont_9001.
    SET HANDLER:
        lcl_evt_9001=>handle_toolbar FOR go_alv_9001,
        lcl_evt_9001=>handle_hotspot_click FOR go_alv_9001,
        lcl_evt_9001=>handle_user_command FOR go_alv_9001.

    go_alv_9001->set_toolbar_interactive(  ).
    go_alv_9001->set_table_for_first_display(
        EXPORTING
            is_layout = gs_layo_9001
            it_toolbar_excluding         = gt_tools  " add  by alice 20240117
        CHANGING
            it_outtab = gt_new_ver
            it_fieldcatalog = gt_fcat_9001
    ).
  ELSE.
    go_alv_9001->refresh_table_display( ).
    cl_gui_cfw=>flush( ) .
  ENDIF.
ENDFORM.

FORM new_ver.
  DATA: lv_week_i TYPE i,
        lv_fdnam  TYPE name_feld.
  DATA: lt_last_ver TYPE STANDARD TABLE OF ty_display,
        lt_display  TYPE STANDARD TABLE OF ty_display.

  lt_display = gt_display.
  SORT lt_display BY matnr lifnr werks zversion DESCENDING.
  IF gs_control-zversion IS NOT INITIAL.
    LOOP AT gt_new_ver ASSIGNING FIELD-SYMBOL(<fs_new>)
      WHERE zversion = gs_control-new_ver.
* 与最近一个版本比较
      READ TABLE lt_display INTO DATA(ls_last)
        WITH KEY matnr = <fs_new>-matnr
                 lifnr = <fs_new>-lifnr
                 werks = <fs_new>-werks
        BINARY SEARCH.
      CHECK sy-subrc = 0.
      APPEND ls_last TO lt_last_ver.
* 如果哪周需求有变化则高亮
      DO 26 TIMES.
        lv_week_i = lv_week_i + 1.
        lv_fdnam = |W{ lv_week_i }|.
        ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_new> TO FIELD-SYMBOL(<fs_new_req>).
        ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_last TO FIELD-SYMBOL(<fs_last_req>).
        IF <fs_new_req> <> <fs_last_req>.
          <fs_new>-fd_color = VALUE #( ( fname = lv_fdnam
                                         color = VALUE #( col = 3 int = 1 ) ) ).
        ENDIF.
      ENDDO.
* 将最后一个版本放在一起比较
      APPEND <fs_new> TO lt_last_ver.
    ENDLOOP.
    gt_new_ver = lt_last_ver.
  ENDIF.
  SORT gt_new_ver BY matnr lifnr werks zversion.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_vendor
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM check_vendor .
  DATA: lv_ans TYPE c.

** add by alice 20240115 start
*  DATA(lt_display) = gt_display.
*  DELETE lt_display WHERE c_box <> 'X'.
*  SORT lt_display BY dispo werks matnr lifnr meins zweek.
*  LOOP AT gt_new_ver INTO DATA(ls_new_ver) .
*    READ TABLE lt_display TRANSPORTING NO FIELDS WITH  KEY dispo = ls_new_ver-dispo
*                                                           werks = ls_new_ver-werks
*                                                           matnr = ls_new_ver-matnr
*                                                           lifnr = ls_new_ver-lifnr
*                                                           meins = ls_new_ver-meins
*                                                           zweek = ls_new_ver-zweek BINARY SEARCH.
*    IF  sy-subrc <> 0.
*      DELETE gt_new_ver.
*    ENDIF.
*
*  ENDLOOP.
** add by alice 20240115 end
  IF line_exists( gt_new_ver[ lifnr = ' ' ] ).
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar              = '确认'
*       DIAGNOSE_OBJECT       = ' '
        text_question         = '存在未分配供应商项，是否生成版本？'
*       TEXT_BUTTON_1         = 'Ja'(001)
*       ICON_BUTTON_1         = ' '
*       TEXT_BUTTON_2         = 'Nein'(002)
*       ICON_BUTTON_2         = ' '
*       DEFAULT_BUTTON        = '1'
        display_cancel_button = ' '
*       USERDEFINED_F1_HELP   = ' '
*       START_COLUMN          = 25
*       START_ROW             = 6
*       POPUP_TYPE            =
*       IV_QUICKINFO_BUTTON_1 = ' '
*       IV_QUICKINFO_BUTTON_2 = ' '
      IMPORTING
        answer                = lv_ans
*     TABLES
*       PARAMETER             =
      EXCEPTIONS
        text_not_found        = 1
        OTHERS                = 2.
    IF sy-subrc <> 0.
* Implement suitable error handling here
    ENDIF.
    IF lv_ans = '1'.
      DELETE gt_new_ver WHERE lifnr IS INITIAL.
    ELSE.
      EXIT.
    ENDIF.
  ENDIF.

  CALL SCREEN 9001.

ENDFORM.

FORM send_srm.
  DATA: lt_plan_data TYPE zsrmtt_plan_data,
        ls_return    TYPE zsrms_return,
        lo_srm       TYPE REF TO zif_srm_api,
        lv_week_i    TYPE i,
        lv_fdnam_srm TYPE name_feld,
        lv_fdnam_sap TYPE name_feld.
* Begin of Addition-20251204-AEJP
  DATA lt_plan_send TYPE zsrmtt_plan_data.
* End of Addition-20251204-AEJP
  IF gs_control-sent_ind = 'X' .
    cl_demo_output=>display_text(
       '版本已发布' ).
    EXIT.
  ENDIF.

* 准备计划数据
  LOOP AT gt_new_ver INTO DATA(ls_new) WHERE zversion = gs_control-new_ver
                                        AND c_box = 'X'."Add by alice 20240117
    APPEND INITIAL LINE TO lt_plan_data ASSIGNING FIELD-SYMBOL(<fs_plan>).
    <fs_plan>-scuxversion = ls_new-zversion.
    <fs_plan>-scuxweek    = gs_control-zweek.
    <fs_plan>-scuxtype    = SWITCH #( ls_new-sobsl
                              WHEN '10' THEN 'VMI'
                              ELSE '普通' ).
    <fs_plan>-scuxdispol  = ls_new-dispo.
    <fs_plan>-scuxdismm   = ls_new-dismm.
    ls_new-lifnr = |{ ls_new-lifnr ALPHA = OUT }|.
    <fs_plan>-suppliercompanycode   =  ls_new-lifnr.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
      EXPORTING
        input  = ls_new-matnr
      IMPORTING
        output = ls_new-matnr.
    <fs_plan>-itemcode   = ls_new-matnr.
    <fs_plan>-invorganizationcode   = ls_new-werks.
    CLEAR lv_week_i.
    DO 26 TIMES.
      lv_week_i = lv_week_i + 1.
      lv_fdnam_srm = |WEEK{ lv_week_i }|.
      lv_fdnam_sap = |W{ lv_week_i }|.
      ASSIGN COMPONENT lv_fdnam_srm OF STRUCTURE <fs_plan> TO FIELD-SYMBOL(<fs_srm>).
      ASSIGN COMPONENT lv_fdnam_sap OF STRUCTURE ls_new TO FIELD-SYMBOL(<fs_sap>).
      <fs_srm> = <fs_sap>.
    ENDDO.
  ENDLOOP.
  CHECK lt_plan_data IS NOT INITIAL.
* Begin of Addition-20251204-AEJP
* 替换只改发出去的副本。供应商和工厂换成对端生产 SA。写表仍用画面上的原值。
  lt_plan_send = lt_plan_data.
  PERFORM frm_aejp_payload CHANGING lt_plan_send.
* End of Addition-20251204-AEJP
* 发送给SRM
* Begin of Addition-20251204-AEJP
*  CREATE OBJECT lo_srm TYPE zcl_srm_plan
*    EXPORTING
*      plan_data = lt_plan_data.
  CREATE OBJECT lo_srm TYPE zcl_srm_plan
    EXPORTING
      plan_data = lt_plan_send.
* End of Addition-20251204-AEJP
  lo_srm->send_to_srm(
    IMPORTING
      e_return = ls_return
       ).
  IF ls_return-mtype = 'S'.
    gs_control-sent_ind = 'X'.
    PERFORM update_db.
  ENDIF.
  PERFORM pop_message USING ls_return.

ENDFORM.

FORM update_db.
  DATA: lt_bh_sum TYPE STANDARD TABLE OF zmmt_bh_sum,
        lt_bh_det TYPE STANDARD TABLE OF zmmt_bh_detail.
* Begin of Addition-20251204-AEJP
  DATA ls_bh_det TYPE zmmt_bh_detail.
* End of Addition-20251204-AEJP

  LOOP AT gt_new_ver INTO DATA(ls_new)
    WHERE zversion = gs_control-new_ver
      AND c_box = 'X'.  " ADD BY ALICE 20240116
* 准备汇总表
    APPEND INITIAL LINE TO lt_bh_sum ASSIGNING FIELD-SYMBOL(<fs_sum>).
    <fs_sum> = CORRESPONDING #( ls_new ).
    <fs_sum>-mandt = sy-mandt.
    <fs_sum>-zweek = gs_control-zweek.
* Begin of Addition-20251204-AEJP
    <fs_sum>-zaejp_lifnr = ls_new-zaejp_lifnr.
    <fs_sum>-zaejp_werks = ls_new-zaejp_werks.
* End of Addition-20251204-AEJP
* 准备明细表
    LOOP AT gt_detail INTO DATA(ls_detail)
      WHERE matnr = ls_new-matnr
        AND lifnr = ls_new-lifnr
        AND werks = ls_new-werks.
      ls_detail-mandt = sy-mandt.
      ls_detail-sobsl = ls_detail-sobsl.
      ls_detail-dispo = p_dispo.
      ls_detail-zweek = gs_control-zweek.
      ls_detail-zversion = gs_control-new_ver.
* Begin of Addition-20251204-AEJP
*      APPEND ls_detail TO lt_bh_det.
      CLEAR ls_bh_det.
      ls_bh_det = CORRESPONDING #( ls_detail ).
      ls_bh_det-zaejp_lifnr = ls_new-zaejp_lifnr.
      ls_bh_det-zaejp_werks = ls_new-zaejp_werks.
      APPEND ls_bh_det TO lt_bh_det.
* End of Addition-20251204-AEJP
    ENDLOOP.
  ENDLOOP.
  MODIFY zmmt_bh_sum FROM TABLE lt_bh_sum.
  MODIFY zmmt_bh_detail FROM TABLE lt_bh_det.
  COMMIT WORK.
ENDFORM.

FORM pop_message USING is_return TYPE zsrms_return.
  CASE is_return-mtype.
    WHEN 'E'.
      cl_demo_output=>begin_section( '发送失败' ).
    WHEN OTHERS.
      cl_demo_output=>begin_section( '发送成功' ).
  ENDCASE.
  cl_demo_output=>write_text( is_return-message ).
  cl_demo_output=>end_section( ).
  cl_demo_output=>display( ).
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_query
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_query .

  DATA: lr_zweek TYPE RANGE OF zmmt_bh_sum-zweek,
        lr_zver  TYPE RANGE OF zmmt_bh_sum-zversion.

* 查询时如果输入了计划号或版本号，则另一项必输
  IF p_zweek IS NOT INITIAL OR p_zver IS NOT INITIAL.
    IF p_zweek IS INITIAL OR p_zver IS INITIAL.
      MESSAGE s030 DISPLAY LIKE 'E'.
      STOP.
    ENDIF.
  ENDIF.

  IF p_zweek IS NOT INITIAL.
    lr_zweek = VALUE #(
                   ( sign = 'I'
                     option = 'EQ'
                     low = p_zweek ) ).
  ENDIF.
  IF p_zver IS NOT INITIAL.
    lr_zver = VALUE #(
                  ( sign = 'I'
                    option = 'EQ'
                    low = p_zver ) ).
  ENDIF.

  SELECT a~*, b~dsnam, c~maktx, e~name1
    FROM zmmt_bh_sum AS a
          LEFT JOIN t024d AS b
            ON a~werks = b~werks
           AND a~dispo = b~dispo
          LEFT JOIN makt AS c
            ON a~matnr = c~matnr
           AND c~spras = '1'
          LEFT JOIN lfa1 AS d
            ON a~lifnr = d~lifnr
          LEFT JOIN adrc AS e
            ON d~adrnr = e~addrnumber
   WHERE a~dispo = @p_dispo
     AND a~werks IN @lr_werks
     AND a~matnr IN @s_matnr
     AND a~lifnr IN @s_lifnr
     AND a~zweek IN @lr_zweek
     AND a~zversion IN @lr_zver
   INTO CORRESPONDING FIELDS OF TABLE @gt_display.
  IF sy-subrc <> 0.
    MESSAGE s000(zmm) DISPLAY LIKE 'E'.
    STOP.
  ENDIF.

* 如果没有限制查询的版本，取最近两个版本
  DATA: lv_cnt  TYPE i.

* 用来区分条目的关键值
  TYPES: BEGIN OF ty_key,
           dispo TYPE ty_display-dispo,
           matnr TYPE ty_display-matnr,
           werks TYPE ty_display-werks,
           lifnr TYPE ty_display-lifnr,
         END OF ty_key.
  DATA: ls_key     TYPE ty_key,
        ls_sav_key TYPE ty_key.

  SORT gt_display BY dispo matnr werks lifnr
    zweek DESCENDING zversion DESCENDING.
  LOOP AT gt_display INTO DATA(ls_display).
    ls_key = CORRESPONDING #( ls_display ).
    IF ls_sav_key <> ls_key.
      CLEAR lv_cnt.
      ls_sav_key = ls_key.
    ENDIF.
    " 对版本号计数
    lv_cnt = lv_cnt + 1.
    " 只保留最近两版
    IF lv_cnt > 2.
      DELETE gt_display.
    ELSE.
      CASE ls_display-sobsl.
        WHEN '10'.
          ls_display-ztype = 'VMI'.
        WHEN OTHERS.
          ls_display-ztype = '普通'.
      ENDCASE.
      PERFORM frm_adj_weeks CHANGING ls_display.
      MODIFY gt_display FROM ls_display.
    ENDIF.
  ENDLOOP.

ENDFORM.

FORM frm_adj_weeks CHANGING cs_display TYPE ty_display.

  DATA: lv_week   TYPE i,
        lv_cnt    TYPE i,
        lv_pos    TYPE i,
        lv_fdnam  TYPE fdnam,
        ls_origin TYPE ty_display.

  FIELD-SYMBOLS: <fs_target> TYPE any,
                 <fs_source> TYPE any.

  " 显示的日期为当前日期，需要将历史版本的日期对齐
  lv_week = gs_control-zweek - cs_display-zweek.
  ls_origin = cs_display.
  DO 26 TIMES.
    lv_cnt = lv_cnt + 1.
    lv_fdnam = |W{ lv_cnt }|.
    ASSIGN COMPONENT lv_fdnam OF STRUCTURE cs_display
      TO <fs_target>.
    " 26周以前的版本没有数据可显示
    IF lv_week > 26.
      CLEAR <fs_target>.
    ELSE.
      " 计算当前日期在历史记录中对应的日历周
      lv_pos = lv_cnt + lv_week.
      IF lv_pos > 26.
        " 超出显示范围
        CLEAR <fs_target>.
      ELSE.
        lv_fdnam = |W{ lv_pos }|.
        ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_origin
          TO <fs_source>.
        <fs_target> = <fs_source>.
      ENDIF.
    ENDIF.
  ENDDO.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_select_all
*&---------------------------------------------------------------------*
FORM frm_select_all .
  LOOP AT  gt_new_ver ASSIGNING FIELD-SYMBOL(<fs>).
    <fs>-c_box = 'X'.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form FRM_deselect_all
*&---------------------------------------------------------------------*
FORM frm_deselect_all .
  LOOP AT  gt_new_ver ASSIGNING FIELD-SYMBOL(<fs>).
    <fs>-c_box = ''.
  ENDLOOP.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_exclude_tools
*&---------------------------------------------------------------------*
FORM frm_exclude_tools .
  REFRESH  gt_tools.
  APPEND cl_gui_alv_grid=>mc_fc_loc_append_row TO gt_tools.     "增行
  APPEND cl_gui_alv_grid=>mc_fc_loc_delete_row TO gt_tools.     "删行
  APPEND cl_gui_alv_grid=>mc_fc_loc_insert_row TO gt_tools.     "插行
  APPEND cl_gui_alv_grid=>mc_fc_loc_copy_row   TO gt_tools.     "复制行
  APPEND cl_gui_alv_grid=>mc_fc_loc_undo       TO gt_tools.     "撤销

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_non_editable
*&---------------------------------------------------------------------*
FORM frm_non_editable  USING    VALUE(uv_fname)
                                      us_alv TYPE ty_display.
  DATA : lv_type     TYPE raw4,
         ls_cellattr TYPE lvc_s_styl.

  CLEAR : lv_type.
  lv_type = cl_gui_alv_grid=>mc_style_disabled.

  CLEAR: ls_cellattr.
  ls_cellattr-fieldname = uv_fname.
  ls_cellattr-style     = lv_type.
  INSERT ls_cellattr INTO TABLE us_alv-style.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_check_data
*&---------------------------------------------------------------------*
FORM frm_check_data .

  SELECT 'I' AS sign ,'EQ' AS option,werks AS low  INTO TABLE @lr_werks FROM t001w WHERE werks IN @s_werks.

  LOOP AT  lr_werks .
    AUTHORITY-CHECK OBJECT 'M_LPET_WRK'
                       ID  'WERKS'
                     FIELD lr_werks-low.
    IF  sy-subrc <> 0.
      DELETE lr_werks.
    ENDIF.
  ENDLOOP.

  IF lr_werks[] IS INITIAL .
    MESSAGE '工厂无权限' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING AND RETURN TO SCREEN 0.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_get_bsart
*&---------------------------------------------------------------------*
FORM frm_get_bsart .
  CLEAR s_bsart[].
  IF p_po IS NOT INITIAL."采购订单
    s_bsart[] = VALUE #( ( sign = 'I' option = 'EQ' low = 'Z001' )
                         ( sign = 'I' option = 'EQ' low = 'Z002' )
                         ( sign = 'I' option = 'EQ' low = 'Z003' )
                         ( sign = 'I' option = 'EQ' low = 'Z004' )
                         ( sign = 'I' option = 'EQ' low = 'Z006' )
                         ( sign = 'I' option = 'EQ' low = 'Z008' )
                         ( sign = 'I' option = 'EQ' low = 'Z011' )
                       ).
  ENDIF.
  IF p_pop IS NOT INITIAL."采购计划协议
    s_bsart[] = VALUE #( BASE s_bsart[] ( sign = 'I' option = 'EQ' low = 'ZLP' )
                       ).
  ENDIF.

ENDFORM.

* Begin of Addition-20251204-AEJP
*&---------------------------------------------------------------------*
*& Form frm_aejp_prepare
*&---------------------------------------------------------------------*
*& 生成支取数之后：按物料、供应商、工厂认一张日本计划协议，
*& 再反查对端生产 SA。两张都写进 gt_detail。涂绿只落在 9001。
*& 库存地点用日本 SA 的库存地点，没有再用本组第一张凭证的库存地点。
*&---------------------------------------------------------------------*
FORM frm_aejp_prepare.

  DATA: lv_bukrs     TYPE bukrs,
        lv_bsart     TYPE char100,
        lv_werks     TYPE char100,
        lv_matnr     TYPE matnr,
        lv_plm_matnr TYPE matnr,
        lv_best_date TYPE zmmt0010-zcsrq,
        lv_best_time TYPE zmmt0010-zcssj,
        lv_ww        TYPE zmmt0010-zwwjgbs,
        lv_ekko_ok   TYPE char1,
        lv_ekpo_ok   TYPE char1,
        lv_text      TYPE char40,
        lv_v1        TYPE char100,
        lv_v2        TYPE char100,
        lv_v3        TYPE char100,
        lv_lgort     TYPE ekpo-lgort,
        lv_lifnr_ae  TYPE lifnr,
        lv_werks_ae  TYPE werks_d,
        lv_jp_ebeln  TYPE ebeln,
        lv_jp_ebelp  TYPE ebelp,
        lv_ae_ebeln  TYPE ebeln,
        lv_ae_ebelp  TYPE ebelp.

  DATA: lr_matnr   TYPE RANGE OF matnr,
        ls_matnr   LIKE LINE OF lr_matnr,
        lr_ly      TYPE RANGE OF zmmt_trade_auto-zsapno_ly,
        ls_ly      LIKE LINE OF lr_ly,
        lt_doc     TYPE STANDARD TABLE OF ty_ekko_ae,
        ls_doc     TYPE ty_ekko_ae,
        lt_po_key  TYPE STANDARD TABLE OF ty_ekpo_ae,
        ls_po_key  TYPE ty_ekpo_ae,
        lt_pr_key  TYPE STANDARD TABLE OF ty_eban_lg,
        ls_pr_key  TYPE ty_eban_lg,
        lt_ekko    TYPE STANDARD TABLE OF ty_ekko_ae,
        ls_ekko    TYPE ty_ekko_ae,
        lt_ekpo    TYPE STANDARD TABLE OF ty_ekpo_ae,
        ls_ekpo    TYPE ty_ekpo_ae,
        lt_eban    TYPE STANDARD TABLE OF ty_eban_lg,
        ls_eban    TYPE ty_eban_lg,
        lt_lg_first TYPE STANDARD TABLE OF ty_grp,
        ls_lg_first TYPE ty_grp,
        lt_trade   TYPE STANDARD TABLE OF ty_trade,
        ls_trade   TYPE ty_trade,
        lt_aejp_key TYPE STANDARD TABLE OF ty_aejp_key,
        lt_best    TYPE STANDARD TABLE OF ty_aejp_key,
        ls_key     TYPE ty_aejp_key,
        lt_ae_po   TYPE STANDARD TABLE OF ty_ekpo_ae,
        lt_ae_ek   TYPE STANDARD TABLE OF ty_aejp_ek,
        ls_ae_ek   TYPE ty_aejp_ek,
        lt_cfg     TYPE STANDARD TABLE OF ty_cfg,
        ls_cfg     TYPE ty_cfg,
        lt_plm     TYPE STANDARD TABLE OF ty_plm,
        ls_plm     TYPE ty_plm,
        ls_src     TYPE ty_src,
        ls_grp     TYPE ty_grp,
        ls_det     TYPE ty_detail_ae.

  FIELD-SYMBOLS: <fs_grp>  LIKE LINE OF gt_grp,
                 <fs_det>  LIKE LINE OF gt_detail,
                 <fs_disp> LIKE LINE OF gt_display,
                 <fs_new>  LIKE LINE OF gt_new_ver.

  CLEAR gt_grp.

* 采购订单和计划协议：凭证号查 EKKO，凭证号加行号查 EKPO。
  LOOP AT gt_src INTO ls_src WHERE src_kind = 'PO'.
    IF ls_src-ebeln IS NOT INITIAL.
      CLEAR ls_doc.
      ls_doc-ebeln = ls_src-ebeln.
      APPEND ls_doc TO lt_doc.
      CLEAR ls_po_key.
      ls_po_key-ebeln = ls_src-ebeln.
      ls_po_key-ebelp = ls_src-ebelp.
      APPEND ls_po_key TO lt_po_key.
    ENDIF.
  ENDLOOP.
  SORT lt_doc BY ebeln.
  DELETE ADJACENT DUPLICATES FROM lt_doc COMPARING ebeln.
  SORT lt_po_key BY ebeln ebelp.
  DELETE ADJACENT DUPLICATES FROM lt_po_key COMPARING ebeln ebelp.

* 采购申请只取号，后面读 EBAN 的库存地点。申请不参与认计划协议。
  LOOP AT gt_src INTO ls_src WHERE src_kind = 'PR'.
    IF ls_src-ebeln IS NOT INITIAL.
      CLEAR ls_pr_key.
      ls_pr_key-banfn = ls_src-ebeln.
      ls_pr_key-bnfpo = ls_src-ebelp.
      APPEND ls_pr_key TO lt_pr_key.
    ENDIF.
  ENDLOOP.
  SORT lt_pr_key BY banfn bnfpo.
  DELETE ADJACENT DUPLICATES FROM lt_pr_key COMPARING banfn bnfpo.

* 抬头取供应商、凭证类型、公司。行项目取工厂、库存地点。申请只取库存地点。
  IF lt_doc IS NOT INITIAL.
    SELECT ebeln, lifnr, bsart, bukrs
      FROM ekko
      FOR ALL ENTRIES IN @lt_doc
      WHERE ebeln = @lt_doc-ebeln
      INTO CORRESPONDING FIELDS OF TABLE @lt_ekko.
    SORT lt_ekko BY ebeln.
  ENDIF.

  IF lt_po_key IS NOT INITIAL.
    SELECT ebeln, ebelp, werks, lgort
      FROM ekpo
      FOR ALL ENTRIES IN @lt_po_key
      WHERE ebeln = @lt_po_key-ebeln
        AND ebelp = @lt_po_key-ebelp
      INTO CORRESPONDING FIELDS OF TABLE @lt_ekpo.
    SORT lt_ekpo BY ebeln ebelp.
  ENDIF.

  IF lt_pr_key IS NOT INITIAL.
    SELECT banfn, bnfpo, lgort
      FROM eban
      FOR ALL ENTRIES IN @lt_pr_key
      WHERE banfn = @lt_pr_key-banfn
        AND bnfpo = @lt_pr_key-bnfpo
      INTO CORRESPONDING FIELDS OF TABLE @lt_eban.
    SORT lt_eban BY banfn bnfpo.
  ENDIF.

* 只认采购计划协议，凭证类型 ZLP。采购订单留在原取数里，不进这张对照。
* 同一物料、供应商、工厂只留一张、一个行号。多出来时按凭证号、行号取第一张。
  LOOP AT gt_src INTO ls_src WHERE src_kind = 'PO'.
    CLEAR ls_ekko.
    READ TABLE lt_ekko INTO ls_ekko
      WITH KEY ebeln = ls_src-ebeln
      BINARY SEARCH.
    CHECK sy-subrc = 0.
* 原程序勾选采购计划协议时，取数范围就是 ZLP。这里沿用，说明书未单写此类型。
    CHECK ls_ekko-bsart = 'ZLP'.
    CLEAR ls_grp.
    ls_grp-matnr = ls_src-matnr.
    ls_grp-lifnr = ls_src-lifnr.
    ls_grp-werks = ls_src-werks.
    ls_grp-zjp_ebeln = ls_src-ebeln.
    ls_grp-zjp_ebelp = ls_src-ebelp.
    ls_grp-zjp_bsart = ls_ekko-bsart.
    ls_grp-bukrs = ls_ekko-bukrs.
    APPEND ls_grp TO gt_grp.
  ENDLOOP.
  SORT gt_grp BY matnr lifnr werks zjp_ebeln zjp_ebelp.
  DELETE ADJACENT DUPLICATES FROM gt_grp COMPARING matnr lifnr werks.

* 库存地点：先记下这一组第一张有库存地点的凭证，日本 SA 有值时再盖掉。
  LOOP AT gt_src INTO ls_src.
    CLEAR lv_lgort.
    IF ls_src-src_kind = 'PR'.
      CLEAR ls_eban.
      READ TABLE lt_eban INTO ls_eban
        WITH KEY banfn = ls_src-ebeln
                 bnfpo = ls_src-ebelp
        BINARY SEARCH.
      IF sy-subrc = 0.
        lv_lgort = ls_eban-lgort.
      ENDIF.
    ELSE.
      CLEAR ls_ekpo.
      READ TABLE lt_ekpo INTO ls_ekpo
        WITH KEY ebeln = ls_src-ebeln
                 ebelp = ls_src-ebelp
        BINARY SEARCH.
      IF sy-subrc = 0.
        lv_lgort = ls_ekpo-lgort.
      ENDIF.
    ENDIF.
    CHECK lv_lgort IS NOT INITIAL.
    READ TABLE lt_lg_first TRANSPORTING NO FIELDS
      WITH KEY matnr = ls_src-matnr
               lifnr = ls_src-lifnr
               werks = ls_src-werks.
    IF sy-subrc <> 0.
      CLEAR ls_lg_first.
      ls_lg_first-matnr = ls_src-matnr.
      ls_lg_first-lifnr = ls_src-lifnr.
      ls_lg_first-werks = ls_src-werks.
      ls_lg_first-zlgort = lv_lgort.
      APPEND ls_lg_first TO lt_lg_first.
    ENDIF.
  ENDLOOP.
  SORT lt_lg_first BY matnr lifnr werks.

  IF gt_grp IS NOT INITIAL.
* 配置：功能 ZMM0720，键 WERKS，记录号 00000001。后面按公司代码再对工厂、类型、委外 1。
    SELECT bukrs, value1, value2, value3
      FROM zcnmmcp01
      WHERE sele_func = 'ZMM0720'
        AND sele_key  = 'WERKS'
        AND rec_no    = '00000001'
      INTO CORRESPONDING FIELDS OF TABLE @lt_cfg.

* 物料和日本 SA 各准备内部号、外部号两套，表里两种存法都能对上。
    LOOP AT gt_grp INTO ls_grp.
      CLEAR ls_matnr.
      ls_matnr-sign = 'I'.
      ls_matnr-option = 'EQ'.
      ls_matnr-low = ls_grp-matnr.
      APPEND ls_matnr TO lr_matnr.
      CLEAR lv_text.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
        EXPORTING
          input  = ls_grp-matnr
        IMPORTING
          output = lv_text.
      CONDENSE lv_text NO-GAPS.
      IF lv_text IS NOT INITIAL.
        CLEAR ls_matnr.
        ls_matnr-sign = 'I'.
        ls_matnr-option = 'EQ'.
        ls_matnr-low = lv_text.
        APPEND ls_matnr TO lr_matnr.
      ENDIF.

      CLEAR ls_ly.
      ls_ly-sign = 'I'.
      ls_ly-option = 'EQ'.
      ls_ly-low = ls_grp-zjp_ebeln.
      APPEND ls_ly TO lr_ly.
      CLEAR lv_text.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
        EXPORTING
          input  = ls_grp-zjp_ebeln
        IMPORTING
          output = lv_text.
      CONDENSE lv_text NO-GAPS.
      IF lv_text IS NOT INITIAL.
        CLEAR ls_ly.
        ls_ly-sign = 'I'.
        ls_ly-option = 'EQ'.
        ls_ly-low = lv_text.
        APPEND ls_ly TO lr_ly.
      ENDIF.
    ENDLOOP.
    SORT lr_matnr BY low.
    DELETE ADJACENT DUPLICATES FROM lr_matnr COMPARING low.
    SORT lr_ly BY low.
    DELETE ADJACENT DUPLICATES FROM lr_ly COMPARING low.

* 委外标识：处理方式 0 或 1，后面按物料取日期、时间最新的一条。
    IF lr_matnr IS NOT INITIAL.
      SELECT matnr, zwwjgbs, zcsrq, zcssj
        FROM zmmt0010
        WHERE matnr IN @lr_matnr
          AND ( zprocess = '0' OR zprocess = '1' )
        INTO CORRESPONDING FIELDS OF TABLE @lt_plm.
    ENDIF.

* 当前凭证是日本 SA。ZSAPNO_LY 对当前，ZSAPNO 是对端生产 SA。
    IF lr_ly IS NOT INITIAL.
      SELECT zsapno, zsap_line, zsapno_ly, zsap_line_ly, zcsrq, zcssj
        FROM zmmt_trade_auto
        WHERE zzcj   = 'B01'
          AND zstep  = '1'
          AND zsxbj  = ' '
          AND zstaus = 'S'
          AND zsapno_ly IN @lr_ly
        INTO CORRESPONDING FIELDS OF TABLE @lt_trade.
    ENDIF.

* 来源号是日本 SA，ZSAPNO 是对端生产 SA。转成内部号后再比较。
    LOOP AT lt_trade INTO ls_trade.
      CLEAR: lv_jp_ebeln, lv_jp_ebelp, lv_ae_ebeln, lv_ae_ebelp.
      PERFORM frm_aejp_to_ebeln USING ls_trade-zsapno_ly CHANGING lv_jp_ebeln.
      PERFORM frm_aejp_to_ebelp USING ls_trade-zsap_line_ly CHANGING lv_jp_ebelp.
      PERFORM frm_aejp_to_ebeln USING ls_trade-zsapno CHANGING lv_ae_ebeln.
      PERFORM frm_aejp_to_ebelp USING ls_trade-zsap_line CHANGING lv_ae_ebelp.
      CHECK lv_jp_ebeln IS NOT INITIAL.
      CLEAR ls_key.
      ls_key-src_ebeln = lv_jp_ebeln.
      ls_key-src_ebelp = lv_jp_ebelp.
      ls_key-ebeln = lv_ae_ebeln.
      ls_key-ebelp = lv_ae_ebelp.
      ls_key-zcsrq = ls_trade-zcsrq.
      ls_key-zcssj = ls_trade-zcssj.
      APPEND ls_key TO lt_aejp_key.
    ENDLOOP.
* 同一张日本 SA 有多条时，留日期、时间最新的一条。
    SORT lt_aejp_key BY src_ebeln src_ebelp zcsrq DESCENDING zcssj DESCENDING.
    LOOP AT lt_aejp_key INTO ls_key.
      READ TABLE lt_best TRANSPORTING NO FIELDS
        WITH KEY src_ebeln = ls_key-src_ebeln
                 src_ebelp = ls_key-src_ebelp.
      IF sy-subrc <> 0.
        APPEND ls_key TO lt_best.
      ENDIF.
    ENDLOOP.
    SORT lt_best BY src_ebeln src_ebelp.

    LOOP AT lt_best INTO ls_key WHERE ebeln IS NOT INITIAL.
      CLEAR ls_po_key.
      ls_po_key-ebeln = ls_key-ebeln.
      ls_po_key-ebelp = ls_key-ebelp.
      APPEND ls_po_key TO lt_ae_po.
    ENDLOOP.
    SORT lt_ae_po BY ebeln ebelp.
    DELETE ADJACENT DUPLICATES FROM lt_ae_po COMPARING ebeln ebelp.

* 对端抬头和行一次取出。两张都有这条协议才留供应商和工厂。
    IF lt_ae_po IS NOT INITIAL.
      SELECT a~ebeln, a~ebelp, b~lifnr, b~bsart, b~bukrs, a~werks, a~lgort
        FROM ekpo AS a
        INNER JOIN ekko AS b
          ON a~ebeln = b~ebeln
        FOR ALL ENTRIES IN @lt_ae_po
        WHERE a~ebeln = @lt_ae_po-ebeln
          AND a~ebelp = @lt_ae_po-ebelp
        INTO CORRESPONDING FIELDS OF TABLE @lt_ae_ek.
      SORT lt_ae_ek BY ebeln ebelp.
    ENDIF.

* 回写每一组：最新委外标识、对端协议、配置是否命中、可替换的供应商和工厂、库存地点。
    LOOP AT gt_grp ASSIGNING <fs_grp>.
      CLEAR: lv_best_date, lv_best_time, lv_ww.
      PERFORM frm_aejp_to_matnr USING <fs_grp>-matnr CHANGING lv_matnr.
      LOOP AT lt_plm INTO ls_plm.
        PERFORM frm_aejp_to_matnr USING ls_plm-matnr CHANGING lv_plm_matnr.
        CHECK lv_plm_matnr = lv_matnr.
        IF ls_plm-zcsrq > lv_best_date
          OR ( ls_plm-zcsrq = lv_best_date AND ls_plm-zcssj >= lv_best_time ).
          lv_best_date = ls_plm-zcsrq.
          lv_best_time = ls_plm-zcssj.
          lv_ww = ls_plm-zwwjgbs.
        ENDIF.
      ENDLOOP.
      <fs_grp>-zwwjgbs = lv_ww.

      CLEAR ls_key.
      READ TABLE lt_best INTO ls_key
        WITH KEY src_ebeln = <fs_grp>-zjp_ebeln
                 src_ebelp = <fs_grp>-zjp_ebelp
        BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_grp>-zae_ebeln = ls_key-ebeln.
        <fs_grp>-zae_ebelp = ls_key-ebelp.
      ENDIF.

      CLEAR: lv_ekko_ok, lv_ekpo_ok, lv_lifnr_ae, lv_werks_ae.
      IF <fs_grp>-zae_ebeln IS NOT INITIAL.
        CLEAR ls_ae_ek.
        READ TABLE lt_ae_ek INTO ls_ae_ek
          WITH KEY ebeln = <fs_grp>-zae_ebeln
                   ebelp = <fs_grp>-zae_ebelp
          BINARY SEARCH.
        IF sy-subrc = 0.
          lv_ekko_ok = 'X'.
          lv_ekpo_ok = 'X'.
          lv_lifnr_ae = ls_ae_ek-lifnr.
          lv_werks_ae = ls_ae_ek-werks.
        ENDIF.
      ENDIF.

      CLEAR <fs_grp>-zcfg_hit.
      lv_bukrs = <fs_grp>-bukrs.
      LOOP AT lt_cfg INTO ls_cfg WHERE bukrs = lv_bukrs.
        lv_v1 = ls_cfg-value1.
        lv_v2 = ls_cfg-value2.
        lv_v3 = ls_cfg-value3.
        CONDENSE lv_v1 NO-GAPS.
        CONDENSE lv_v2 NO-GAPS.
        CONDENSE lv_v3 NO-GAPS.
        lv_werks = <fs_grp>-werks.
        CONDENSE lv_werks NO-GAPS.
        lv_bsart = <fs_grp>-zjp_bsart.
        CONDENSE lv_bsart NO-GAPS.
        IF lv_v1 = lv_werks
          AND lv_v2 = lv_bsart
          AND lv_v3 = '1'.
          <fs_grp>-zcfg_hit = 'X'.
          EXIT.
        ENDIF.
      ENDLOOP.

* 配置命中，并且对端供应商、工厂都有值，才允许发布时替换。
      IF <fs_grp>-zcfg_hit = 'X'
        AND lv_ekko_ok = 'X'
        AND lv_ekpo_ok = 'X'
        AND lv_lifnr_ae IS NOT INITIAL
        AND lv_werks_ae IS NOT INITIAL.
        <fs_grp>-zaejp_lifnr = lv_lifnr_ae.
        <fs_grp>-zaejp_werks = lv_werks_ae.
        <fs_grp>-zaejp_ok = 'X'.
      ENDIF.

      CLEAR ls_lg_first.
      READ TABLE lt_lg_first INTO ls_lg_first
        WITH KEY matnr = <fs_grp>-matnr
                 lifnr = <fs_grp>-lifnr
                 werks = <fs_grp>-werks
        BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_grp>-zlgort = ls_lg_first-zlgort.
      ENDIF.
      CLEAR ls_ekpo.
      READ TABLE lt_ekpo INTO ls_ekpo
        WITH KEY ebeln = <fs_grp>-zjp_ebeln
                 ebelp = <fs_grp>-zjp_ebelp
        BINARY SEARCH.
      IF sy-subrc = 0 AND ls_ekpo-lgort IS NOT INITIAL.
        <fs_grp>-zlgort = ls_ekpo-lgort.
      ENDIF.
    ENDLOOP.
  ENDIF.

* 不新增明细行。两张计划协议写到已经取到的 gt_detail 上。
  LOOP AT gt_detail ASSIGNING <fs_det>.
    CLEAR ls_grp.
    READ TABLE gt_grp INTO ls_grp
      WITH KEY matnr = <fs_det>-matnr
               lifnr = <fs_det>-lifnr
               werks = <fs_det>-werks
      BINARY SEARCH.
    IF sy-subrc = 0.
      <fs_det>-zjp_ebeln = ls_grp-zjp_ebeln.
      <fs_det>-zjp_ebelp = ls_grp-zjp_ebelp.
      <fs_det>-zae_ebeln = ls_grp-zae_ebeln.
      <fs_det>-zae_ebelp = ls_grp-zae_ebelp.
      <fs_det>-zwwjgbs = ls_grp-zwwjgbs.
      <fs_det>-zcfg_hit = ls_grp-zcfg_hit.
      <fs_det>-zaejp_ok = ls_grp-zaejp_ok.
      <fs_det>-zaejp_lifnr = ls_grp-zaejp_lifnr.
      <fs_det>-zaejp_werks = ls_grp-zaejp_werks.
      <fs_det>-zlgort = ls_grp-zlgort.
    ELSE.
      CLEAR ls_lg_first.
      READ TABLE lt_lg_first INTO ls_lg_first
        WITH KEY matnr = <fs_det>-matnr
                 lifnr = <fs_det>-lifnr
                 werks = <fs_det>-werks
        BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_det>-zlgort = ls_lg_first-zlgort.
      ENDIF.
    ENDIF.
  ENDLOOP.

* 9000 只要库存地点，用来按屏幕条件筛选。委外和对端协议不放到这个屏幕。
  LOOP AT gt_display ASSIGNING <fs_disp>.
    CLEAR ls_det.
    READ TABLE gt_detail INTO ls_det
      WITH KEY matnr = <fs_disp>-matnr
               lifnr = <fs_disp>-lifnr
               werks = <fs_disp>-werks.
    IF sy-subrc = 0.
      <fs_disp>-zlgort = ls_det-zlgort.
    ENDIF.
  ENDLOOP.

* 三列和绿色只放在 9001。9000 只带库存地点，给最后筛选用。
  LOOP AT gt_new_ver ASSIGNING <fs_new>.
    CLEAR ls_det.
    READ TABLE gt_detail INTO ls_det
      WITH KEY matnr = <fs_new>-matnr
               lifnr = <fs_new>-lifnr
               werks = <fs_new>-werks.
    IF sy-subrc = 0.
      <fs_new>-zlgort = ls_det-zlgort.
      <fs_new>-zwwjgbs = ls_det-zwwjgbs.
      <fs_new>-aejp_ebeln = ls_det-zae_ebeln.
      <fs_new>-aejp_ebelp = ls_det-zae_ebelp.
      <fs_new>-zaejp_lifnr = ls_det-zaejp_lifnr.
      <fs_new>-zaejp_werks = ls_det-zaejp_werks.
      <fs_new>-zcfg_hit = ls_det-zcfg_hit.
      <fs_new>-zaejp_ok = ls_det-zaejp_ok.
* 委外标识为 1，并且对端计划协议有号，9001 这一行涂绿。
      IF <fs_new>-zwwjgbs = '1' AND <fs_new>-aejp_ebeln IS NOT INITIAL.
        <fs_new>-row_color = 'C500'.
      ENDIF.
    ENDIF.
  ENDLOOP.

* 屏幕库存地点有输入才删行。不填就全部留下。
  IF s_lgort[] IS NOT INITIAL.
    DELETE gt_display WHERE zlgort NOT IN s_lgort.
    DELETE gt_new_ver WHERE zlgort NOT IN s_lgort.
    DELETE gt_detail WHERE zlgort NOT IN s_lgort.
    IF gt_display IS INITIAL.
      MESSAGE ID 'ZMM' TYPE 'S' NUMBER '000'
        DISPLAY LIKE 'E'.
      STOP.
    ENDIF.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_payload
*&---------------------------------------------------------------------*
*& 只换发出去的供应商和工厂。画面上的供应商、工厂不动。
*& 配置没对上，或没有对端供应商、工厂时，这一行仍按原报文发送。
*&---------------------------------------------------------------------*
FORM frm_aejp_payload CHANGING ct_plan TYPE zsrmtt_plan_data.

  DATA: lv_index TYPE i,
        lv_lifnr TYPE char20,
        ls_new   TYPE ty_display.

  FIELD-SYMBOLS <fs_plan> LIKE LINE OF ct_plan.

* 勾选行和发送副本按同样顺序逐条对应。只改副本上的供应商、工厂。
  CLEAR lv_index.
  LOOP AT gt_new_ver INTO ls_new
    WHERE zversion = gs_control-new_ver
      AND c_box = 'X'.
    lv_index = lv_index + 1.
    READ TABLE ct_plan ASSIGNING <fs_plan> INDEX lv_index.
    IF sy-subrc <> 0.
      EXIT.
    ENDIF.
    CHECK ls_new-zcfg_hit = 'X'.
    CHECK ls_new-zaejp_ok = 'X'.
    CLEAR lv_lifnr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_OUTPUT'
      EXPORTING
        input  = ls_new-zaejp_lifnr
      IMPORTING
        output = lv_lifnr.
    <fs_plan>-suppliercompanycode = lv_lifnr.
    <fs_plan>-invorganizationcode = ls_new-zaejp_werks.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_to_ebeln
*&---------------------------------------------------------------------*
*& 凭证号去空格后补前导零。空值不转。
*&---------------------------------------------------------------------*
FORM frm_aejp_to_ebeln USING iv_in TYPE any
                       CHANGING cv_ebeln TYPE ebeln.
  DATA lv_in TYPE char40.
  CLEAR cv_ebeln.
  lv_in = iv_in.
  CONDENSE lv_in NO-GAPS.
  CHECK lv_in IS NOT INITIAL.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_in
    IMPORTING
      output = cv_ebeln.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_to_ebelp
*&---------------------------------------------------------------------*
*& 行号去空格后补前导零。空值不转。
*&---------------------------------------------------------------------*
FORM frm_aejp_to_ebelp USING iv_in TYPE any
                       CHANGING cv_ebelp TYPE ebelp.
  DATA lv_in TYPE char40.
  CLEAR cv_ebelp.
  lv_in = iv_in.
  CONDENSE lv_in NO-GAPS.
  CHECK lv_in IS NOT INITIAL.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_in
    IMPORTING
      output = cv_ebelp.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_to_matnr
*&---------------------------------------------------------------------*
*& 物料号去空格后补前导零。内表和 ZMMT0010 存法不一致时靠这个对齐。
*&---------------------------------------------------------------------*
FORM frm_aejp_to_matnr USING iv_in TYPE any
                       CHANGING cv_matnr TYPE matnr.
  DATA lv_in TYPE char40.
  CLEAR cv_matnr.
  lv_in = iv_in.
  CONDENSE lv_in NO-GAPS.
  CHECK lv_in IS NOT INITIAL.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_in
    IMPORTING
      output = cv_matnr.
ENDFORM.
* End of Addition-20251204-AEJP
