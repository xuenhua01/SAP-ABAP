*&---------------------------------------------------------------------*
*& Report ZMM_SCHEDULE_PLAN
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zmm_schedule_plan MESSAGE-ID zsrm
  NO STANDARD PAGE HEADING.

TABLES: zmmt_dh_summary.

TYPES: BEGIN OF ty_ekko,
         ebeln TYPE ekko-ebeln,
         lifnr TYPE ekko-lifnr,
         bsart TYPE ekko-bsart,
         bukrs TYPE ekko-bukrs,
       END OF ty_ekko.

TYPES: BEGIN OF ty_output,
         c_box    TYPE char1,       " add by alice 交货计划协议调整增加复选框20230220
         no_sche  TYPE char1,       " add by alice ZMM012交货计划协议发布SRM 20230309
         ebeln    TYPE ekpo-ebeln,  " add by alice ZMM012交货计划协议发布SRM 20230309
         ebelp    TYPE ekpo-ebelp,  " add by alice ZMM012交货计划协议发布SRM 20230309
* Begin of Addition-20251204-AEJP
* 三列只展示。涂绿看委外标识 = 1 且 AEJP-SA 有号，不看配置表。
         zwwjgbs    TYPE char1,
         aejp_ebeln TYPE ekpo-ebeln,
         aejp_ebelp TYPE ekpo-ebelp,
* End of Addition-20251204-AEJP
         dispo    TYPE marc-dispo,
         dsnam    TYPE t024d-dsnam,
         werks    TYPE ekpo-werks,
         matnr    TYPE ekpo-matnr,
         maktx    TYPE makt-maktx,
         lifnr    TYPE ekko-lifnr,
         name1    TYPE adrc-name1,
         delkz    TYPE mdps-delkz,
         delb1    TYPE t457t-delb1,
         meins    TYPE ekpo-meins,
         zday     TYPE zmmt_dh_summary-zday,
         zversion TYPE zmmt_dh_summary-zversion,
         " 过去14天计划数
*         bmg14    TYPE pph_mdps_ext-mng01,
*         bmg13    TYPE pph_mdps_ext-mng01,
*         bmg12    TYPE pph_mdps_ext-mng01,
*         bmg11    TYPE pph_mdps_ext-mng01,
*         bmg10    TYPE pph_mdps_ext-mng01,
*         bmg09    TYPE pph_mdps_ext-mng01,
*         bmg08    TYPE pph_mdps_ext-mng01,
*         bmg07    TYPE pph_mdps_ext-mng01,
*         bmg06    TYPE pph_mdps_ext-mng01,
*         bmg05    TYPE pph_mdps_ext-mng01,
*         bmg04    TYPE pph_mdps_ext-mng01,
*         bmg03    TYPE pph_mdps_ext-mng01,
*         bmg02    TYPE pph_mdps_ext-mng01,
         bmg01    TYPE pph_mdps_ext-mng01,
         " 未来30天计划数
         amg00    TYPE pph_mdps_ext-mng01,
         amg01    TYPE pph_mdps_ext-mng01,
         amg02    TYPE pph_mdps_ext-mng01,
         amg03    TYPE pph_mdps_ext-mng01,
         amg04    TYPE pph_mdps_ext-mng01,
         amg05    TYPE pph_mdps_ext-mng01,
         amg06    TYPE pph_mdps_ext-mng01,
         amg07    TYPE pph_mdps_ext-mng01,
         amg08    TYPE pph_mdps_ext-mng01,
         amg09    TYPE pph_mdps_ext-mng01,
         amg10    TYPE pph_mdps_ext-mng01,
         amg11    TYPE pph_mdps_ext-mng01,
         amg12    TYPE pph_mdps_ext-mng01,
         amg13    TYPE pph_mdps_ext-mng01,
         amg14    TYPE pph_mdps_ext-mng01,
         amg15    TYPE pph_mdps_ext-mng01,
         amg16    TYPE pph_mdps_ext-mng01,
         amg17    TYPE pph_mdps_ext-mng01,
         amg18    TYPE pph_mdps_ext-mng01,
         amg19    TYPE pph_mdps_ext-mng01,
         amg20    TYPE pph_mdps_ext-mng01,
         amg21    TYPE pph_mdps_ext-mng01,
         amg22    TYPE pph_mdps_ext-mng01,
         amg23    TYPE pph_mdps_ext-mng01,
         amg24    TYPE pph_mdps_ext-mng01,
         amg25    TYPE pph_mdps_ext-mng01,
         amg26    TYPE pph_mdps_ext-mng01,
         amg27    TYPE pph_mdps_ext-mng01,
         amg28    TYPE pph_mdps_ext-mng01,
         amg29    TYPE pph_mdps_ext-mng01,
         amg30    TYPE pph_mdps_ext-mng01,
* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
         maxdate  TYPE eket-eindt.
         INCLUDE STRUCTURE zcnmms_amg.

* End of Addition-20250121-Kris
* Begin of Addition-20251204-AEJP
* 不在 ALV 上显示。配置命中时才给 zaejp_* 赋值，点发送时写进三张表。
TYPES:   lgort       TYPE ekpo-lgort,
         line_color  TYPE char4,
         zcfg_hit    TYPE char1,
         aejp_found  TYPE char1,
         aejp_bsart  TYPE ekko-bsart,
         aejp_bukrs  TYPE ekko-bukrs,
         aejp_lgort  TYPE ekpo-lgort,
         zaejp_lifnr TYPE lifnr,
         zaejp_ebeln TYPE ebeln,
         zaejp_ebelp TYPE ebelp,
         zaejp_werks TYPE werks_d.
* End of Addition-20251204-AEJP
TYPES:END OF ty_output.


TYPES: BEGIN OF ty_detail,
         delnr TYPE zmmt_dh_detail-delnr,
         delps TYPE zmmt_dh_detail-delps,
         delet TYPE zmmt_dh_detail-delet,
         dat00 TYPE zmmt_dh_detail-dat00,
         mng01 TYPE zmmt_dh_detail-mng01,
         meins TYPE zmmt_dh_detail-meins,
       END OF ty_detail.

TYPES: BEGIN OF ty_eket,
         ebeln TYPE eket-ebeln,
         ebelp TYPE eket-ebelp,
         eindt TYPE eket-eindt,
         etenr TYPE eket-etenr,
         menge TYPE eket-menge,
         wemng TYPE eket-wemng,
         matnr TYPE ekpo-matnr,
         werks TYPE ekpo-werks,
         meins TYPE ekpo-meins,
         umrez TYPE ekpo-umrez,
         umren TYPE ekpo-umren,
         lmein TYPE ekpo-lmein,
       END OF ty_eket.

** add by alice 20230309  交货计划协议发布SRM start
TYPES:BEGIN OF ty_ekpo,
        ebeln TYPE ekpo-ebeln,
        ebelp TYPE ekpo-ebelp,
        bsart TYPE ekko-bsart,
        lifnr TYPE ekko-lifnr,
        bukrs TYPE ekko-bukrs,
        matnr TYPE ekpo-matnr,
        werks TYPE ekpo-werks,
        lgort TYPE ekpo-lgort,
        meins TYPE ekpo-meins,
        umrez TYPE ekpo-umrez,
        umren TYPE ekpo-umren,
        lmein TYPE ekpo-lmein,
      END OF ty_ekpo.

*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 begin
TYPES: BEGIN OF ty_detail1,
         matnr TYPE zmmt_dh_detail-matnr,
         werks TYPE zmmt_dh_detail-werks,
         lifnr TYPE zmmt_dh_detail-lifnr,
         delkz TYPE zmmt_dh_detail-delkz,
         delnr TYPE zmmt_dh_detail-delnr,
         delps TYPE zmmt_dh_detail-delps,
         delet TYPE zmmt_dh_detail-delet,
         dat00 TYPE zmmt_dh_detail-dat00,
         mng01 TYPE zmmt_dh_detail-mng01,
         meins TYPE zmmt_dh_detail-meins,
       END OF ty_detail1.
*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 end


** add by handctq 20230712 历史未交货计划取消后发布SRM  start
TYPES: BEGIN OF ty_output1,
         c_box    TYPE char1,       " add by alice 交货计划协议调整增加复选框20230220
         no_sche  TYPE char1,       " add by alice ZMM012交货计划协议发布SRM 20230309
         ebeln    TYPE ekpo-ebeln,  " add by alice ZMM012交货计划协议发布SRM 20230309
         ebelp    TYPE ekpo-ebelp,  " add by alice ZMM012交货计划协议发布SRM 20230309
* Begin of Addition-20251204-AEJP
* 三列只展示。涂绿看委外标识 = 1 且 AEJP-SA 有号，不看配置表。
         zwwjgbs    TYPE char1,
         aejp_ebeln TYPE ekpo-ebeln,
         aejp_ebelp TYPE ekpo-ebelp,
* End of Addition-20251204-AEJP
         dispo    TYPE marc-dispo,
         dsnam    TYPE t024d-dsnam,
         werks    TYPE ekpo-werks,
         matnr    TYPE ekpo-matnr,
         maktx    TYPE makt-maktx,
         lifnr    TYPE ekko-lifnr,
         name1    TYPE adrc-name1,
         delkz    TYPE mdps-delkz,
         delb1    TYPE t457t-delb1,
         meins    TYPE ekpo-meins,
         zday     TYPE zmmt_dh_summary-zday,
         zversion TYPE zmmt_dh_summary-zversion,
         " 过去14天计划数
*         bmg14    TYPE pph_mdps_ext-mng01,
*         bmg13    TYPE pph_mdps_ext-mng01,
*         bmg12    TYPE pph_mdps_ext-mng01,
*         bmg11    TYPE pph_mdps_ext-mng01,
*         bmg10    TYPE pph_mdps_ext-mng01,
*         bmg09    TYPE pph_mdps_ext-mng01,
*         bmg08    TYPE pph_mdps_ext-mng01,
*         bmg07    TYPE pph_mdps_ext-mng01,
*         bmg06    TYPE pph_mdps_ext-mng01,
*         bmg05    TYPE pph_mdps_ext-mng01,
*         bmg04    TYPE pph_mdps_ext-mng01,
*         bmg03    TYPE pph_mdps_ext-mng01,
*         bmg02    TYPE pph_mdps_ext-mng01,
         bmg01    TYPE char30,
         " 未来30天计划数
         amg00    TYPE char30,
         amg01    TYPE char30,
         amg02    TYPE char30,
         amg03    TYPE char30,
         amg04    TYPE char30,
         amg05    TYPE char30,
         amg06    TYPE char30,
         amg07    TYPE char30,
         amg08    TYPE char30,
         amg09    TYPE char30,
         amg10    TYPE char30,
         amg11    TYPE char30,
         amg12    TYPE char30,
         amg13    TYPE char30,
         amg14    TYPE char30,
         amg15    TYPE char30,
         amg16    TYPE char30,
         amg17    TYPE char30,
         amg18    TYPE char30,
         amg19    TYPE char30,
         amg20    TYPE char30,
         amg21    TYPE char30,
         amg22    TYPE char30,
         amg23    TYPE char30,
         amg24    TYPE char30,
         amg25    TYPE char30,
         amg26    TYPE char30,
         amg27    TYPE char30,
         amg28    TYPE char30,
         amg29    TYPE char30,
         amg30    TYPE char30,
* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
         maxdate  TYPE eket-eindt.
         INCLUDE STRUCTURE zcnmms_amg1.
* End of Addition-20250121-Kris
* Begin of Addition-20251204-AEJP
* 和 ty_output 同一套隐藏字段，MOVE-CORRESPONDING 才能把涂绿和对应关系带到画面内表。
TYPES:   lgort       TYPE ekpo-lgort,
         line_color  TYPE char4,
         zcfg_hit    TYPE char1,
         aejp_found  TYPE char1,
         aejp_bsart  TYPE ekko-bsart,
         aejp_bukrs  TYPE ekko-bukrs,
         aejp_lgort  TYPE ekpo-lgort,
         zaejp_lifnr TYPE lifnr,
         zaejp_ebeln TYPE ebeln,
         zaejp_ebelp TYPE ebelp,
         zaejp_werks TYPE werks_d.
* End of Addition-20251204-AEJP
TYPES:END OF ty_output1.

TYPES: BEGIN OF ty_logs_delete.
         INCLUDE TYPE zmmt_dh_logs.
TYPES:   delps  TYPE delps,
         menge  TYPE eket-menge,
         eqflag TYPE char1,
       END OF ty_logs_delete.

* Begin of Addition-20251204-AEJP
TYPES: BEGIN OF ty_aejp_ek,
         ebeln TYPE ebeln,
         ebelp TYPE ebelp,
         lifnr TYPE lifnr,
         bsart TYPE bsart,
         bukrs TYPE bukrs,
         werks TYPE werks_d,
         lgort TYPE lgort_d,
       END OF ty_aejp_ek.

TYPES: BEGIN OF ty_lgort,
         ebeln TYPE ekpo-ebeln,
         ebelp TYPE ekpo-ebelp,
         lgort TYPE ekpo-lgort,
       END OF ty_lgort.

TYPES: BEGIN OF ty_cfg,
         bukrs  TYPE zcnmmcp01-bukrs,
         value1 TYPE zcnmmcp01-value1,
         value2 TYPE zcnmmcp01-value2,
         value3 TYPE zcnmmcp01-value3,
         value4 TYPE zcnmmcp01-value4,
       END OF ty_cfg.

TYPES: BEGIN OF ty_plm,
         matnr   TYPE zmmt0010-matnr,
         zwwjgbs TYPE zmmt0010-zwwjgbs,
         zcsrq   TYPE zmmt0010-zcsrq,
         zcssj   TYPE zmmt0010-zcssj,
       END OF ty_plm.

TYPES: BEGIN OF ty_trade,
         zsapno       TYPE zmmt_trade_auto-zsapno,
         zsap_line    TYPE zmmt_trade_auto-zsap_line,
         zsapno_ly    TYPE zmmt_trade_auto-zsapno_ly,
         zsap_line_ly TYPE zmmt_trade_auto-zsap_line_ly,
         zcsrq        TYPE zmmt_trade_auto-zcsrq,
         zcssj        TYPE zmmt_trade_auto-zcssj,
       END OF ty_trade.

TYPES: BEGIN OF ty_aejp_key,
         src_ebeln TYPE ebeln,
         src_ebelp TYPE ebelp,
         ebeln     TYPE ebeln,
         ebelp     TYPE ebelp,
         zcsrq     TYPE char8,
         zcssj     TYPE char6,
       END OF ty_aejp_key.
* End of Addition-20251204-AEJP

DATA: gt_output1 TYPE TABLE OF ty_output1,
      gs_output1 TYPE ty_output1.

DATA :gt_logs_delete  TYPE TABLE OF ty_logs_delete,
      gwa_logs_delete TYPE ty_logs_delete.

DATA :gt_logs_delete_eq  TYPE TABLE OF ty_logs_delete,
      gwa_logs_delete_eq TYPE ty_logs_delete.
** add by handctq 20230712 历史未交货计划取消后发布SRM  end
DATA : gwa_ekpo TYPE ty_ekpo,
       gt_ekpo  TYPE TABLE OF ty_ekpo.

DATA: gwa_output TYPE ty_output.
** add by alice 20230309  交货计划协议发布SRM end

DATA: gt_ekko TYPE SORTED TABLE OF ty_ekko
        WITH UNIQUE KEY ebeln.
DATA: gt_eket TYPE SORTED TABLE OF ty_eket
        WITH NON-UNIQUE KEY ebeln ebelp eindt.
DATA: gt_output TYPE STANDARD TABLE OF ty_output.
DATA: gt_detail TYPE STANDARD TABLE OF ty_detail.
DATA: gt_mdps TYPE pph_mdps_ext_tab.
DATA: gt_tools     TYPE ui_functions.  "功能码表，工具条集合
DATA lr_werks TYPE RANGE OF likp-werks WITH HEADER LINE.

DATA: ok_code TYPE sy-ucomm,
      gv_ok   TYPE sy-ucomm.

* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
DATA: gv_maxdate TYPE i. "最大日期范围
* End of Addition-20250121-Kris

* 全局控制变量
DATA: BEGIN OF gs_control,
        zday     TYPE sy-datum,
        zversion TYPE zcnmmversion, "change by alice 20230207 SAP-SRM交货计划协议发布SRM_版本号逻辑调整
        sent_ind TYPE boolean,     " 已发送标识
      END OF gs_control.

DATA: go_cont_9000 TYPE REF TO cl_gui_custom_container,
      go_dialog    TYPE REF TO cl_gui_dialogbox_container,
      go_alv_9000  TYPE REF TO cl_gui_alv_grid,
      gs_layo_9000 TYPE lvc_s_layo,
      gt_fcat_9000 TYPE lvc_t_fcat,
      go_alv_det   TYPE REF TO cl_gui_alv_grid,
      gs_layo_det  TYPE lvc_s_layo,
      gt_fcat_det  TYPE lvc_t_fcat.

SELECTION-SCREEN BEGIN OF BLOCK bk1 WITH FRAME.
  PARAMETERS:
    p_dispo TYPE marc-dispo.
SELECTION-SCREEN END OF BLOCK bk1.

SELECTION-SCREEN BEGIN OF BLOCK bk2 WITH FRAME.
  PARAMETERS:
* Begin of Addition-20251204-AEJP
*    p_pub TYPE boolean RADIOBUTTON GROUP rd1 USER-COMMAND uc1,
* 第一次进屏幕时单选框看起来是发布，变量还是空的，库存地点会被藏住。
    p_pub TYPE boolean RADIOBUTTON GROUP rd1 USER-COMMAND uc1 DEFAULT 'X',
* End of Addition-20251204-AEJP
    p_qry TYPE boolean RADIOBUTTON GROUP rd1.
  SELECT-OPTIONS:
    s_werks FOR zmmt_dh_summary-werks ,    "change by alice 20240116
    s_matnr FOR zmmt_dh_summary-matnr ,    "change by alice 20240116
    s_lifnr FOR zmmt_dh_summary-lifnr ,    "change by alice 20240116
    s_zday  FOR zmmt_dh_summary-zday  MODIF ID mf1,
* Begin of Addition-20251204-AEJP
*    s_zver  FOR zmmt_dh_summary-zversion MODIF ID mf1.
    s_zver  FOR zmmt_dh_summary-zversion MODIF ID mf1,
    s_lgort FOR gwa_ekpo-lgort MODIF ID mp2.
* End of Addition-20251204-AEJP
SELECTION-SCREEN END OF BLOCK bk2.


AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF screen-name = 'P_DISPO'.
      screen-required = '2'.
    ENDIF.
    IF screen-group1 = 'MF1'.
      screen-active = SWITCH #( p_qry WHEN abap_true THEN '1' ELSE '0' ).
    ENDIF.
* Begin of Addition-20251204-AEJP
* 库存地点只在发送这一支显示。查询那一支保持原来的屏幕。
    IF screen-group1 = 'MP2'.
      screen-active = SWITCH #( p_pub WHEN abap_true THEN '1' ELSE '0' ).
    ENDIF.
* End of Addition-20251204-AEJP
    MODIFY SCREEN.
  ENDLOOP.

* 事件处理类
CLASS lcl_evt_9000 DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS:
      handle_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
        IMPORTING
          e_object e_interactive,

      handle_user_command FOR EVENT user_command OF cl_gui_alv_grid
        IMPORTING
          e_ucomm,

      handle_hotspot_click FOR EVENT hotspot_click OF cl_gui_alv_grid
        IMPORTING
          e_row_id
          e_column_id,

      handle_close
        FOR EVENT close OF cl_gui_dialogbox_container
        IMPORTING sender.

ENDCLASS.

CLASS lcl_evt_9000 IMPLEMENTATION.
* 增加自定义按钮
  METHOD handle_toolbar.
    DATA: ls_toolbar  TYPE stb_button.
    IF p_pub = abap_true.
* append a separator to normal toolbar
      CLEAR ls_toolbar.
      MOVE 3 TO ls_toolbar-butn_type.
      APPEND ls_toolbar TO e_object->mt_toolbar.

      " add by alice 交货计划协议调整增加复选框20230220  start
* 全选/取消全选按钮
      CLEAR ls_toolbar.
      MOVE 'SELE_ALL' TO ls_toolbar-function.
      MOVE icon_select_all TO ls_toolbar-icon.
      MOVE '全选'(111) TO ls_toolbar-quickinfo.
      MOVE '全选'(112) TO ls_toolbar-text.
      APPEND ls_toolbar TO e_object->mt_toolbar.

      CLEAR ls_toolbar.
      MOVE 'CANC_SELE_ALL' TO ls_toolbar-function.
      MOVE icon_deselect_all TO ls_toolbar-icon.
      MOVE '取消全选'(111) TO ls_toolbar-quickinfo.
      MOVE '取消全选'(112) TO ls_toolbar-text.
      APPEND ls_toolbar TO e_object->mt_toolbar.
      " add by alice 交货计划协议调整增加复选框20230220  end

* 发布版本按钮
      CLEAR ls_toolbar.
      MOVE 'ZGEN' TO ls_toolbar-function.
      MOVE icon_mail TO ls_toolbar-icon.
      MOVE '发送SRM'(111) TO ls_toolbar-quickinfo.
      MOVE '发送SRM'(112) TO ls_toolbar-text.
      MOVE ' ' TO ls_toolbar-disabled.
      APPEND ls_toolbar TO e_object->mt_toolbar.
    ENDIF.
  ENDMETHOD.

* 相应按钮事件
  METHOD handle_user_command.
    CASE e_ucomm.
      WHEN 'ZGEN'.
        PERFORM frm_check.   " add by alice 交货计划协议调整增加复选框20230220
        PERFORM frm_to_srm.
        " add by alice 交货计划协议调整增加复选框20230220  start
      WHEN 'SELE_ALL'.
        PERFORM frm_select_all.
      WHEN 'CANC_SELE_ALL'.
        PERFORM  frm_deselect_all.
        " add by alice 交货计划协议调整增加复选框20230220  end
    ENDCASE.

    go_alv_9000->refresh_table_display( ).
  ENDMETHOD.

  METHOD handle_hotspot_click.
    PERFORM frm_click USING e_row_id e_column_id.
  ENDMETHOD.

  METHOD handle_close.
    CALL METHOD sender->set_visible
      EXPORTING
        visible = space.
  ENDMETHOD.

ENDCLASS.

START-OF-SELECTION.
  PERFORM frm_init.
** ADD BY ALICE 20240126  权限检查
  PERFORM frm_check_data.
** ADD BY ALICE 20240126  权限检查
  IF p_pub = abap_true.
    PERFORM frm_selection.
    PERFORM frm_collection.
* Begin of Addition-20251204-AEJP
* 原取数结束以后再筛库存地点，并填三列。查询分支不进这里。
    PERFORM frm_aejp_prepare.
* End of Addition-20251204-AEJP
  ELSE.
    PERFORM frm_query.
  ENDIF.
  CALL SCREEN 9000.

FORM frm_init.

  CLEAR: gs_control, gt_eket, gt_mdps, gt_ekko, gt_output.

* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
  CLEAR:gv_maxdate.
* End of Addition-20250121-Kris

  gs_control-zday = sy-datum.
* 取版本号
  DATA: lv_ver TYPE num02.
  SELECT MAX( zversion )
    FROM zmmt_dh_summary
   WHERE dispo = @p_dispo
     AND zday = @gs_control-zday
    INTO @DATA(lv_zversion)
     .
  IF sy-subrc = 0.
    lv_ver = lv_zversion+1(2).
  ENDIF.

  lv_ver = lv_ver + 1.
  gs_control-zversion = |V{ lv_ver }{ sy-datum }{ p_dispo }|.  "change by alice 20230227 SAP-SRM交货计划协议发布SRM_版本号逻辑调整

ENDFORM.

FORM frm_selection.
  DATA: lt_marc      TYPE TABLE OF marc WITH HEADER LINE,
        lt_eket      TYPE TABLE OF eket WITH HEADER LINE,
        lt_ekko      TYPE TABLE OF ekko WITH HEADER LINE,
        lt_ekpo      TYPE TABLE OF ekpo WITH HEADER LINE,
        ls_eket_uniq TYPE ty_eket.

* 取物料和工厂
  DATA: lt_mat TYPE pph_matnr_werks_berid_sel_tab.
** Change by wangchunbo 20220901 取数逻辑调整为包含已删除计划行（物理删除） start
  SELECT a~ebeln, a~ebelp, a~eindt, a~etenr,
         a~menge, a~wemng, b~matnr, b~werks,
         b~meins, b~umrez, b~umren, b~lmein
    FROM eket AS a INNER JOIN ekpo AS b
                      ON a~ebeln = b~ebeln
                     AND a~ebelp = b~ebelp
                   INNER JOIN marc AS c
                      ON b~matnr = c~matnr
                     AND b~werks = c~werks
" add by alice 20230407  start
                   INNER JOIN ekko AS d
                      ON a~ebeln = d~ebeln
                     AND d~frgke =  'G'
                     AND d~kdate >= @sy-datum
" add by alice 20230407  end
   WHERE b~bstyp = 'L'        " 取计划协议
     AND b~loekz = ' '        " 没有删除标识
     AND b~elikz = ' '        " 没有交货完成标识
* Change by handctq 20230712 未交货数量为0也要下发 start
*     AND a~menge > a~wemng    " 还有未交货数量
     AND a~menge >= a~wemng    " 还有未交货数量或数量为0
* Change by handctq 20230712 未交货数量为0也要下发 end

"add by alice 20240116  start
      AND b~matnr IN @s_matnr
      AND b~werks IN @lr_werks
      AND d~lifnr IN @s_lifnr
"add by alice 20240116  end
     AND c~dispo = @p_dispo
    ORDER BY a~ebeln, a~ebelp, a~eindt
    INTO TABLE @gt_eket.


** add by handctq 20230712 历史未交货计划取消后发布SRM  start
  DATA lwa_eket LIKE LINE OF gt_eket.
  CLEAR gt_logs_delete.

  SELECT
    *
    FROM zmmt_dh_logs
    FOR ALL ENTRIES IN @gt_eket
    WHERE dispo = @p_dispo
    AND ebeln = @gt_eket-ebeln
    AND ebelp = @gt_eket-ebelp
    AND etenr IS NOT INITIAL
    INTO  TABLE @DATA(gt_logs_delete_sort).

  SORT gt_logs_delete_sort BY ebeln ebelp zday DESCENDING zversion DESCENDING.
  DELETE ADJACENT DUPLICATES FROM gt_logs_delete_sort COMPARING ebeln ebelp.

  SELECT
    *
    FROM zmmt_dh_logs
    FOR ALL ENTRIES IN @gt_logs_delete_sort
    WHERE dispo = @p_dispo
    AND ebeln = @gt_logs_delete_sort-ebeln
    AND ebelp = @gt_logs_delete_sort-ebelp
    AND zday = @gt_logs_delete_sort-zday
    AND zversion = @gt_logs_delete_sort-zversion
    INTO CORRESPONDING FIELDS OF TABLE @gt_logs_delete
    .
  DATA(gt_logs_delete_temp) = gt_logs_delete.
  SORT gt_logs_delete BY ebeln ebelp etenr zday DESCENDING zversion DESCENDING.
  DELETE ADJACENT DUPLICATES FROM gt_logs_delete COMPARING ebeln ebelp etenr.

  DATA(gt_logs_delete_all) = gt_logs_delete.  "留一份用于下面删除历史无计划行数据
  SELECT
    ebeln,
    ebelp,
    etenr
    FROM eket
    INTO TABLE @DATA(lt_eket_del)
    FOR ALL ENTRIES IN @gt_logs_delete
    WHERE ebeln = @gt_logs_delete-ebeln
    AND ebelp = @gt_logs_delete-ebelp
    AND etenr = @gt_logs_delete-etenr.
  SORT lt_eket_del BY ebeln ebelp etenr.
  LOOP AT gt_logs_delete INTO DATA(lwa_logs_delete).
    READ TABLE lt_eket_del TRANSPORTING NO FIELDS WITH KEY ebeln = lwa_logs_delete-ebeln
                                                           ebelp = lwa_logs_delete-ebelp
                                                           etenr = lwa_logs_delete-etenr
                                                           BINARY SEARCH.
    IF sy-subrc <> 0.
      lwa_logs_delete-delps = lwa_logs_delete-ebelp.
      MODIFY gt_logs_delete FROM lwa_logs_delete.
    ELSE.
      DELETE gt_logs_delete.
    ENDIF.
  ENDLOOP.

  DELETE gt_logs_delete WHERE zmenge = 0 AND zwemng = 0 AND mng01 = 0 AND zmng01 = 0.

  SELECT
    a~*,
    menge
    FROM zmmt_dh_logs AS a
    JOIN @gt_eket AS b
    ON a~ebeln = b~ebeln
    AND a~ebelp = b~ebelp
    AND a~eindt = b~eindt
    AND b~menge = b~wemng
    WHERE dispo = @p_dispo
    AND a~etenr IS INITIAL
    APPENDING CORRESPONDING FIELDS OF TABLE @gt_logs_delete
    .
  LOOP AT gt_logs_delete INTO gwa_logs_delete WHERE delps IS INITIAL.
    gwa_logs_delete-delps = gwa_logs_delete-ebelp.
    gwa_logs_delete-eqflag = 'X'.
    MODIFY gt_logs_delete FROM gwa_logs_delete.
  ENDLOOP.

  SORT gt_logs_delete BY ebeln ebelp eindt etenr DESCENDING zday DESCENDING zversion DESCENDING.

  DELETE ADJACENT DUPLICATES FROM gt_logs_delete COMPARING ebeln ebelp eindt etenr.


  "剔除重复历史数据
  LOOP AT gt_logs_delete INTO gwa_logs_delete WHERE etenr IS INITIAL.
    READ TABLE gt_logs_delete_all INTO DATA(ls_logs_delete) WITH KEY ebeln = gwa_logs_delete-ebeln
                                                                 ebelp = gwa_logs_delete-ebelp
                                                                 eindt = gwa_logs_delete-eindt.
    IF sy-subrc = 0 AND ls_logs_delete-eindt IS NOT INITIAL.      "有相同日期，且有计划行，则删除历史行
      DELETE gt_logs_delete.
    ENDIF.
  ENDLOOP.

  "需删除的交货完成行
*  SORT gt_logs_delete_temp BY ebeln ebelp zday DESCENDING zversion DESCENDING.
  DELETE ADJACENT DUPLICATES FROM gt_logs_delete_temp COMPARING ebeln ebelp.
  SELECT
    a~*
    FROM zmmt_dh_logs AS a
    JOIN eket AS b ON a~ebeln = b~ebeln
                  AND a~ebelp = b~ebelp
                  AND a~eindt = b~eindt
                  AND a~etenr = b~etenr
                  AND a~zmenge = b~menge
                  AND a~zmenge = b~wemng
                  AND a~zwemng = b~wemng
    INTO CORRESPONDING FIELDS OF TABLE @gt_logs_delete_eq
    FOR ALL ENTRIES IN @gt_logs_delete_temp
    WHERE a~ebeln = @gt_logs_delete_temp-ebeln
    AND a~ebelp = @gt_logs_delete_temp-ebelp
*    AND a~zday = @gt_logs_delete_temp-zday
*    AND a~zversion = @gt_logs_delete_temp-zversion
    .


** add by handctq 20230712 历史未交货计划取消后发布SRM  end


  SELECT a~ebeln,
         a~ebelp,
         b~bsart,
         b~lifnr,
         b~bukrs,
         a~matnr,
         a~werks,
         a~lgort,
         a~meins,
         a~umrez,
         a~umren,
         a~lmein
    INTO TABLE @gt_ekpo
    FROM ekpo AS a INNER JOIN ekko AS b ON  a~ebeln  = b~ebeln
                   INNER JOIN marc AS c ON  a~matnr = c~matnr
                                        AND a~werks  = c~werks
    WHERE a~bstyp = 'L'
      AND a~loekz = ' '
      AND a~elikz = ' '
      AND c~dispo = @p_dispo
      AND b~kdate >= @sy-datum
"add by alice 20240116  start
      AND a~matnr IN @s_matnr
      AND a~werks IN @lr_werks
      AND b~lifnr IN @s_lifnr
"add by alice 20240116  end
    .

  IF  gt_ekpo IS NOT INITIAL.
    SELECT ebeln,
           ebelp,
           etenr
      INTO TABLE @DATA(lt_eket1)
      FROM eket FOR ALL ENTRIES IN @gt_ekpo
      WHERE ebeln = @gt_ekpo-ebeln
       AND  ebelp = @gt_ekpo-ebelp.
    SORT lt_eket1 BY ebeln ebelp.

    LOOP AT gt_ekpo INTO gwa_ekpo .
      READ TABLE lt_eket1 INTO DATA(ls_eket) WITH  KEY ebeln = gwa_ekpo-ebeln ebelp = gwa_ekpo-ebelp BINARY SEARCH.
      IF sy-subrc  = 0.
        DELETE gt_ekpo.
      ENDIF.
    ENDLOOP.
  ENDIF.
** add by alice 20230309 交货计划协议发布SRM  end


** change by alice 20230309 交货计划协议发布SRM  start
  IF gt_eket IS INITIAL AND gt_ekpo IS INITIAL.
    MESSAGE ID 'ZMM'
      TYPE 'S'
      NUMBER '000'
      DISPLAY LIKE 'E'.
    STOP.
  ENDIF.
** change by alice 20230309 交货计划协议发布SRM  end


*  SELECT * INTO TABLE lt_marc
*    FROM marc
*   WHERE dispo = p_dispo.
*
*  SORT lt_marc BY matnr werks.
*  DELETE ADJACENT DUPLICATES FROM lt_marc COMPARING matnr werks.
*  IF lt_marc[] IS NOT INITIAL.
*    SELECT * INTO TABLE lt_ekpo
*      FROM ekpo
*       FOR ALL ENTRIES IN lt_marc
*     WHERE matnr = lt_marc-matnr
*       AND werks = lt_marc-werks
*       AND bstyp = 'L'        " 取计划协议
*       AND loekz = ' '        " 没有删除标识
*       AND elikz = ' '.       " 没有交货完成标识
*
*    IF lt_ekpo[] IS NOT INITIAL.
*      SELECT * INTO TABLE lt_ekko
*        FROM ekko
*         FOR ALL ENTRIES IN lt_ekpo
*       WHERE ebeln = lt_ekpo-ebeln
*         AND bsart = 'ZLP'.
*
*      SORT lt_ekko BY ebeln.
*      LOOP AT lt_ekpo.
*        READ TABLE lt_ekko TRANSPORTING NO FIELDS WITH KEY ebeln = lt_ekpo-ebeln BINARY SEARCH.
*        IF sy-subrc <> 0.
*          DELETE lt_ekpo.
*        ENDIF.
*      ENDLOOP.
*    ENDIF.
*  ENDIF.
*
*  IF lt_ekpo[] IS NOT INITIAL.
*    SELECT *
*      FROM eket AS a
*      INTO TABLE lt_eket
*       FOR ALL ENTRIES IN lt_ekpo
*     WHERE a~ebeln = lt_ekpo-ebeln
*       AND a~ebelp = lt_ekpo-ebelp
*       AND a~menge > a~wemng.    " 还有未交货数量
*  ENDIF.
*
*  LOOP AT lt_ekpo.
*    CLEAR ls_eket_uniq.
*    ls_eket_uniq-ebeln = lt_ekpo-ebeln.
*    ls_eket_uniq-ebelp = lt_ekpo-ebelp.
*
*    CLEAR lt_eket.
*    READ TABLE lt_eket WITH KEY ebeln = lt_ekpo-ebeln
*                                ebelp = lt_ekpo-ebelp BINARY SEARCH.
*    IF sy-subrc = 0.
*      ls_eket_uniq-eindt = lt_eket-eindt.
*      ls_eket_uniq-etenr = lt_eket-etenr.
*      ls_eket_uniq-menge = lt_eket-menge.
*      ls_eket_uniq-wemng = lt_eket-wemng.
*    ENDIF.
*
*    ls_eket_uniq-matnr = lt_ekpo-matnr.
*    ls_eket_uniq-werks = lt_ekpo-werks.
*    ls_eket_uniq-meins = lt_ekpo-meins.
*    ls_eket_uniq-umrez = lt_ekpo-umrez.
*    ls_eket_uniq-umren = lt_ekpo-umren.
*    ls_eket_uniq-lmein = lt_ekpo-lmein.
*
*    INSERT ls_eket_uniq INTO TABLE gt_eket.
*  ENDLOOP.
*
*  IF gt_eket[] IS INITIAL.
*    MESSAGE ID 'ZMM'
*      TYPE 'S'
*      NUMBER '000'
*      DISPLAY LIKE 'E'.
*    STOP.
*  ENDIF.
** Change by wangchunbo 20220901 取数逻辑调整为包含已删除计划行（物理删除） end

* 取PO
  DATA(lt_ebeln) = gt_eket.
  DELETE ADJACENT DUPLICATES FROM lt_ebeln COMPARING ebeln.

  SELECT ebeln, lifnr, bsart, bukrs
    FROM ekko
     FOR ALL ENTRIES IN @lt_ebeln
   WHERE ebeln = @lt_ebeln-ebeln
    ORDER BY PRIMARY KEY
    INTO TABLE @gt_ekko.

* 准备物料列表
  lt_mat = VALUE #( FOR item IN gt_eket (
    matnr = item-matnr
    werks = item-werks )
    ).

* 取MRP数据
  TRY.
      DATA(lo_pph) = cl_pph_hana_access=>get_instance(
          cl_pph_hana_access=>gc_default_result_view_agg ).

      DATA lv_date TYPE sydatum.
* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*      " 截止日期为30天后
*      lv_date = sy-datum + 30.
      lv_date = sy-datum + 90.
* End of update-20250121-Kris
      lo_pph->execute_procedure_s4h(
        EXPORTING
            iv_cutoff_date = lv_date
            iv_mdbs = 'X'
            iv_mdla = 'X'
            it_selection = lt_mat
        IMPORTING
            et_mdps_out = gt_mdps
       ).
    CATCH cx_sql_exception INTO DATA(lo_exc).
  ENDTRY.

* 筛选MRP元素
  DELETE gt_mdps
   WHERE delkz <> 'LE'
     AND delkz <> 'LA'
     AND delkz <> 'IW'.
*&------BY HANDZY 20230614 START
  DELETE gt_mdps  WHERE delkz = 'LA' .
*&------BY HANDZY 20230614 END
*change by handctq 20230814取消删除需求数量为零 start
*  DELETE gt_mdps
*   WHERE mng01 = 0.
*change by handctq 20230814取消删除需求数量为零 end
** add by alice 20230510 排除数据 start

  LOOP AT gt_mdps INTO DATA(ls_mdps).
    READ TABLE gt_eket TRANSPORTING NO FIELDS WITH TABLE KEY ebeln = ls_mdps-delnr
                                                             ebelp = ls_mdps-delps
                                                             eindt = ls_mdps-dat00.
    IF  sy-subrc <> 0.
      DELETE gt_mdps.
    ENDIF.
  ENDLOOP.
** add by alice 20230510 排除数据 end

  IF gt_mdps IS INITIAL AND gt_ekpo IS INITIAL.
    MESSAGE ID 'ZMM'
      TYPE 'S'
      NUMBER '000'
      DISPLAY LIKE 'E'.
    STOP.
  ENDIF.

ENDFORM.

FORM frm_collection.

  DATA: lv_days_i   TYPE i,
        lv_days_num TYPE num02,
        lv_fdnam    TYPE fdnam.

  FIELD-SYMBOLS: <fs_mng> TYPE pph_mdps_ext-mng01.

* 按物料，供应商，MRP类型，日期汇总  "增加采购申请和行项目维度 BY HANDZY 20230614
  LOOP AT gt_mdps INTO DATA(ls_mdps).

    READ TABLE gt_ekko
        INTO DATA(ls_ekko)
        WITH TABLE KEY ebeln = ls_mdps-delnr.
    CHECK sy-subrc = 0.
* 读取输出记录
    READ TABLE gt_output ASSIGNING FIELD-SYMBOL(<fs_output>)
        WITH KEY dispo = p_dispo
                 werks = ls_mdps-werks
                 matnr = ls_mdps-matnr
                 lifnr = ls_ekko-lifnr
                 delkz = ls_mdps-delkz
                 ebeln = ls_mdps-delnr
                 ebelp = ls_mdps-delps
        BINARY SEARCH.
    IF sy-subrc <> 0.
* 如果没找到,填入新行
      INSERT INITIAL LINE INTO gt_output INDEX sy-tabix
          ASSIGNING <fs_output> .
      <fs_output> = CORRESPONDING #( ls_mdps ).
*& BY HAND ZY 20230612 START
      <fs_output>-ebeln = ls_mdps-delnr .
      <fs_output>-ebelp = ls_mdps-delps .
*& BY HAND ZY 20230612 END
      <fs_output>-dispo = p_dispo.
      <fs_output>-lifnr = ls_ekko-lifnr.
      <fs_output>-c_box = 'X'.     " add by alice 交货计划协议调整增加复选框20230220
      READ TABLE gt_eket INTO DATA(ls_eket)
        WITH KEY ebeln = ls_mdps-delnr
                 ebelp = ls_mdps-delps
        BINARY SEARCH.
      IF sy-subrc = 0.
        "marked by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----start
        <fs_output>-meins = ls_eket-lmein.    " change by alice 20231020 bug 修复
        "marked by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----end
        "add by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----start
        <fs_output>-meins = ls_eket-meins.
        "add by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----end
*        <fs_output>-meins = ls_eket-meins.     " add by alice 20231020 bug 修复
      ENDIF.
      <fs_output>-zday = gs_control-zday.
      <fs_output>-zversion = gs_control-zversion.
      " MRP计划员描述
      SELECT SINGLE dsnam
        FROM t024d
       WHERE dispo = @<fs_output>-dispo
         AND werks = @<fs_output>-werks
        INTO @<fs_output>-dsnam.
      " 物料描述
      SELECT SINGLE maktx
        FROM makt
       WHERE matnr = @<fs_output>-matnr
         AND spras = '1'
        INTO @<fs_output>-maktx.
      " 供应商名称
      SELECT SINGLE b~name1
        FROM lfa1 AS a INNER JOIN adrc AS b
                  ON a~adrnr = b~addrnumber
       WHERE a~lifnr = @<fs_output>-lifnr
        INTO @<fs_output>-name1
         .
      " MRP元素
      SELECT SINGLE delb1
        FROM t457t
       WHERE delkz = @ls_mdps-delkz
         AND spras = '1'
        INTO @<fs_output>-delb1.
    ENDIF.
    "marked by wxq 20231127---start
* 计算日期间隔
*    lv_days_i = ls_mdps-dat00 - sy-datum.
*    IF lv_days_i < 0.
*      lv_days_i = 1.
*      lv_fdnam = 'BMG'.
*    ELSE.
*      lv_fdnam = 'AMG'.
*    ENDIF.
*    lv_days_num = COND #(
*        WHEN lv_days_i > 30 THEN '30'
*        ELSE lv_days_i ).
*    lv_fdnam = |{ lv_fdnam }{ lv_days_num }|.
*    ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_output>
*        TO <fs_mng>.
*    IF <fs_mng> IS ASSIGNED.
*      <fs_mng> = <fs_mng> + ls_mdps-mng01.
*      UNASSIGN <fs_mng>.
*    ENDIF.
    "marked by wxq 20231127---end
  ENDLOOP.

** add by alice 20230309  交货计划协议发布SRM start
  LOOP AT  gt_ekpo INTO gwa_ekpo.
    MOVE-CORRESPONDING gwa_ekpo TO gwa_output.
    gwa_output-no_sche = 'X'.
    gwa_output-dispo = p_dispo.
    gwa_output-lifnr = gwa_ekpo-lifnr.
    gwa_output-c_box = 'X'.
    gwa_output-zday = gs_control-zday.
    gwa_output-zversion = gs_control-zversion.
    " MRP计划员描述
    SELECT SINGLE dsnam
      FROM t024d
     WHERE dispo = @gwa_output-dispo
       AND werks = @gwa_output-werks
      INTO @gwa_output-dsnam.
    " 物料描述
    SELECT SINGLE maktx
      FROM makt
     WHERE matnr = @gwa_output-matnr
       AND spras = '1'
      INTO @gwa_output-maktx.
    " 供应商名称
    SELECT SINGLE b~name1
      FROM lfa1 AS a INNER JOIN adrc AS b
                ON a~adrnr = b~addrnumber
     WHERE a~lifnr = @gwa_output-lifnr
      INTO @gwa_output-name1.
    APPEND gwa_output TO gt_output.
    CLEAR gwa_output.
  ENDLOOP.

* add by handctq 20230712 历史未交货计划取消后发布SRM  start
  CLEAR gwa_output.
  IF gt_logs_delete IS NOT INITIAL.
    " MRP计划员描述
    SELECT
      dispo,
      werks,
      dsnam
      FROM t024d
      INTO TABLE @DATA(lt_t024d)
      FOR ALL ENTRIES IN @gt_logs_delete
      WHERE dispo = @gt_logs_delete-dispo
      AND werks = @gt_logs_delete-werks
      .
    SORT lt_t024d BY dispo werks.
    " 物料描述
    SELECT
      matnr,
      maktx
      FROM makt
      INTO TABLE @DATA(lt_makt)
      FOR ALL ENTRIES IN @gt_logs_delete
      WHERE matnr = @gt_logs_delete-matnr
      AND spras = '1'.
    SORT lt_makt BY matnr.
    " 供应商名称
    SELECT
      a~lifnr,
      b~name1
      FROM lfa1 AS a INNER JOIN adrc AS b
                ON a~adrnr = b~addrnumber
      INTO TABLE @DATA(lt_adrc)
      FOR ALL ENTRIES IN @gt_logs_delete
      WHERE a~lifnr = @gt_logs_delete-lifnr.
    SORT lt_adrc BY lifnr.

    LOOP AT gt_logs_delete INTO gwa_logs_delete.
      READ TABLE gt_output ASSIGNING <fs_output>
        WITH KEY dispo = p_dispo
                 werks = gwa_logs_delete-werks
                 matnr = gwa_logs_delete-matnr
                 lifnr = gwa_logs_delete-lifnr
                 ebeln = gwa_logs_delete-ebeln
                 ebelp = gwa_logs_delete-ebelp.
      IF sy-subrc <> 0.
* 如果没找到,填入新行
        MOVE-CORRESPONDING gwa_logs_delete TO gwa_output.
        gwa_output-zday = gs_control-zday.
        gwa_output-zversion = gs_control-zversion.
        gwa_output-c_box = 'X'.
        " MRP计划员描述
        READ TABLE lt_t024d INTO DATA(ls_t024d) WITH KEY dispo = gwa_logs_delete-dispo werks = gwa_logs_delete-werks BINARY SEARCH.
        IF sy-subrc = 0.
          gwa_output-dsnam = ls_t024d-dsnam.
        ENDIF.
        " 物料描述
        READ TABLE lt_makt INTO DATA(ls_makt) WITH KEY matnr = gwa_logs_delete-matnr BINARY SEARCH.
        IF sy-subrc = 0.
          gwa_output-maktx = ls_makt-maktx.
        ENDIF.
        " MRP计划员描述
        READ TABLE lt_adrc INTO DATA(ls_adrc) WITH KEY lifnr = gwa_logs_delete-lifnr BINARY SEARCH.
        IF sy-subrc = 0.
          gwa_output-name1 = ls_adrc-name1.
        ENDIF.
        "marked by wxq 20231127---start
*        lv_days_i = gwa_logs_delete-eindt - sy-datum.
*        IF lv_days_i < 0.
*          lv_days_i = 1.
*          lv_fdnam = 'BMG'.
*        ELSE.
*          lv_fdnam = 'AMG'.
*        ENDIF.
*        lv_days_num = COND #(
*            WHEN lv_days_i > 30 THEN '30'
*            ELSE lv_days_i ).
*        lv_fdnam = |{ lv_fdnam }{ lv_days_num }|.
*        ASSIGN COMPONENT lv_fdnam OF STRUCTURE gwa_output
*            TO <fs_mng>.
*        IF <fs_mng> IS ASSIGNED.
*          <fs_mng> = '0.000'.
*          UNASSIGN <fs_mng>.
*        ENDIF.
*        ASSIGN gwa_output TO <fs_output>.
*        APPEND gwa_output TO gt_output.
        "marked by wxq 20231127---end
      ENDIF.
      "marked by wxq 20231127---start
*      lv_days_i = gwa_logs_delete-eindt - sy-datum.
*      IF lv_days_i < 0.
*        lv_days_i = 1.
*        lv_fdnam = 'BMG'.
*      ELSE.
*        lv_fdnam = 'AMG'.
*      ENDIF.
*      lv_days_num = COND #(
*          WHEN lv_days_i > 30 THEN '30'
*          ELSE lv_days_i ).
*      lv_fdnam = |{ lv_fdnam }{ lv_days_num }|.
*      ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_output>
*          TO <fs_mng>.
*      IF <fs_mng> IS ASSIGNED AND <fs_mng> = 0.
*        <fs_mng> = '0.000'.
*        UNASSIGN <fs_mng>.
*      ENDIF.
      "marked by wxq 20231127---end

    ENDLOOP.

  ENDIF.
* add by handctq 20230712 历史未交货计划取消后发布SRM  end


*------ADD BY RAIN 20230406  交货计划协议发布SRM 排除历史数据 begin
  SORT gt_output BY ebeln.
  IF gt_output IS NOT INITIAL.
    SELECT DISTINCT ebeln,kdate FROM ekko
      INTO TABLE @DATA(lt_kdate)
      FOR ALL ENTRIES IN @gt_output
      WHERE ebeln = @gt_output-ebeln.
    SORT lt_kdate BY ebeln.
    IF sy-subrc = 0.
      LOOP AT lt_kdate INTO DATA(ls_kdate).

        DELETE gt_output WHERE ebeln = ls_kdate-ebeln
                         AND   zday  > ls_kdate-kdate.
      ENDLOOP.
    ENDIF.
  ENDIF.
*------ADD BY RAIN 20230406  交货计划协议发布SRM 排除历史数据 end

*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 begin
  SORT gt_output BY ebeln.
  IF gt_output IS NOT INITIAL.

*    IF lt_output IS NOT INITIAL .
    SELECT a~ebeln,
           a~ebelp,
           a~matnr,
           a~werks,
           b~lifnr,
           b~frgke
   INTO TABLE @DATA(lt_ekpo)
   FROM ekpo AS a
   LEFT JOIN eket AS c ON  a~ebeln = c~ebeln
                        AND a~ebelp = c~ebelp
   INNER JOIN ekko AS b ON a~ebeln = b~ebeln
   FOR ALL ENTRIES IN  @gt_output
   WHERE a~matnr = @gt_output-matnr
     AND a~werks = @gt_output-werks
     AND b~lifnr = @gt_output-lifnr
     AND a~bstyp = 'L'
     AND a~loekz = ''
     AND b~frgke <> 'G'.
  ENDIF.

  SORT lt_ekpo BY ebeln ebelp.
  DELETE ADJACENT DUPLICATES FROM lt_ekpo COMPARING ebeln ebelp.
  SORT lt_ekpo BY ebeln ebelp matnr werks lifnr.
  LOOP AT gt_output INTO DATA(ls_output) .
    READ TABLE lt_ekpo INTO DATA(ls_ekpo) WITH KEY ebeln = ls_output-ebeln
                                                   ebelp = ls_output-ebelp
                                                   matnr =  ls_output-matnr
                                                   werks = ls_output-werks
                                                   lifnr = ls_output-lifnr BINARY SEARCH .
    IF sy-subrc = 0.
*      MESSAGE '发送SRM时报错,' && ls_ekpo-ebeln && '计划协议未批准' TYPE 'S' DISPLAY LIKE 'E'.
*      LEAVE SCREEN.
      DELETE gt_output.
    ENDIF.
  ENDLOOP.

*  SELECT DISTINCT
*    a~ebeln,
*    a~matnr,
*    a~werks,
*    b~lifnr,
*    c~frgke
*    FROM ekpo AS a
*    INNER JOIN @gt_output AS b
*    ON  a~matnr = b~matnr
*    AND a~werks = b~werks
*    INNER JOIN ekko AS c
*    ON  a~ebeln = c~ebeln
*    AND b~lifnr = c~lifnr
*    INTO TABLE @DATA(lt_frgke).
*  SORT lt_frgke BY ebeln.
*
*  IF sy-subrc = 0.
*    LOOP AT lt_frgke INTO DATA(ls_frgke).
*      IF ls_frgke-frgke <> 'G'.
**          DELETE gt_output WHERE matnr = ls_frgke-matnr
**                           AND   werks = ls_frgke-werks
**                           AND   lifnr = ls_frgke-lifnr
**                           AND   delb1 = ''.
*        DELETE gt_output WHERE ebeln = ls_frgke-ebeln
*                         AND   delkz = ''.
*      ENDIF.
*    ENDLOOP.
*  ENDIF.
*ENDIF.
*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 end
** add by alice 20230309  交货计划协议发布SRM end

** add by wxq 20231107   替换数量取值逻辑  start
  IF  gt_output IS NOT INITIAL.
    DATA(lv_date1) = sy-datum.
    DATA(lv_date2) = sy-datum.
    DATA(lv_date3) = sy-datum.

* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
    WITH +data AS ( SELECT DISTINCT ebeln,ebelp FROM @gt_output AS zdata )
    SELECT a~ebeln,
           a~ebelp,
*           a~plifz   "mark by again 20260920
           c~plifz  "add by again 20260920
      FROM ekpo AS a
      INNER JOIN +data AS b
        ON a~ebeln = b~ebeln
       AND a~ebelp = b~ebelp
      LEFT JOIN marc AS c "add by again 20260920
        ON a~matnr = c~matnr "add by again 20260920
       AND a~werks = c~werks "add by again 20260920
       INTO TABLE @DATA(lt_maxdate).
    IF sy-subrc = 0.
      SORT lt_maxdate BY plifz DESCENDING.
      READ TABLE lt_maxdate INTO DATA(ls_maxdate) INDEX 1.
      gv_maxdate = ls_maxdate-plifz + 7 + 1.
      IF gv_maxdate > 91 .
        gv_maxdate = 91.
      ENDIF.
    ELSE.
      gv_maxdate = 8.
    ENDIF.

    SORT lt_maxdate BY ebeln ebelp.

    LOOP AT gt_output ASSIGNING FIELD-SYMBOL(<fs_out1>).
      READ TABLE lt_maxdate ASSIGNING FIELD-SYMBOL(<fs_maxdate1>) WITH KEY ebeln = <fs_out1>-ebeln
                                                                           ebelp = <fs_out1>-ebelp
                                                                           BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_out1>-maxdate = sy-datum + <fs_maxdate1>-plifz + 7.
      ENDIF.
    ENDLOOP.
* End of Addition-20250121-Kris

    lv_date1 = sy-datum - 1. "当前日期前一天

* Begin of comment-20250121-Kris
* 日期范围扩大到最大90天
*    lv_date2 = sy-datum + 30. "当前日期前一天
*   "获取当前日期及未来三十天的数据
* End of comment-20250121-Kris

    SELECT ebeln,
           ebelp,
           eindt,
           etenr,"add by wxq 20241231
           menge ,
           dabmg
      FROM eket
       FOR ALL ENTRIES IN @gt_output
     WHERE ebeln = @gt_output-ebeln
       AND ebelp = @gt_output-ebelp
* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*       AND eindt <= @lv_date2
       AND eindt <= @gt_output-maxdate
* End of update-20250121-Kris
       AND eindt > @lv_date1
      INTO TABLE @DATA(lt_eketa_temp).

    SELECT ebeln,
          ebelp,
          eindt,
     SUM( menge ) AS menge ,
     SUM( dabmg  ) AS dabmg
    FROM @lt_eketa_temp AS a
   GROUP BY ebeln , ebelp, eindt
    INTO TABLE @DATA(lt_eketa).

    "获取当前日期前一天的EKET数据
    SELECT ebeln,
           ebelp,
           etenr,"add by wxq 20241231
           menge,
           eindt,
           dabmg
      FROM eket
       FOR ALL ENTRIES IN @gt_output
     WHERE ebeln = @gt_output-ebeln
       AND ebelp = @gt_output-ebelp
       AND eindt <= @lv_date1
      INTO TABLE @DATA(lt_eketb_temp).

    SELECT ebeln,
           ebelp,
      SUM( menge ) AS menge ,
      SUM( dabmg  ) AS dabmg
     FROM @lt_eketb_temp AS a
    GROUP BY ebeln , ebelp
     INTO TABLE @DATA(lt_eketb).

    CLEAR:lt_eketa_temp, lt_eketb_temp.

    SORT lt_eketa BY ebeln ebelp eindt.
    SORT lt_eketb BY ebeln ebelp.


*    delete gt_output where ebeln <> '5500000443'.

    LOOP AT gt_output ASSIGNING FIELD-SYMBOL(<fs_out>).
      READ TABLE lt_eketb ASSIGNING FIELD-SYMBOL(<fs_eketb>) WITH KEY ebeln = <fs_out>-ebeln
                                                                      ebelp = <fs_out>-ebelp
                                                                    BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_out>-bmg01 = <fs_eketb>-menge - <fs_eketb>-dabmg.
      ENDIF.

* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
      DATA(lv_maxdate) = <fs_out>-maxdate + 7 + 1.
      IF lv_maxdate > 91.
        lv_maxdate = 91.
      ENDIF.
* End of update-20250121-Kris

      lv_days_num = 00.
      lv_date3 = sy-datum.
* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*      DO 31 TIMES.
      DO lv_maxdate TIMES.
* End of update-20250121-Kris

        "动态获取当前日期+30对应的每一天的数量
        lv_fdnam = |{ 'AMG' }{ lv_days_num }|.
        READ TABLE lt_eketa ASSIGNING FIELD-SYMBOL(<fs_eketa>) WITH KEY ebeln = <fs_out>-ebeln
                                                                      ebelp = <fs_out>-ebelp
                                                                      eindt = lv_date3
                                                                    BINARY SEARCH.
        IF sy-subrc = 0.
          ASSIGN COMPONENT lv_fdnam OF STRUCTURE <fs_out> TO <fs_mng>.
          <fs_mng> = <fs_eketa>-menge - <fs_eketa>-dabmg.
        ENDIF.


        lv_days_num = lv_days_num + 1.
        lv_date3 = lv_date3 + 1.

      ENDDO.

    ENDLOOP.

  ENDIF.
** add by wxq 20231107  替换数量取值逻辑 end
ENDFORM.

FORM frm_query.

  SELECT a~*, b~dsnam, c~maktx, e~name1, f~delb1
    FROM zmmt_dh_summary AS a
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
          LEFT JOIN t457t AS f
            ON a~delkz = f~delkz
           AND f~spras = '1'
   WHERE a~dispo = @p_dispo
     AND a~werks IN @lr_werks
     AND a~matnr IN @s_matnr
     AND a~lifnr IN @s_lifnr
     AND a~zday IN @s_zday
     AND a~zversion IN @s_zver
   INTO CORRESPONDING FIELDS OF TABLE @gt_output.
  IF sy-subrc <> 0.
    MESSAGE s000(zmm) DISPLAY LIKE 'E'.
    STOP.
  ENDIF.

* Begin of Addition-20250121-Kris
* 日期范围扩大到最大90天
  gv_maxdate = 91.
* End of Addition-20250121-Kris

* 将历史版本的日期对齐
  LOOP AT gt_output ASSIGNING FIELD-SYMBOL(<fs_output>).
    PERFORM frm_adj_date CHANGING <fs_output>.
  ENDLOOP.

ENDFORM.

FORM frm_adj_date CHANGING cs_output TYPE ty_output.

  DATA: lv_days   TYPE i,
        lv_num    TYPE num2,
        lv_pos    TYPE num2,
        lv_fdnam  TYPE fdnam,
        ls_origin TYPE ty_output.

  FIELD-SYMBOLS: <fs_target> TYPE any,
                 <fs_source> TYPE any.

  CHECK cs_output-zday <> sy-datum.
  ls_origin = cs_output.
  " 计算发布日期与当前日期的间隔
  lv_days = sy-datum - cs_output-zday.

* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*  IF lv_days > 30.
*    lv_days = 31.
*  ENDIF.
*  DO 31 TIMES.
  IF lv_days > 90.
    lv_days = 91.
  ENDIF.
  DO gv_maxdate TIMES.
* End of update-20250121-Kris
    lv_fdnam = |AMG{ lv_num }|.
    ASSIGN COMPONENT lv_fdnam OF STRUCTURE cs_output
      TO <fs_target>.
    " 计算该日期在原计划中对应的字段
    lv_pos = lv_num + lv_days.
* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*    IF lv_pos > 30.
    IF lv_pos >  90.
* End of update-20250121-Kris
      CLEAR <fs_target>.
    ELSE.
      lv_fdnam = |AMG{ lv_pos }|.
      ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_origin
        TO <fs_source>.
      <fs_target> = <fs_source>.
    ENDIF.
    " 计数器加1
    lv_num = lv_num + 1.
  ENDDO.

* 对应过去日期
  CLEAR lv_num.
  DO lv_days TIMES.
    lv_fdnam = |AMG{ lv_num }|.
    ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_origin
        TO <fs_source>.
    cs_output-bmg01 = cs_output-bmg01 + <fs_source>.
    lv_num = lv_num + 1.
  ENDDO.

ENDFORM.

FORM alv_9000.
  IF go_alv_9000 IS INITIAL.
*add by handctq 20230714 修改数量字段为文本，便于控制 start
    MOVE-CORRESPONDING gt_output TO gt_output1.
    LOOP AT gt_output1 INTO gs_output1.
      PERFORM replace_zero CHANGING gs_output1.

      MODIFY gt_output1 FROM gs_output1.
    ENDLOOP.
*add by handctq 20230714 修改数量字段为文本，便于控制 end

*    CREATE OBJECT go_cont_9000
*      EXPORTING
*        container_name              = 'CC_9000'
*      EXCEPTIONS
*        cntl_error                  = 1
*        cntl_system_error           = 2
*        create_error                = 3
*        lifetime_error              = 4
*        lifetime_dynpro_dynpro_link = 5.
    CREATE OBJECT go_alv_9000
      EXPORTING
        i_parent = cl_gui_container=>screen0.
    PERFORM layo_9000 CHANGING gs_layo_9000.
    PERFORM fcat_9000 USING gt_output1 CHANGING gt_fcat_9000.     "add by handctq 20230714 修改数量字段为文本，便于控制

    PERFORM frm_exclude_tools.  "隐藏部分标准按钮 "Change by dtt_cong 20230221

    SET HANDLER:
        lcl_evt_9000=>handle_toolbar FOR go_alv_9000,
        lcl_evt_9000=>handle_hotspot_click FOR go_alv_9000,
        lcl_evt_9000=>handle_user_command FOR go_alv_9000.

    go_alv_9000->set_toolbar_interactive(  ).
    go_alv_9000->set_table_for_first_display(
        EXPORTING
          it_toolbar_excluding          = gt_tools
          is_layout = gs_layo_9000
        CHANGING
            it_outtab = gt_output1     "add by handctq 20230714 修改数量字段为文本，便于控制
            it_fieldcatalog = gt_fcat_9000
    ).
    MOVE-CORRESPONDING gt_output1 TO gt_output.     "add by handctq 20230714 修改数量字段为文本，便于控制
  ENDIF.
ENDFORM.


*构建ALV_9000的格式
FORM layo_9000 CHANGING cs_layo TYPE lvc_s_layo.
  cs_layo-no_rowmark = abap_true.
  cs_layo-cwidth_opt = abap_true.
* Begin of Addition-20251204-AEJP
* 整行颜色。C500 绿色。只有委外标识是 1 且 AEJP-SA 有号才赋值。
  cs_layo-info_fname = 'LINE_COLOR'.
* End of Addition-20251204-AEJP
ENDFORM.

FORM fcat_9000 USING itab TYPE STANDARD TABLE
            CHANGING ct_fcat TYPE lvc_t_fcat.

  PERFORM fcat_table USING itab
                  CHANGING ct_fcat.

* 不显示的栏位
  ct_fcat[ fieldname = 'DELKZ' ]-tech = abap_true.

  " add by alice ZMM012交货计划协议发布SRM 20230309 START
  ct_fcat[ fieldname = 'NO_SCHE']-tech = abap_true.
  " ADD BY HANDZY 20230612 START
*  ct_fcat[ fieldname = 'EBELN']-tech = abap_true.
*  ct_fcat[ fieldname = 'EBELP']-tech = abap_true.
  ct_fcat[ fieldname = 'DELB1']-tech = abap_true.
  ct_fcat[ fieldname = 'EBELN']-coltext = '计划协议' .
  ct_fcat[ fieldname = 'EBELP']-coltext = '行号' .
  " ADD BY HANDZY 20230612 END
  " add by alice ZMM012交货计划协议发布SRM 20230309 END

* 加链接
  ct_fcat[ fieldname = 'ZVERSION' ]-hotspot = abap_true.
* 更改栏位标题
  ct_fcat[ fieldname = 'DISPO' ]-coltext = '计划员'.
  ct_fcat[ fieldname = 'DSNAM' ]-coltext = '计划员描述'.
  ct_fcat[ fieldname = 'NAME1' ]-coltext = '供应商名称'.
  "marked by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----start
*  ct_fcat[ fieldname = 'MEINS' ]-coltext = '基本单位'.   "CHANGE BY ALICE 20231020  BUG修复
  "marked by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----end
  "add marked by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----start
  ct_fcat[ fieldname = 'MEINS' ]-coltext = '订单单位'.   "CHANGE BY ALICE 20231020  BUG修复
  "add by wxq 20231106  修改ALV上的单位取值逻辑及显示名称   -----end
*  ct_fcat[ fieldname = 'MEINS' ]-coltext = '订单单位'.    "ADD BY ALICE 20231020   bug修复
** add by alice 交货计划协议调整增加复选框20230220 end
  ct_fcat[ fieldname = 'C_BOX' ]-coltext = '选择'.
  ct_fcat[ fieldname = 'C_BOX']-edit = 'X'.
  ct_fcat[ fieldname = 'C_BOX' ]-checkbox = 'X'.
** add by alice 交货计划协议调整增加复选框20230220 start

*------ADD BY RAIN 20230424 当前日期开始值为0的显示空值------BEGIN
*change by handctq 20230714 修改位文本格式 start
*  ct_fcat[ fieldname = 'AMG00' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG01' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG02' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG03' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG04' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG05' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG06' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG07' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG08' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG09' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG10' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG11' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG12' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG13' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG14' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG15' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG16' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG17' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG18' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG19' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG20' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG21' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG22' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG23' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG24' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG25' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG26' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG27' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG28' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG29' ]-no_zero = 'X'.
*  ct_fcat[ fieldname = 'AMG30' ]-no_zero = 'X'.
*change by handctq 20230714 修改位文本格式 end
*------ADD BY RAIN 20230424 当前日期开始值为0的显示空值------END
* 未来30天日期
  DATA(lv_date) = sy-datum.
  LOOP AT ct_fcat ASSIGNING FIELD-SYMBOL(<fs_fcat>)
    WHERE fieldname CP 'AMG*'.

* Begin of addtion-20250121-Kris
* 日期范围扩大到最大90天
    IF lv_date - sy-datum  > gv_maxdate - 1.
      <fs_fcat>-no_out = abap_true.
      CONTINUE.
    ENDIF.
* End of addtion-20250121-Kris

    WRITE lv_date TO <fs_fcat>-coltext.
    lv_date = lv_date + 1.
*    <fs_fcat>-no_zero = abap_true.       "comment by alice 20230307 ZMM012交货计划协议发布SRM
    <fs_fcat>-hotspot = abap_true.

  ENDLOOP.

* Begin of addtion-20250121-Kris
* 日期范围扩大到最大90天
  ct_fcat[ fieldname = 'MAXDATE' ]-no_out = abap_true.
* End of addtion-20250121-Kris

* 过去日期
  lv_date = sy-datum - 1.
  ASSIGN ct_fcat[ fieldname = 'BMG01' ] TO <fs_fcat>.
  WRITE lv_date TO <fs_fcat>-coltext.
  <fs_fcat>-coltext = |<= { <fs_fcat>-coltext }|.

** 过去14天日期
*  lv_date = sy-datum - 14.
*  LOOP AT ct_fcat ASSIGNING <fs_fcat>
*    WHERE fieldname CP 'BMG*'.
*    WRITE lv_date TO <fs_fcat>-coltext.
*    IF <fs_fcat>-fieldname = 'BMG14'.
*      <fs_fcat>-coltext = |<= { <fs_fcat>-coltext }|.
*    ENDIF.
*    lv_date = lv_date + 1.
*    <fs_fcat>-no_zero = abap_true.
*    <fs_fcat>-hotspot = abap_true.
*  ENDLOOP.

* Begin of Addition-20251204-AEJP
* 三列只在发送这一支显示。查询分支保持原来的栏位。
  ct_fcat[ fieldname = 'LINE_COLOR' ]-tech = abap_true.
  ct_fcat[ fieldname = 'LGORT' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZCFG_HIT' ]-tech = abap_true.
  ct_fcat[ fieldname = 'AEJP_FOUND' ]-tech = abap_true.
  ct_fcat[ fieldname = 'AEJP_BSART' ]-tech = abap_true.
  ct_fcat[ fieldname = 'AEJP_BUKRS' ]-tech = abap_true.
  ct_fcat[ fieldname = 'AEJP_LGORT' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_LIFNR' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_EBELN' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_EBELP' ]-tech = abap_true.
  ct_fcat[ fieldname = 'ZAEJP_WERKS' ]-tech = abap_true.
  IF p_pub = abap_true.
    ct_fcat[ fieldname = 'ZWWJGBS' ]-coltext = '委外标识'.
    ct_fcat[ fieldname = 'AEJP_EBELN' ]-coltext = 'AEJP-SA'.
    ct_fcat[ fieldname = 'AEJP_EBELP' ]-coltext = 'AEJP-SA行'.
  ELSE.
    ct_fcat[ fieldname = 'ZWWJGBS' ]-tech = abap_true.
    ct_fcat[ fieldname = 'AEJP_EBELN' ]-tech = abap_true.
    ct_fcat[ fieldname = 'AEJP_EBELP' ]-tech = abap_true.
  ENDIF.
* End of Addition-20251204-AEJP

ENDFORM.

FORM fcat_det USING itab TYPE STANDARD TABLE
            CHANGING ct_fcat TYPE lvc_t_fcat.

  PERFORM fcat_table USING itab
                  CHANGING ct_fcat.

* 更改栏位标题
  ct_fcat[ fieldname = 'DELNR' ]-coltext = '采购凭证号'.
  ct_fcat[ fieldname = 'DELPS' ]-coltext = '采购凭证行号'.
  ct_fcat[ fieldname = 'DELPS' ]-outputlen = '10'.
  ct_fcat[ fieldname = 'MNG01' ]-coltext = '数量'.
  "marked by wxq  20231108--------start
*  ct_fcat[ fieldname = 'MEINS' ]-coltext = '基本单位'.
  "marked by wxq  20231108--------end
  "add by wxq  20231108--------start
  ct_fcat[ fieldname = 'MEINS' ]-outputlen = '10'.
  "add by wxq  20231108--------end
ENDFORM.

FORM fcat_table USING itab TYPE STANDARD TABLE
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

ENDFORM.

FORM frm_to_srm.

  DATA: ls_return  TYPE zsrms_return,
        lt_dh_data TYPE zsrmtt_dh_data,
        lt_fixed   TYPE STANDARD TABLE OF eketkey.

  DATA lv_eindt TYPE datum.
* Begin of Addition-20251204-AEJP
  DATA lt_dh_send TYPE zsrmtt_dh_data.
* End of Addition-20251204-AEJP

* 已发布的版本不能重发
  IF gs_control-sent_ind = abap_true.
    cl_demo_output=>display_text(
      '版本已发布' ).
    EXIT.
  ENDIF.
* 准备发布数据
  " change by alice 交货计划协议调整增加复选框20230220  start
*  LOOP AT gt_mdps INTO DATA(ls_mdps)
*    WHERE delkz = 'LE'.
*    READ TABLE gt_ekko
*        INTO DATA(ls_ekko)
*        WITH TABLE KEY ebeln = ls_mdps-delnr.
*    CHECK sy-subrc = 0.
*    READ TABLE gt_eket INTO DATA(ls_eket)
*         WITH KEY ebeln = ls_mdps-delnr
*                  ebelp = ls_mdps-delps
*                  eindt = ls_mdps-dat00
*         BINARY SEARCH.
*    CHECK sy-subrc = 0.
*    DATA(lv_tabix_eket) = sy-tabix.
*    READ TABLE lt_dh_data ASSIGNING FIELD-SYMBOL(<fs_dh_data>)
*      WITH KEY ponum = ls_mdps-delnr
*               polinenum = ls_mdps-delps
*               needdate = ls_mdps-dat00
*      BINARY SEARCH
*               .
*    IF sy-subrc <> 0.
*      INSERT INITIAL LINE INTO lt_dh_data INDEX sy-tabix
*        ASSIGNING <fs_dh_data>.
*      <fs_dh_data>-ponum = ls_mdps-delnr.
*      <fs_dh_data>-polinenum = ls_mdps-delps.
*      <fs_dh_data>-needdate = ls_mdps-dat00.
*      <fs_dh_data>-suppliercode = |{ ls_ekko-lifnr ALPHA = OUT }|.
*      <fs_dh_data>-ordertypecode = ls_ekko-bsart.
*      <fs_dh_data>-versionnum = gs_control-zversion.
*      <fs_dh_data>-plannum = gs_control-zday.
*      <fs_dh_data>-releasedata = sy-datum.
*      <fs_dh_data>-companycode = ls_ekko-bukrs.
*      <fs_dh_data>-itemcode = |{ ls_mdps-matnr ALPHA = OUT }|.
*      <fs_dh_data>-needdate = ls_mdps-dat00.
*      <fs_dh_data>-mrpcplancode = p_dispo.
*      SELECT SINGLE dsnam
*        FROM t024d
*       WHERE dispo = @p_dispo
*         AND werks = @ls_mdps-werks
*        INTO @<fs_dh_data>-mrpcplanname.
*      <fs_dh_data>-invorganizationcode = ls_mdps-werks.
*      <fs_dh_data>-address = ls_mdps-lgort.
*      CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
*        EXPORTING
*          input          = ls_eket-meins
**         LANGUAGE       = SY-LANGU
*        IMPORTING
**         LONG_TEXT      =
*          output         = <fs_dh_data>-uomcode
**         SHORT_TEXT     =
*        EXCEPTIONS
*          unit_not_found = 1
*          OTHERS         = 2.
*      IF sy-subrc <> 0.
** Implement suitable error handling here
*      ENDIF.
*
*      " 基本单位
**      SELECT SINGLE lmein
**        FROM ekpo
**       WHERE ebeln = @ls_mdps-delnr
**         AND ebelp = @ls_mdps-delps
**        INTO @<fs_dh_data>-uomcode .
*    ENDIF.
*    " 汇总可交货数量
*    <fs_dh_data>-shipquantitybasic = <fs_dh_data>-shipquantitybasic
*                                   + ls_mdps-mng01.
*    IF ls_eket-umrez <> 0.
*      <fs_dh_data>-shipquantitypurchase = <fs_dh_data>-shipquantitypurchase
*                                        + ls_mdps-mng01 * ls_eket-umren / ls_eket-umrez.
*    ENDIF.
*    " 汇总需求数量
*    LOOP AT gt_eket INTO ls_eket
*       FROM lv_tabix_eket.
*      IF ls_eket-ebeln <> ls_mdps-delnr
*        OR ls_eket-ebelp <> ls_mdps-delps
*        OR ls_eket-eindt <> ls_mdps-dat00.
*        EXIT.
*      ENDIF.
*      <fs_dh_data>-needquantity = <fs_dh_data>-needquantity
*                                + ls_eket-menge.
*      <fs_dh_data>-receivedquantity = <fs_dh_data>-receivedquantity
*                                + ls_eket-wemng.
** 准备固定计划行
*      APPEND INITIAL LINE TO lt_fixed ASSIGNING FIELD-SYMBOL(<fs_fixed>).
*      <fs_fixed>-ebeln = ls_eket-ebeln.
*      <fs_fixed>-ebelp = ls_eket-ebelp.
*      <fs_fixed>-etenr = ls_eket-etenr.
*    ENDLOOP.
*  ENDLOOP.

* add by handctq 20230712 历史未交货计划取消后发布SRM  start
  SELECT
    werks,
    dsnam
    FROM t024d
    FOR ALL ENTRIES IN @gt_mdps
    WHERE dispo = @p_dispo
    AND werks = @gt_mdps-werks
    INTO TABLE @DATA(lt_t024d).
  SORT lt_t024d BY werks.

  SELECT
    zday,
    zversion,
    delnr,
    delps,
    lgort
    FROM zmmt_dh_detail
    INTO TABLE @DATA(lt_detail)
    FOR ALL ENTRIES IN @gt_logs_delete
    WHERE zday = @gt_logs_delete-zday
    AND zversion = @gt_logs_delete-zversion
    AND delnr = @gt_logs_delete-ebeln
    AND delps = @gt_logs_delete-delps.
  SORT lt_detail BY zday zversion delnr delps.
* add by handctq 20230712 历史未交货计划取消后发布SRM  end

  " change  by alice 交货计划协议调整增加复选框20230220  start

  LOOP AT  gt_output INTO DATA(ls_output) WHERE c_box = 'X'
                                            AND delkz = 'LE'
                                            AND dispo = p_dispo
                                            AND no_sche = ''.

    LOOP AT  gt_mdps INTO DATA(ls_mdps) WHERE werks = ls_output-werks
                                          AND matnr = ls_output-matnr
                                          AND lifnr = ls_output-lifnr
                                          AND delkz = ls_output-delkz
                                          AND delnr = ls_output-ebeln   " ADD BY HANDZY 20230614
                                          AND delps = ls_output-ebelp.    "ADD BY HANDZY 20230614
* Begin of addtion-20250121-Kris
* 日期范围扩大到最大90天
      IF ls_mdps-dat00 > ls_output-maxdate.
        CONTINUE.
      ENDIF.
*End of addtion-20250121-Kris

      READ TABLE gt_ekko
         INTO DATA(ls_ekko)
         WITH TABLE KEY ebeln = ls_mdps-delnr.
      CHECK sy-subrc = 0.
      READ TABLE gt_eket INTO DATA(ls_eket)
       WITH KEY ebeln = ls_mdps-delnr
                ebelp = ls_mdps-delps
                eindt = ls_mdps-dat00
       BINARY SEARCH.

      CHECK sy-subrc = 0.
      DATA(lv_tabix_eket) = sy-tabix.
      READ TABLE lt_dh_data ASSIGNING FIELD-SYMBOL(<fs_dh_data>)
        WITH KEY ponum = ls_mdps-delnr
                 polinenum = ls_mdps-delps
                 needdate = ls_mdps-dat00
*        BINARY SEARCH
                 .
      IF sy-subrc <> 0.
*      change by alice 20230221  增加复选框
*        INSERT INITIAL LINE INTO lt_dh_data INDEX sy-tabix
*          ASSIGNING <fs_dh_data>.  增加复选框
        APPEND INITIAL LINE TO lt_dh_data ASSIGNING <fs_dh_data>.
*      change  by alice 20230221

        <fs_dh_data>-ponum = ls_mdps-delnr.
        <fs_dh_data>-polinenum = ls_mdps-delps.
        <fs_dh_data>-needdate = ls_mdps-dat00.
        <fs_dh_data>-suppliercode = |{ ls_ekko-lifnr ALPHA = OUT }|.
        <fs_dh_data>-ordertypecode = ls_ekko-bsart.
        <fs_dh_data>-versionnum = gs_control-zversion.
        <fs_dh_data>-plannum = gs_control-zday.
        <fs_dh_data>-releasedata = sy-datum.
        <fs_dh_data>-companycode = ls_ekko-bukrs.
        <fs_dh_data>-itemcode = |{ ls_mdps-matnr ALPHA = OUT }|.
        <fs_dh_data>-needdate = ls_mdps-dat00.
        <fs_dh_data>-mrpcplancode = p_dispo.
        SELECT SINGLE dsnam
          FROM t024d
         WHERE dispo = @p_dispo
           AND werks = @ls_mdps-werks
          INTO @<fs_dh_data>-mrpcplanname.
        <fs_dh_data>-invorganizationcode = ls_mdps-werks.
        <fs_dh_data>-address = ls_mdps-lgort.
        CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
          EXPORTING
            input          = ls_eket-meins
*           LANGUAGE       = SY-LANGU
          IMPORTING
*           LONG_TEXT      =
            output         = <fs_dh_data>-uomcode
*           SHORT_TEXT     =
          EXCEPTIONS
            unit_not_found = 1
            OTHERS         = 2.
        IF sy-subrc <> 0.
* Implement suitable error handling here
        ENDIF.

        " 基本单位
*      SELECT SINGLE lmein
*        FROM ekpo
*       WHERE ebeln = @ls_mdps-delnr
*         AND ebelp = @ls_mdps-delps
*        INTO @<fs_dh_data>-uomcode .
      ENDIF.


      " 汇总可交货数量
      <fs_dh_data>-shipquantitybasic = <fs_dh_data>-shipquantitybasic
                                     + ls_mdps-mng01.
      IF ls_eket-umrez <> 0.
        <fs_dh_data>-shipquantitypurchase = <fs_dh_data>-shipquantitypurchase
                                          + ls_mdps-mng01 * ls_eket-umren / ls_eket-umrez.
      ENDIF.



*       "add by wxq 20231107---start
*       <fs_dh_data>-shipquantitybasic = <fs_dh_data>-shipquantitybasic
*                                     + ls_output-amg00.
*      IF ls_eket-umrez <> 0.
*        <fs_dh_data>-shipquantitypurchase = <fs_dh_data>-shipquantitypurchase
*                                          + ls_output-amg00 * ls_eket-umren / ls_eket-umrez.
*      ENDIF.
*
*       "add by wxq 20231107---end


      " 汇总需求数量
      LOOP AT gt_eket INTO ls_eket
         FROM lv_tabix_eket.
        IF ls_eket-ebeln <> ls_mdps-delnr
          OR ls_eket-ebelp <> ls_mdps-delps
          OR ls_eket-eindt <> ls_mdps-dat00
          OR lv_eindt = ls_mdps-dat00. "add by handctq 20231023 跳过重复日期
          EXIT.
        ENDIF.


        <fs_dh_data>-needquantity = <fs_dh_data>-needquantity
                                  + ls_eket-menge.
        <fs_dh_data>-receivedquantity = <fs_dh_data>-receivedquantity
                                  + ls_eket-wemng.


        "add by wxq 20231107---------start
*        <fs_dh_data>-needquantity = <fs_dh_data>-needquantity
*                                  + ls_eket-menge.
*        <fs_dh_data>-receivedquantity = <fs_dh_data>-receivedquantity
*                                  + ls_eket-wemng.
        "add by wxq 20231107---------end

* 准备固定计划行
        APPEND INITIAL LINE TO lt_fixed ASSIGNING FIELD-SYMBOL(<fs_fixed>).
        <fs_fixed>-ebeln = ls_eket-ebeln.
        <fs_fixed>-ebelp = ls_eket-ebelp.
        <fs_fixed>-etenr = ls_eket-etenr.
      ENDLOOP.
      lv_eindt = ls_mdps-dat00. "add by handctq 20231023 跳过重复日期
    ENDLOOP.
    CLEAR lv_eindt."add by handctq 20231023 跳过重复日期


* add by handctq 20230712 历史未交货计划取消后发布SRM  start
    LOOP AT gt_logs_delete INTO gwa_logs_delete WHERE ebeln = ls_output-ebeln
                                                  AND ebelp = ls_output-ebelp.
      "add by handctq 20231023 同一行重复发送 start
      READ TABLE lt_dh_data TRANSPORTING NO FIELDS WITH KEY needdate = gwa_logs_delete-eindt
                                                            ponum = gwa_logs_delete-ebeln
                                                            polinenum = gwa_logs_delete-ebelp.
      IF sy-subrc <> 0.
        "add by handctq 20231023 同一行重复发送 end
        APPEND INITIAL LINE TO lt_dh_data ASSIGNING <fs_dh_data>.
        <fs_dh_data>-ponum = gwa_logs_delete-ebeln.
        <fs_dh_data>-polinenum = gwa_logs_delete-ebelp.
        <fs_dh_data>-suppliercode = |{ gwa_logs_delete-lifnr ALPHA = OUT }|.
        <fs_dh_data>-needdate = gwa_logs_delete-eindt.
        <fs_dh_data>-ordertypecode = gwa_logs_delete-bsart.
        <fs_dh_data>-versionnum = gs_control-zversion.
        <fs_dh_data>-plannum = gs_control-zday.
        <fs_dh_data>-releasedata = sy-datum.
        <fs_dh_data>-companycode = gwa_logs_delete-bukrs.
        <fs_dh_data>-itemcode = |{ gwa_logs_delete-matnr ALPHA = OUT }|.
        <fs_dh_data>-mrpcplancode = p_dispo.
        IF gwa_logs_delete-eqflag = 'X'.                      "wemng和menge相等时
          <fs_dh_data>-needquantity = gwa_logs_delete-menge.
          <fs_dh_data>-receivedquantity = gwa_logs_delete-menge.
        ENDIF.
        READ TABLE lt_t024d INTO DATA(ls_t024d) WITH KEY werks = ls_output-werks BINARY SEARCH.
        IF sy-subrc = 0.
          <fs_dh_data>-mrpcplanname = ls_t024d-dsnam.
        ENDIF.
        <fs_dh_data>-invorganizationcode = gwa_logs_delete-werks.
        READ TABLE lt_detail INTO DATA(ls_detail) WITH KEY zday = gwa_logs_delete-zday
                                                           zversion = gwa_logs_delete-zversion
                                                           delnr = gwa_logs_delete-ebeln
                                                           delps = gwa_logs_delete-delps.
        IF sy-subrc = 0.
          <fs_dh_data>-address = ls_detail-lgort.
        ENDIF..
        <fs_dh_data>-uomcode = gwa_logs_delete-meins.
*      CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
*        EXPORTING
*          input          = gwa_logs_delete-meins
**         LANGUAGE       = SY-LANGU
*        IMPORTING
**         LONG_TEXT      =
*          output         = <fs_dh_data>-uomcode
**         SHORT_TEXT     =
*        EXCEPTIONS
*          unit_not_found = 1
*          OTHERS         = 2.
*      IF sy-subrc <> 0.
** Implement suitable error handling here
*      ENDIF.
      ENDIF.
    ENDLOOP.
* add by handctq 20230712 历史未交货计划取消后发布SRM  end

  ENDLOOP.

  LOOP AT  gt_output INTO ls_output WHERE  c_box = 'X' AND no_sche = 'X'.
    APPEND INITIAL LINE TO lt_dh_data ASSIGNING <fs_dh_data>.
    <fs_dh_data>-ponum = ls_output-ebeln.
    <fs_dh_data>-polinenum = ls_output-ebelp.
    <fs_dh_data>-suppliercode = |{ ls_output-lifnr ALPHA = OUT }|.

    <fs_dh_data>-versionnum = gs_control-zversion.
    <fs_dh_data>-plannum = gs_control-zday.
    <fs_dh_data>-releasedata = sy-datum.
    <fs_dh_data>-needdate = '99991231'.
    READ TABLE gt_ekpo INTO gwa_ekpo WITH KEY ebeln = ls_output-ebeln ebelp = ls_output-ebelp.
    IF sy-subrc = 0.
      <fs_dh_data>-companycode = gwa_ekpo-bukrs.
      <fs_dh_data>-ordertypecode = gwa_ekpo-bsart.
      <fs_dh_data>-itemcode = |{ gwa_ekpo-matnr ALPHA = OUT }|.
      <fs_dh_data>-invorganizationcode = gwa_ekpo-werks.
      <fs_dh_data>-address = gwa_ekpo-lgort.
      CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
        EXPORTING
          input          = gwa_ekpo-meins
*         LANGUAGE       = SY-LANGU
        IMPORTING
*         LONG_TEXT      =
          output         = <fs_dh_data>-uomcode
*         SHORT_TEXT     =
        EXCEPTIONS
          unit_not_found = 1
          OTHERS         = 2.
      IF sy-subrc <> 0.
* Implement suitable error handling here
      ENDIF.
    ENDIF.
    <fs_dh_data>-mrpcplancode = p_dispo.

    SELECT SINGLE dsnam
         FROM t024d
        WHERE dispo = @p_dispo
          AND werks = @ls_output-werks
         INTO @<fs_dh_data>-mrpcplanname.
  ENDLOOP.

  LOOP AT gt_logs_delete_eq INTO gwa_logs_delete_eq.
    DELETE lt_dh_data WHERE needquantity = gwa_logs_delete_eq-zmenge
                        AND receivedquantity = gwa_logs_delete_eq-zmenge
                        AND ponum = gwa_logs_delete_eq-ebeln
                        AND polinenum = gwa_logs_delete_eq-ebelp
                        AND needdate = gwa_logs_delete_eq-eindt.
  ENDLOOP.



  IF lt_dh_data IS INITIAL.
    cl_demo_output=>display_text(
      '没有要发布的计划' ).
    EXIT.
  ENDIF.

* Begin of Addition-20251204-AEJP
* 替换只改发出去的副本。写日志仍用原来的 lt_dh_data，库里的采购凭证还是当前 SA。
  lt_dh_send = lt_dh_data.
  PERFORM frm_aejp_payload CHANGING lt_dh_send.
* End of Addition-20251204-AEJP
  TRY.
* Begin of Addition-20251204-AEJP
*      DATA(lo_dh) = NEW zcl_srm_dh(
*        dh_data = lt_dh_data ).
      DATA(lo_dh) = NEW zcl_srm_dh(
        dh_data = lt_dh_send ).
* End of Addition-20251204-AEJP
      lo_dh->zif_srm_api~send_to_srm(
        IMPORTING
          e_return = ls_return ).
      lo_dh->zif_srm_api~close( ).
    CATCH zcx_srm_exception INTO DATA(lo_srm_exc).
      ls_return-mtype = 'E'.
      ls_return-message = lo_srm_exc->get_text( ).
  ENDTRY.
  IF ls_return-mtype = 'S'.
* 发送成功，写日志表
    PERFORM frm_logs TABLES lt_fixed USING lt_dh_data.
    gs_control-sent_ind = abap_true.
    cl_demo_output=>begin_section( '发送成功').
  ELSE.
    cl_demo_output=>begin_section( '发送失败').
  ENDIF.
  cl_demo_output=>write_text( ls_return-message ).
  cl_demo_output=>end_section( ).
  cl_demo_output=>display( ).

ENDFORM.

FORM frm_logs TABLES it_fixed STRUCTURE eketkey
               USING it_dh_data TYPE zsrmtt_dh_data.

  DATA: lt_dh_summary TYPE STANDARD TABLE OF zmmt_dh_summary.
  DATA: lt_dh_detail  TYPE STANDARD TABLE OF zmmt_dh_detail.
  DATA: lt_dh_logs    TYPE STANDARD TABLE OF zmmt_dh_logs.
  DATA: lv_zdate TYPE sy-datum.
  DATA: lv_ztime TYPE sy-uzeit.
  DATA: lv_new TYPE abap_bool.
  DATA lt_dh_logs_temp TYPE TABLE OF zmmt_dh_logs.
  DATA ls_dh_logs_temp TYPE zmmt_dh_logs.
* Begin of Addition-20251204-AEJP
  DATA ls_aejp_log TYPE ty_output.
* End of Addition-20251204-AEJP

  lv_zdate = sy-datum.
  lv_ztime = sy-uzeit.

* 准备汇总表数据
  LOOP AT gt_output INTO DATA(ls_output) WHERE c_box  = 'X'. " change by alice 20230221 增加复选框
    APPEND INITIAL LINE TO lt_dh_summary
      ASSIGNING FIELD-SYMBOL(<fs_summary>).
    <fs_summary> = CORRESPONDING #( ls_output ).
    <fs_summary>-mandt = sy-mandt.
    <fs_summary>-zdate = lv_zdate.
    <fs_summary>-ztime = lv_ztime.
* Begin of Addition-20251204-AEJP
* 汇总原来怎么汇总还怎么汇总，只多写这两个字段。没有对端值就空着。
    <fs_summary>-zaejp_lifnr = ls_output-zaejp_lifnr.
    <fs_summary>-zaejp_werks = ls_output-zaejp_werks.
* End of Addition-20251204-AEJP

    " add  by alice 20230221 增加复选框 start

    LOOP AT gt_mdps INTO DATA(ls_mdps) WHERE werks  = ls_output-werks
                                         AND matnr = ls_output-matnr
                                         AND lifnr = ls_output-lifnr
                                         AND delkz = ls_output-delkz
                                         AND delnr = ls_output-ebeln   " ADD BY HANDZY 20230614
                                         AND delps = ls_output-ebelp    "ADD BY HANDZY 20230614
                                          .
      APPEND INITIAL LINE TO lt_dh_detail
        ASSIGNING FIELD-SYMBOL(<fs_detail>).
      <fs_detail> = CORRESPONDING #( ls_mdps ).
      <fs_detail>-mandt = sy-mandt.
      <fs_detail>-zday = gs_control-zday.
      <fs_detail>-zversion = gs_control-zversion.
      <fs_detail>-zdate = lv_zdate.
      <fs_detail>-ztime = lv_ztime.
      <fs_detail>-dispo = p_dispo.
      READ TABLE gt_eket INTO DATA(ls_eket)
        WITH TABLE KEY ebeln = ls_mdps-delnr
                       ebelp = ls_mdps-delps
                       eindt = ls_mdps-dat00.
      IF sy-subrc = 0.
        <fs_detail>-meins = ls_eket-lmein.
      ENDIF.
* Begin of Addition-20251204-AEJP
      <fs_detail>-zaejp_lifnr = ls_output-zaejp_lifnr.
      <fs_detail>-zaejp_ebeln = ls_output-zaejp_ebeln.
      <fs_detail>-zaejp_ebelp = ls_output-zaejp_ebelp.
      <fs_detail>-zaejp_werks = ls_output-zaejp_werks.
* End of Addition-20251204-AEJP
    ENDLOOP.

    " add  by alice 20230221 增加复选框 end
  ENDLOOP.
* 准备明细表数据
  " change  by alice 20230221 增加复选框 start
*  LOOP AT gt_mdps INTO DATA(ls_mdps).
*    APPEND INITIAL LINE TO lt_dh_detail
*      ASSIGNING FIELD-SYMBOL(<fs_detail>).
*    <fs_detail> = CORRESPONDING #( ls_mdps ).
*    <fs_detail>-mandt = sy-mandt.
*    <fs_detail>-zday = gs_control-zday.
*    <fs_detail>-zversion = gs_control-zversion.
*    <fs_detail>-zdate = lv_zdate.
*    <fs_detail>-ztime = lv_ztime.
*    <fs_detail>-dispo = p_dispo.
*    READ TABLE gt_eket INTO DATA(ls_eket)
*      WITH TABLE KEY ebeln = ls_mdps-delnr
*                     ebelp = ls_mdps-delps
*                     eindt = ls_mdps-dat00.
*    IF sy-subrc = 0.
*      <fs_detail>-meins = ls_eket-lmein.
*    ENDIF.
*  ENDLOOP.
  " change by alice 20230221 增加复选框 start
* 准备日志表数据
  CLEAR lt_dh_logs_temp.
  LOOP AT it_dh_data INTO DATA(ls_dh_data).
    APPEND INITIAL LINE TO lt_dh_logs
      ASSIGNING FIELD-SYMBOL(<fs_log>).
    CLEAR lv_new.
    <fs_log>-mandt = sy-mandt.
    <fs_log>-zday = ls_dh_data-releasedata.
    <fs_log>-zversion = ls_dh_data-versionnum.
    <fs_log>-zdate = lv_zdate.
    <fs_log>-zmenge = ls_dh_data-needquantity.
    <fs_log>-zwemng = ls_dh_data-receivedquantity.
    <fs_log>-mng01  = ls_dh_data-shipquantitybasic.
    <fs_log>-zmng01 = ls_dh_data-shipquantitypurchase.
    <fs_log>-ztime = lv_ztime.
    <fs_log>-ebeln = |{ ls_dh_data-ponum ALPHA = IN }|.
    <fs_log>-ebelp = ls_dh_data-polinenum.
    <fs_log>-eindt = ls_dh_data-needdate.
    <fs_log>-bsart = ls_dh_data-ordertypecode.
    <fs_log>-lifnr = |{ ls_dh_data-suppliercode ALPHA = IN }|.
    <fs_log>-bukrs = ls_dh_data-companycode.
    <fs_log>-matnr = ls_dh_data-itemcode.
    <fs_log>-werks = ls_dh_data-invorganizationcode.
    <fs_log>-meins  = ls_dh_data-uomcode.
    <fs_log>-dispo = ls_dh_data-mrpcplancode.
    <fs_log>-dsnam = ls_dh_data-mrpcplanname.
* Begin of Addition-20251204-AEJP
* 日志原来的采购凭证仍取当前 SA。对应关系另外写到新字段，后面复制出来的计划行一并带上。
    READ TABLE gt_output INTO ls_aejp_log
      WITH KEY ebeln = <fs_log>-ebeln
               ebelp = <fs_log>-ebelp.
    IF sy-subrc = 0.
      <fs_log>-zaejp_lifnr = ls_aejp_log-zaejp_lifnr.
      <fs_log>-zaejp_ebeln = ls_aejp_log-zaejp_ebeln.
      <fs_log>-zaejp_ebelp = ls_aejp_log-zaejp_ebelp.
      <fs_log>-zaejp_werks = ls_aejp_log-zaejp_werks.
    ENDIF.
* End of Addition-20251204-AEJP
* add by handctq 20230712 历史未交货计划取消后发布SRM  start
    LOOP AT gt_eket INTO ls_eket WHERE ebeln = |{ ls_dh_data-ponum ALPHA = IN }|
                                   AND ebelp = ls_dh_data-polinenum
                                   AND eindt = ls_dh_data-needdate.
      IF lv_new = ''.
        <fs_log>-etenr = ls_eket-etenr.
        <fs_log>-zmenge = ls_eket-menge.
        <fs_log>-zwemng = ls_eket-wemng.
        READ TABLE gt_mdps INTO ls_mdps WITH KEY delnr = |{ ls_dh_data-ponum ALPHA = IN }|
                                                 delps = ls_dh_data-polinenum
                                                 delet = <fs_log>-etenr.
        IF sy-subrc = 0.
          <fs_log>-mng01  = ls_mdps-mng01.
          <fs_log>-zmng01 = ls_mdps-mng01 * ls_eket-umren / ls_eket-umrez.
        ENDIF.
      ELSE.
        CLEAR ls_dh_logs_temp.
        MOVE-CORRESPONDING <fs_log> TO ls_dh_logs_temp.
        ls_dh_logs_temp-etenr = ls_eket-etenr.
        ls_dh_logs_temp-zmenge = ls_eket-menge.
        ls_dh_logs_temp-zwemng = ls_eket-wemng.
        READ TABLE gt_mdps INTO ls_mdps WITH KEY delnr = |{ ls_dh_data-ponum ALPHA = IN }|
                                                 delps = ls_dh_data-polinenum
                                                 delet = ls_dh_logs_temp-etenr.
        IF sy-subrc = 0.
          ls_dh_logs_temp-mng01  = ls_mdps-mng01.
          ls_dh_logs_temp-zmng01 = ls_mdps-mng01 * ls_eket-umren / ls_eket-umrez.
        ENDIF.
        APPEND ls_dh_logs_temp TO lt_dh_logs_temp.
      ENDIF.
      lv_new = 'X'.
    ENDLOOP.
    IF sy-subrc <> 0.
      LOOP AT gt_logs_delete INTO gwa_logs_delete WHERE ebeln = |{ ls_dh_data-ponum ALPHA = IN }|
                                                  AND  ebelp = ls_dh_data-polinenum
                                                  AND  eindt = ls_dh_data-needdate.
        IF lv_new = ''.
          <fs_log>-etenr = gwa_logs_delete-etenr.
        ELSE.
          CLEAR ls_dh_logs_temp.
          MOVE-CORRESPONDING <fs_log> TO ls_dh_logs_temp.
          ls_dh_logs_temp-etenr = gwa_logs_delete-etenr.
          APPEND ls_dh_logs_temp TO lt_dh_logs_temp.
        ENDIF.

        lv_new = 'X'.
      ENDLOOP.

    ENDIF.
* add by handctq 20230712 历史未交货计划取消后发布SRM  end
  ENDLOOP.
  APPEND LINES OF lt_dh_logs_temp TO lt_dh_logs.
* 更新数据库表
  MODIFY zmmt_dh_summary FROM TABLE lt_dh_summary.
  MODIFY zmmt_dh_detail FROM TABLE lt_dh_detail.
  MODIFY zmmt_dh_logs FROM TABLE lt_dh_logs.
* 设置计划行为固定的
  LOOP AT it_fixed INTO DATA(ls_fixed).
    UPDATE eket SET fixkz = 'X'
      WHERE ebeln = ls_fixed-ebeln
        AND ebelp = ls_fixed-ebelp
        AND etenr = ls_fixed-etenr.
  ENDLOOP.
  COMMIT WORK.

ENDFORM.

FORM frm_click USING i_row TYPE lvc_s_row i_col TYPE lvc_s_col.

  READ TABLE gt_output INDEX i_row-index INTO DATA(ls_output).
  CASE i_col-fieldname.
    WHEN 'LIFNR'.
*    WHEN 'ZVERSION'.     " ADD BY HANDZY 20230612
      PERFORM frm_detail USING ls_output.
  ENDCASE.
* 点击任一数量栏位
  DATA: lv_date   TYPE sy-datum,
        lv_date_c TYPE char10.
  IF i_col-fieldname CP 'BMG*' OR
     i_col-fieldname CP 'AMG*'.
    TRY.
        lv_date_c = gt_fcat_9000[ fieldname = i_col-fieldname ]-coltext.
        CALL FUNCTION 'CONVERT_DATE_TO_INTERNAL'
          EXPORTING
            date_external            = lv_date_c
*           ACCEPT_INITIAL_DATE      =
          IMPORTING
            date_internal            = lv_date
          EXCEPTIONS
            date_external_is_invalid = 1
            OTHERS                   = 2.
        IF sy-subrc <> 0.
* Implement suitable error handling here
        ENDIF.
      CATCH cx_sy_itab_line_not_found.
    ENDTRY.
    PERFORM frm_day_det USING lv_date ls_output.
  ENDIF.
ENDFORM.

FORM frm_day_det USING iv_date is_output TYPE ty_output.

  CLEAR gt_detail.
  IF p_pub = 'X'.
    " 发布新版本时取内表明细数据
    "marked by wxq  20231108--------start
*    LOOP AT gt_mdps INTO DATA(ls_mdps)
*      WHERE matnr = is_output-matnr
*        AND werks = is_output-werks
*        AND lifnr = is_output-lifnr
*        AND delkz = is_output-delkz
*        AND delnr = is_output-ebeln   " ADD BY HANDZY 20230614
*        AND delps = is_output-ebelp    "ADD BY HANDZY 20230614
*        AND dat00 = iv_date.
*      APPEND INITIAL LINE TO gt_detail
*        ASSIGNING FIELD-SYMBOL(<fs_det>).
*      <fs_det> = CORRESPONDING #( ls_mdps ).
*      READ TABLE gt_eket INTO DATA(ls_eket)
*        WITH TABLE KEY ebeln = ls_mdps-delnr
*                       ebelp = ls_mdps-delps
*                       eindt = ls_mdps-dat00.
*      IF sy-subrc = 0.
*        <fs_det>-meins = ls_eket-lmein.
*      ENDIF.
*    ENDLOOP.
    "marked by wxq  20231108--------end
    "add by wxq  20231108--------start
    SELECT eket~ebeln AS delnr,
          eket~ebelp AS delps,
          eket~etenr AS delet,
          eket~eindt AS dat00,
         ( eket~menge - eket~dabmg ) AS mng01
     FROM eket
    WHERE ebeln = @is_output-ebeln
      AND ebelp = @is_output-ebelp
      AND eindt = @iv_date
     INTO CORRESPONDING FIELDS OF TABLE @gt_detail.
*      and etenr = is_output-etenr.

    LOOP AT gt_detail ASSIGNING FIELD-SYMBOL(<fs_detail>).
      <fs_detail>-meins = is_output-meins.
    ENDLOOP.

    "add by wxq  20231108--------end

  ELSE.
    " 查询时取数据库明细数据
    SELECT *
      FROM zmmt_dh_detail
     WHERE dispo = @is_output-dispo
       AND zday = @is_output-zday
       AND zversion = @is_output-zversion
       AND matnr = @is_output-matnr
       AND werks = @is_output-werks
       AND lifnr = @is_output-lifnr
       AND delkz = @is_output-delkz
       AND delnr = @is_output-ebeln   " ADD BY HANDZY 20230614
       AND delps = @is_output-ebelp    "ADD BY HANDZY 20230614
       AND dat00 = @iv_date
      INTO CORRESPONDING FIELDS OF TABLE @gt_detail
      .
  ENDIF.
  CHECK gt_detail IS NOT INITIAL.

  PERFORM frm_popup.

ENDFORM.

FORM frm_detail USING is_output TYPE ty_output.

  CLEAR gt_detail.
  IF p_pub = 'X'.
    " 发布新版本时取内表明细数据
    LOOP AT gt_mdps INTO DATA(ls_mdps)
      WHERE matnr = is_output-matnr
        AND werks = is_output-werks
        AND lifnr = is_output-lifnr
        AND delkz = is_output-delkz
        AND delnr = is_output-ebeln   " ADD BY HANDZY 20230614
       AND delps = is_output-ebelp  .  "ADD BY HANDZY 20230614
      APPEND INITIAL LINE TO gt_detail
        ASSIGNING FIELD-SYMBOL(<fs_det>).
      <fs_det> = CORRESPONDING #( ls_mdps ).
      READ TABLE gt_eket INTO DATA(ls_eket)
        WITH TABLE KEY ebeln = ls_mdps-delnr
                       ebelp = ls_mdps-delps
                       eindt = ls_mdps-dat00.
      IF sy-subrc = 0.
        <fs_det>-meins = ls_eket-lmein.
      ENDIF.
    ENDLOOP.
  ELSE.
    " 查询时取数据库明细数据
    SELECT *
      FROM zmmt_dh_detail
     WHERE dispo = @is_output-dispo
       AND zday = @is_output-zday
       AND zversion = @is_output-zversion
       AND matnr = @is_output-matnr
       AND werks = @is_output-werks
       AND lifnr = @is_output-lifnr
       AND delkz = @is_output-delkz
       AND delnr = @is_output-ebeln   " ADD BY HANDZY 20230614
       AND delps = @is_output-ebelp    "ADD BY HANDZY 20230614
      INTO CORRESPONDING FIELDS OF TABLE @gt_detail
      .
  ENDIF.
  CHECK gt_detail IS NOT INITIAL.

*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 begin
  SORT gt_detail BY delnr.
  IF gt_detail IS NOT INITIAL.
    SELECT DISTINCT ebeln,frgke FROM ekko
      INTO TABLE @DATA(lt_frgke)
      FOR ALL ENTRIES IN @gt_detail
      WHERE ebeln = @gt_detail-delnr.
    SORT lt_frgke BY ebeln.
    IF sy-subrc = 0.
      LOOP AT lt_frgke INTO DATA(ls_frgke).
        IF ls_frgke-frgke <> 'G'.
          DELETE gt_detail WHERE delnr = ls_frgke-ebeln.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDIF.
*------ADD BY RAIN 20230424  排除掉未审批通过的SA数据 end

  PERFORM frm_popup.

ENDFORM.

FORM frm_popup.
  IF go_dialog IS INITIAL.
    CREATE OBJECT go_dialog
      EXPORTING
        top      = 50
        left     = 150
        lifetime = cntl_lifetime_dynpro
        caption  = '到货明细'(100)
        width    = 800
        height   = 200.

    CREATE OBJECT go_alv_det
      EXPORTING
        i_parent = go_dialog.

    gs_layo_det-col_opt = 'X'.

    PERFORM fcat_det USING gt_detail
                  CHANGING gt_fcat_det.

    SET HANDLER lcl_evt_9000=>handle_close FOR go_dialog.

    go_alv_det->set_table_for_first_display(
        EXPORTING
            is_layout = gs_layo_det
        CHANGING
            it_outtab = gt_detail
            it_fieldcatalog = gt_fcat_det
    ).

  ELSE.
    CALL METHOD go_dialog->set_visible
      EXPORTING
        visible = 'X'.
    CALL METHOD go_alv_det->refresh_table_display.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Module PBO_9000 OUTPUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
MODULE pbo_9000 OUTPUT.
  SET PF-STATUS '9000'.
  PERFORM alv_9000.
ENDMODULE.

MODULE pai_9000 INPUT.
  gv_ok = ok_code.
  CLEAR ok_code.
  CASE gv_ok.
    WHEN 'BACK' OR 'EXIT' OR 'CANCEL'.
      SET SCREEN 0.
      LEAVE SCREEN.
  ENDCASE.
ENDMODULE.
*&---------------------------------------------------------------------*
*& Form frm_select_all
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_select_all .

* Begin of Addition-20250219-Kris
* 当前屏幕全选
  DATA:lt_filter TYPE lvc_t_fidx.
  CALL METHOD go_alv_9000->get_filtered_entries
    IMPORTING
      et_filtered_entries = lt_filter.
* End of Addition-20250219-Kris

  LOOP AT  gt_output1 ASSIGNING FIELD-SYMBOL(<fs>).
* Begin of Addition-20250219-Kris
* 当前屏幕全选
    READ TABLE lt_filter INTO DATA(ls_filter)
                         WITH KEY table_line = sy-tabix.
    IF sy-subrc <> 0.
      <fs>-c_box  = 'X' .
    ENDIF.
* End of Addition-20250219-Kris
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_deselect_all
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_deselect_all .
  LOOP AT gt_output1 ASSIGNING FIELD-SYMBOL(<fs_out>) .
    <fs_out>-c_box  = ''.
  ENDLOOP.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_check
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_check .

  DATA : lt_output TYPE STANDARD TABLE OF ty_output.
  DATA : lv_ww1    TYPE char1,
         lv_blank  TYPE char1.
  CLEAR lt_output.

  MOVE-CORRESPONDING gt_output1 TO gt_output.
  LOOP AT  gt_output INTO DATA(ls_output) WHERE c_box  = 'X'.
    APPEND ls_output TO lt_output.
  ENDLOOP.

* Begin of Addition-20251204-AEJP
* 勾选行里委外标识 1 和空白不能一起发。
  CLEAR: lv_ww1, lv_blank.
  LOOP AT lt_output INTO ls_output.
    IF ls_output-zwwjgbs = '1'.
      lv_ww1 = 'X'.
    ELSE.
      lv_blank = 'X'.
    ENDIF.
  ENDLOOP.
  IF lv_ww1 = 'X' AND lv_blank = 'X'.
    MESSAGE '委外物料和非委外物料不能同时发送SRM，请分开选中' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE SCREEN.
  ENDIF.
* End of Addition-20251204-AEJP

  IF lt_output IS NOT INITIAL .
    SELECT a~ebeln,
           a~ebelp,
           a~matnr,
           a~werks,
           b~lifnr,
           b~frgke
   INTO TABLE @DATA(lt_ekpo)
   FROM ekpo AS a
   INNER JOIN eket AS c ON  a~ebeln = c~ebeln
                        AND a~ebelp = c~ebelp
   INNER JOIN ekko AS b ON a~ebeln = b~ebeln
   FOR ALL ENTRIES IN  @lt_output
   WHERE a~matnr = @lt_output-matnr
     AND a~werks = @lt_output-werks
     AND b~lifnr = @lt_output-lifnr
     AND a~bstyp = 'L'
     AND a~loekz = ''
     AND b~frgke <> 'G'.
  ENDIF.
  SORT lt_ekpo BY ebeln ebelp.
  DELETE ADJACENT DUPLICATES FROM lt_ekpo COMPARING ebeln ebelp.
  SORT lt_ekpo BY ebeln ebelp matnr werks lifnr.
  LOOP AT lt_output INTO ls_output .
    READ TABLE lt_ekpo INTO DATA(ls_ekpo) WITH KEY ebeln = ls_output-ebeln
                                                   ebelp = ls_output-ebelp
                                                   matnr = ls_output-matnr
                                                   werks = ls_output-werks
                                                   lifnr = ls_output-lifnr BINARY SEARCH .
    IF sy-subrc = 0.
      MESSAGE '发送SRM时报错,' && ls_ekpo-ebeln && '计划协议未批准' TYPE 'S' DISPLAY LIKE 'E'.
      LEAVE SCREEN.
    ENDIF.
  ENDLOOP.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_exclude_tools
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_exclude_tools .
  REFRESH gt_tools.

  APPEND cl_gui_alv_grid=>mc_fc_loc_append_row TO gt_tools.     "增行
  APPEND cl_gui_alv_grid=>mc_fc_loc_delete_row TO gt_tools.     "删行
  APPEND cl_gui_alv_grid=>mc_fc_loc_insert_row TO gt_tools.     "插行
  APPEND cl_gui_alv_grid=>mc_fc_loc_copy_row   TO gt_tools.     "复制行
  APPEND cl_gui_alv_grid=>mc_fc_loc_undo       TO gt_tools.     "撤销
ENDFORM.
*&---------------------------------------------------------------------*
*& Form replace_zero
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM replace_zero CHANGING ls_output1 TYPE ty_output1.
  DATA: lv_days_i   TYPE i,
        lv_num      TYPE num2,
        lv_days_num TYPE num02,
        lv_fdnam    TYPE fdnam.

  FIELD-SYMBOLS: <fs_mng> TYPE char30.

* Begin of update-20250121-Kris
* 日期范围扩大到最大90天
*      DO 31 TIMES.
  DO gv_maxdate TIMES.
* End of update-20250121-Kris
    lv_fdnam = |AMG{ lv_num }|.
    lv_num = lv_num + 1.
    ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_output1
      TO <fs_mng>.
    IF <fs_mng> IS ASSIGNED AND <fs_mng> = 0.
      CLEAR <fs_mng>.
      UNASSIGN <fs_mng>.
    ENDIF.

  ENDDO.

  READ TABLE gt_logs_delete INTO gwa_logs_delete WITH KEY ebeln = gs_output1-ebeln
                                                          ebelp = gs_output1-ebelp
                                                          BINARY SEARCH.
  IF sy-subrc = 0.

    lv_days_i = gwa_logs_delete-eindt - sy-datum.
    IF lv_days_i < 0.
      lv_days_i = 1.
      lv_fdnam = 'BMG'.
    ELSE.
      lv_fdnam = 'AMG'.
    ENDIF.
    lv_days_num = COND #(
        WHEN lv_days_i > 30 THEN '30'
        ELSE lv_days_i ).
    lv_fdnam = |{ lv_fdnam }{ lv_days_num }|.
    ASSIGN COMPONENT lv_fdnam OF STRUCTURE ls_output1
        TO <fs_mng>.
    IF <fs_mng> IS ASSIGNED AND <fs_mng> = 0.
      <fs_mng> = '0.000'.
      UNASSIGN <fs_mng>.
    ENDIF.

  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_check_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_check_data .

  SELECT 'I' AS sigh, 'EQ' AS option , werks AS low  INTO TABLE @lr_werks FROM t001w WHERE werks IN @s_werks.
  LOOP AT lr_werks .
    AUTHORITY-CHECK OBJECT 'M_LPET_WRK'
                      ID 'WERKS' FIELD lr_werks-low.
    IF  sy-subrc <> 0.
      DELETE lr_werks.
    ENDIF.
  ENDLOOP.

  IF lr_werks[] IS INITIAL .
    MESSAGE '工厂无权限' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING AND RETURN TO SCREEN 0.
  ENDIF.
ENDFORM.

* Begin of Addition-20251204-AEJP
*&---------------------------------------------------------------------*
*& Form frm_aejp_prepare
*&---------------------------------------------------------------------*
*& 发送分支取数完成以后调用。
*& 库存地点用最后的 ALV 内表筛，不改原来的 SELECT。
*& 三列和涂绿在这里算。配置命中单独记在 zcfg_hit，点发送时才换报文。
*&---------------------------------------------------------------------*
FORM frm_aejp_prepare.

  DATA: lv_bukrs     TYPE ekko-bukrs,
        lv_bsart     TYPE ekko-bsart,
        lv_matnr     TYPE matnr,
        lv_plm_matnr TYPE matnr,
        lv_best_date TYPE zmmt0010-zcsrq,
        lv_best_time TYPE zmmt0010-zcssj,
        lv_ekko_ok   TYPE char1,
        lv_ekpo_ok   TYPE char1,
        lv_text      TYPE char40,
        lv_v1        TYPE string,
        lv_v2        TYPE string,
        lv_v3        TYPE string,
        lv_v4        TYPE string,
        lv_lifnr_ext TYPE string,
        lv_cfg_ext   TYPE string,
        lv_src_ebeln TYPE ebeln,
        lv_src_ebelp TYPE ebelp,
        lv_ly_ebeln  TYPE ebeln,
        lv_ly_ebelp  TYPE ebelp.

  DATA: lr_matnr     TYPE RANGE OF matnr,
        lr_sapno     TYPE RANGE OF zmmt_trade_auto-zsapno,
        lt_lgort     TYPE STANDARD TABLE OF ty_lgort,
        ls_lgort     TYPE ty_lgort,
        lt_cfg       TYPE STANDARD TABLE OF ty_cfg,
        ls_cfg       TYPE ty_cfg,
        lt_plm       TYPE STANDARD TABLE OF ty_plm,
        ls_plm       TYPE ty_plm,
        lt_trade     TYPE STANDARD TABLE OF ty_trade,
        ls_trade     TYPE ty_trade,
        lt_aejp_ek   TYPE STANDARD TABLE OF ty_aejp_ek,
        lt_aejp_key  TYPE STANDARD TABLE OF ty_aejp_key,
        lt_aejp_doc  TYPE STANDARD TABLE OF ty_aejp_key,
        ls_key       TYPE ty_aejp_key,
        ls_out       TYPE ty_output,
        ls_ekko      TYPE ty_ekko,
        ls_po        TYPE ty_ekpo,
        ls_ae_ek     TYPE ty_aejp_ek.

  FIELD-SYMBOLS: <fs_lg>  LIKE LINE OF gt_output,
                 <fs_out> LIKE LINE OF gt_output.

  IF s_lgort[] IS NOT INITIAL AND gt_output IS NOT INITIAL.
    SELECT ebeln, ebelp, lgort
      FROM ekpo
      FOR ALL ENTRIES IN @gt_output
      WHERE ebeln = @gt_output-ebeln
        AND ebelp = @gt_output-ebelp
      INTO CORRESPONDING FIELDS OF TABLE @lt_lgort.
    SORT lt_lgort BY ebeln ebelp.
    LOOP AT gt_output ASSIGNING <fs_lg>.
      READ TABLE lt_lgort INTO ls_lgort
        WITH KEY ebeln = <fs_lg>-ebeln
                 ebelp = <fs_lg>-ebelp
        BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_lg>-lgort = ls_lgort-lgort.
      ELSE.
        CLEAR <fs_lg>-lgort.
      ENDIF.
      IF <fs_lg>-lgort NOT IN s_lgort.
        DELETE gt_output.
      ENDIF.
    ENDLOOP.
    IF gt_output IS INITIAL.
      MESSAGE ID 'ZMM'
        TYPE 'S'
        NUMBER '000'
        DISPLAY LIKE 'E'.
      STOP.
    ENDIF.
  ENDIF.

  CHECK gt_output IS NOT INITIAL.

* 配置对上才走新发送。涂绿不看这张表。
* 配置对上才走新发送。涂绿不看这张表。
* 选择屏幕工厂不填时，配置全部读出。
  IF s_werks[] IS INITIAL.
    SELECT bukrs, value1, value2, value3, value4
      FROM zcnmmcp01
      WHERE sele_func = 'ZMM0720'
        AND sele_key  = 'WERKS'
        AND rec_no    = '1'
      INTO CORRESPONDING FIELDS OF TABLE @lt_cfg.
  ELSE.
*  SELECT bukrs, value1, value2, value3
  SELECT bukrs, value1, value2, value3, value4
    FROM zcnmmcp01
*    WHERE sele_func = 'ZMM0720'
    WHERE bukrs IN @s_werks
      AND sele_func = 'ZMM0720'
      AND sele_key  = 'WERKS'
*      AND rec_no    = '00000001'
      AND rec_no    = '1'
    INTO CORRESPONDING FIELDS OF TABLE @lt_cfg.
  ENDIF.

  LOOP AT gt_output INTO ls_out.
    APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_out-matnr ) TO lr_matnr.
    CLEAR lv_text.
    lv_text = |{ ls_out-matnr ALPHA = OUT }|.
    CONDENSE lv_text NO-GAPS.
    IF lv_text IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = lv_text ) TO lr_matnr.
    ENDIF.
    APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_out-ebeln ) TO lr_sapno.
    CLEAR lv_text.
    lv_text = |{ ls_out-ebeln ALPHA = OUT }|.
    CONDENSE lv_text NO-GAPS.
    IF lv_text IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = lv_text ) TO lr_sapno.
    ENDIF.
  ENDLOOP.
  SORT lr_matnr BY low.
  DELETE ADJACENT DUPLICATES FROM lr_matnr COMPARING low.
  SORT lr_sapno BY low.
  DELETE ADJACENT DUPLICATES FROM lr_sapno COMPARING low.

  SELECT matnr, zwwjgbs, zcsrq, zcssj
    FROM zmmt0010
    WHERE matnr IN @lr_matnr
      AND ( zprocess = '0' OR zprocess = '1' )
    INTO CORRESPONDING FIELDS OF TABLE @lt_plm.

  SELECT zsapno, zsap_line, zsapno_ly, zsap_line_ly, zcsrq, zcssj
    FROM zmmt_trade_auto
    WHERE zzcj    = 'B01'
      AND zstep   = '1'
    AND zsxbj   = ' '
      AND zstaus  = 'S'
    AND zsapno IN @lr_sapno
    INTO CORRESPONDING FIELDS OF TABLE @lt_trade.

  LOOP AT lt_trade INTO ls_trade.
    PERFORM frm_aejp_to_ebeln USING ls_trade-zsapno CHANGING lv_src_ebeln.
    PERFORM frm_aejp_to_ebelp USING ls_trade-zsap_line CHANGING lv_src_ebelp.
    PERFORM frm_aejp_to_ebeln USING ls_trade-zsapno_ly CHANGING lv_ly_ebeln.
    PERFORM frm_aejp_to_ebelp USING ls_trade-zsap_line_ly CHANGING lv_ly_ebelp.
    CHECK lv_src_ebeln IS NOT INITIAL.
    CLEAR ls_key.
    ls_key-src_ebeln = lv_src_ebeln.
    ls_key-src_ebelp = lv_src_ebelp.
    ls_key-ebeln = lv_ly_ebeln.
    ls_key-ebelp = lv_ly_ebelp.
    ls_key-zcsrq = ls_trade-zcsrq.
    ls_key-zcssj = ls_trade-zcssj.
    APPEND ls_key TO lt_aejp_key.
  ENDLOOP.
  SORT lt_aejp_key BY src_ebeln src_ebelp zcsrq DESCENDING zcssj DESCENDING.

  LOOP AT lt_aejp_key INTO ls_key WHERE ebeln IS NOT INITIAL.
    APPEND ls_key TO lt_aejp_doc.
  ENDLOOP.
  SORT lt_aejp_doc BY ebeln ebelp.
  DELETE ADJACENT DUPLICATES FROM lt_aejp_doc COMPARING ebeln ebelp.

  IF lt_aejp_doc IS NOT INITIAL.
    SELECT a~ebeln, a~ebelp, b~lifnr, b~bsart, b~bukrs, a~werks, a~lgort
      FROM ekpo AS a
      INNER JOIN ekko AS b
        ON a~ebeln = b~ebeln
      FOR ALL ENTRIES IN @lt_aejp_doc
      WHERE a~ebeln = @lt_aejp_doc-ebeln
        AND a~ebelp = @lt_aejp_doc-ebelp
      INTO CORRESPONDING FIELDS OF TABLE @lt_aejp_ek.
    SORT lt_aejp_ek BY ebeln ebelp.
  ENDIF.

  LOOP AT gt_output ASSIGNING <fs_out>.
    CLEAR: lv_best_date, lv_best_time, <fs_out>-zwwjgbs.
    PERFORM frm_aejp_to_matnr USING <fs_out>-matnr CHANGING lv_matnr.
    LOOP AT lt_plm INTO ls_plm.
      PERFORM frm_aejp_to_matnr USING ls_plm-matnr CHANGING lv_plm_matnr.
      CHECK lv_plm_matnr = lv_matnr.
      IF ls_plm-zcsrq > lv_best_date
        OR ( ls_plm-zcsrq = lv_best_date AND ls_plm-zcssj >= lv_best_time ).
        lv_best_date = ls_plm-zcsrq.
        lv_best_time = ls_plm-zcssj.
        <fs_out>-zwwjgbs = ls_plm-zwwjgbs.
      ENDIF.
    ENDLOOP.

    READ TABLE lt_aejp_key INTO ls_key
      WITH KEY src_ebeln = <fs_out>-ebeln
               src_ebelp = <fs_out>-ebelp.
    IF sy-subrc = 0.
      <fs_out>-aejp_ebeln = ls_key-ebeln.
      <fs_out>-aejp_ebelp = ls_key-ebelp.
    ENDIF.

    IF <fs_out>-zwwjgbs = '1' AND <fs_out>-aejp_ebeln IS NOT INITIAL.
      <fs_out>-line_color = 'C500'.
    ENDIF.

    CLEAR: lv_bukrs, lv_bsart, <fs_out>-zcfg_hit, <fs_out>-aejp_found.
    READ TABLE gt_ekko INTO ls_ekko
      WITH TABLE KEY ebeln = <fs_out>-ebeln.
    IF sy-subrc = 0.
      lv_bukrs = ls_ekko-bukrs.
      lv_bsart = ls_ekko-bsart.
    ELSE.
      READ TABLE gt_ekpo INTO ls_po
        WITH KEY ebeln = <fs_out>-ebeln
                 ebelp = <fs_out>-ebelp.
      IF sy-subrc = 0.
        lv_bukrs = ls_po-bukrs.
        lv_bsart = ls_po-bsart.
      ENDIF.
    ENDIF.

    LOOP AT lt_cfg INTO ls_cfg WHERE bukrs = lv_bukrs.
      lv_v1 = CONV string( ls_cfg-value1 ).
      lv_v2 = CONV string( ls_cfg-value2 ).
      lv_v3 = CONV string( ls_cfg-value3 ).
      lv_v4 = CONV string( ls_cfg-value4 ).
      CONDENSE lv_v1 NO-GAPS.
      CONDENSE lv_v2 NO-GAPS.
      CONDENSE lv_v3 NO-GAPS.
      CONDENSE lv_v4 NO-GAPS.
* 供应商：配置 VALUE4 和协议供应商都转外部号再比，内外码都能对上。
      lv_lifnr_ext = |{ <fs_out>-lifnr ALPHA = OUT }|.
      CONDENSE lv_lifnr_ext NO-GAPS.
      lv_cfg_ext = |{ lv_v4 ALPHA = OUT }|.
      CONDENSE lv_cfg_ext NO-GAPS.
*      IF lv_v1 = <fs_out>-werks
*        AND lv_v2 = lv_bsart
*        AND lv_v3 = '1'.
      IF lv_v1 = <fs_out>-werks
        AND lv_v2 = lv_bsart
        AND lv_v3 = '1'
        AND lv_cfg_ext IS NOT INITIAL
        AND lv_cfg_ext = lv_lifnr_ext.
        <fs_out>-zcfg_hit = 'X'.
        EXIT.
      ENDIF.
    ENDLOOP.

    CHECK <fs_out>-zcfg_hit = 'X'.
    CHECK <fs_out>-aejp_ebeln IS NOT INITIAL.
    <fs_out>-zaejp_ebeln = <fs_out>-aejp_ebeln.
    <fs_out>-zaejp_ebelp = <fs_out>-aejp_ebelp.
    CLEAR: lv_ekko_ok, lv_ekpo_ok.
    READ TABLE lt_aejp_ek INTO ls_ae_ek
      WITH KEY ebeln = <fs_out>-aejp_ebeln
               ebelp = <fs_out>-aejp_ebelp
      BINARY SEARCH.
    IF sy-subrc = 0.
      lv_ekko_ok = 'X'.
      lv_ekpo_ok = 'X'.
      <fs_out>-zaejp_lifnr = ls_ae_ek-lifnr.
      <fs_out>-aejp_bsart = ls_ae_ek-bsart.
      <fs_out>-aejp_bukrs = ls_ae_ek-bukrs.
      <fs_out>-zaejp_werks = ls_ae_ek-werks.
      <fs_out>-aejp_lgort = ls_ae_ek-lgort.
    ENDIF.
    IF lv_ekko_ok = 'X' AND lv_ekpo_ok = 'X'
      AND <fs_out>-zaejp_lifnr IS NOT INITIAL
      AND <fs_out>-zaejp_werks IS NOT INITIAL.
      <fs_out>-aejp_found = 'X'.
    ENDIF.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_payload
*&---------------------------------------------------------------------*
*& 只改发送副本里的 7 个字段。画面和写表用的内表不动。
*& 同一张 ALV 行带出的计划行、历史取消行，一起换。
*& 配置命中但没有对端凭证时，这一行仍按原报文发送。
*&---------------------------------------------------------------------*
FORM frm_aejp_payload CHANGING ct_dh_data TYPE zsrmtt_dh_data.

  DATA ls_output TYPE ty_output.
  FIELD-SYMBOLS <fs_dh> LIKE LINE OF ct_dh_data.

  LOOP AT ct_dh_data ASSIGNING <fs_dh>.
    READ TABLE gt_output INTO ls_output
      WITH KEY ebeln      = <fs_dh>-ponum
               ebelp      = <fs_dh>-polinenum
               zcfg_hit   = 'X'
               aejp_found = 'X'.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.
    <fs_dh>-ponum = ls_output-zaejp_ebeln.
    <fs_dh>-polinenum = ls_output-zaejp_ebelp.
    <fs_dh>-suppliercode = |{ ls_output-zaejp_lifnr ALPHA = OUT }|.
    <fs_dh>-ordertypecode = ls_output-aejp_bsart.
    <fs_dh>-companycode = ls_output-aejp_bukrs.
    <fs_dh>-invorganizationcode = ls_output-zaejp_werks.
    <fs_dh>-address = ls_output-aejp_lgort.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_aejp_to_ebeln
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
