*&---------------------------------------------------------------------*
*& 包含               ZMM_STOCK_PLAN_TOP
*&---------------------------------------------------------------------*
REPORT zmm_stock_plan MESSAGE-ID zmm.

* Begin of Addition-20251204-AEJP
*TABLES: zmmt_bh_sum,ekko.
TABLES: zmmt_bh_sum, ekko, ekpo.
* End of Addition-20251204-AEJP

* 版本号控制
DATA: BEGIN OF gs_control,
        zweek    TYPE scal-week,
        zversion TYPE zmmt_bh_sum-zversion,
        new_ver  TYPE zmmt_bh_sum-zversion,
* 26周日期范围
        r_erdat  TYPE RANGE OF eket-eindt,
        sent_ind TYPE boolean,     " 已发送标识  " add by alice 20240116
      END OF gs_control.

* Begin of Addition-20251204-AEJP
TYPES: BEGIN OF ty_src,
         src_kind TYPE char2,
         ebeln    TYPE ebeln,
         ebelp    TYPE ebelp,
         etenr    TYPE eket-etenr,
         matnr    TYPE matnr,
         werks    TYPE werks_d,
         lifnr    TYPE lifnr,
       END OF ty_src.

TYPES: BEGIN OF ty_grp,
         matnr       TYPE matnr,
         lifnr       TYPE lifnr,
         werks       TYPE werks_d,
         zjp_ebeln   TYPE ebeln,
         zjp_ebelp   TYPE ebelp,
         zjp_bsart   TYPE bsart,
         zae_ebeln   TYPE ebeln,
         zae_ebelp   TYPE ebelp,
         zaejp_lifnr TYPE lifnr,
         zaejp_werks TYPE werks_d,
         zwwjgbs     TYPE zmmt0010-zwwjgbs,
         zcfg_hit    TYPE char1,
         zaejp_ok    TYPE char1,
         zlgort      TYPE ekpo-lgort,
         bukrs       TYPE bukrs,
       END OF ty_grp.

TYPES: BEGIN OF ty_ekko_ae,
         ebeln TYPE ebeln,
         lifnr TYPE lifnr,
         bsart TYPE bsart,
         bukrs TYPE bukrs,
       END OF ty_ekko_ae.

TYPES: BEGIN OF ty_ekpo_ae,
         ebeln TYPE ebeln,
         ebelp TYPE ebelp,
         werks TYPE werks_d,
         lgort TYPE lgort_d,
       END OF ty_ekpo_ae.

TYPES: BEGIN OF ty_aejp_ek,
         ebeln TYPE ebeln,
         ebelp TYPE ebelp,
         lifnr TYPE lifnr,
         bsart TYPE bsart,
         bukrs TYPE bukrs,
         werks TYPE werks_d,
         lgort TYPE lgort_d,
       END OF ty_aejp_ek.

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

TYPES: BEGIN OF ty_lgort_src,
         src_kind TYPE char2,
         ebeln    TYPE ebeln,
         ebelp    TYPE ebelp,
         lgort    TYPE ekpo-lgort,
       END OF ty_lgort_src.

TYPES: BEGIN OF ty_eban_lg,
         banfn TYPE eban-banfn,
         bnfpo TYPE eban-bnfpo,
         lgort TYPE eban-lgort,
       END OF ty_eban_lg.

TYPES: BEGIN OF ty_detail_ae.
         INCLUDE TYPE zmmt_bh_detail.
TYPES:   zjp_ebeln   TYPE ebeln,
         zjp_ebelp   TYPE ebelp,
         zae_ebeln   TYPE ebeln,
         zae_ebelp   TYPE ebelp,
         zwwjgbs     TYPE zmmt0010-zwwjgbs,
         zcfg_hit    TYPE char1,
         zaejp_ok    TYPE char1,
         zlgort      TYPE ekpo-lgort,
       END OF ty_detail_ae.
* End of Addition-20251204-AEJP

TYPES: BEGIN OF ty_display,
         c_box     TYPE char1,        " add by alice 20240115
         dispo     TYPE marc-dispo,   "计划员
         dsnam     TYPE t024d-dsnam,
         werks     TYPE eban-werks,   "计划工厂
         matnr     TYPE mara-matnr,   "物料
         maktx     TYPE makt-maktx,   "物料描述
         lifnr     TYPE lfa1-lifnr,   "供应商
         name1     TYPE adrc-name1,   "供应商描述
         ztype     TYPE text10,       "物料类型
         sobsl     TYPE marc-sobsl,   "特殊采购类型
         dismm     TYPE marc-dismm,   "MRP类型
         meins     TYPE eban-meins,
         zweek     TYPE scal-week,
         zversion  TYPE bilapver,
         sort1     TYPE i,
         w1        TYPE zmmt_bh_sum-w1,
         w2        TYPE zmmt_bh_sum-w2,
         w3        TYPE zmmt_bh_sum-w3,
         w4        TYPE zmmt_bh_sum-w4,
         w5        TYPE zmmt_bh_sum-w5,
         w6        TYPE zmmt_bh_sum-w6,
         w7        TYPE zmmt_bh_sum-w7,
         w8        TYPE zmmt_bh_sum-w8,
         w9        TYPE zmmt_bh_sum-w9,
         w10       TYPE zmmt_bh_sum-w10,
         w11       TYPE zmmt_bh_sum-w11,
         w12       TYPE zmmt_bh_sum-w12,
         w13       TYPE zmmt_bh_sum-w13,
         w14       TYPE zmmt_bh_sum-w14,
         w15       TYPE zmmt_bh_sum-w15,
         w16       TYPE zmmt_bh_sum-w16,
         w17       TYPE zmmt_bh_sum-w17,
         w18       TYPE zmmt_bh_sum-w18,
         w19       TYPE zmmt_bh_sum-w19,
         w20       TYPE zmmt_bh_sum-w20,
         w21       TYPE zmmt_bh_sum-w21,
         w22       TYPE zmmt_bh_sum-w22,
         w23       TYPE zmmt_bh_sum-w23,
         w24       TYPE zmmt_bh_sum-w24,
         w25       TYPE zmmt_bh_sum-w25,
         w26       TYPE zmmt_bh_sum-w26,
         row_color TYPE lvc_cifnm,        " 行颜色
         fd_color  TYPE lvc_t_scol,       " 字段颜色
         style  TYPE lvc_t_styl,  "控制字段可编辑的参数  " add by alice 20240115
* Begin of Addition-20251204-AEJP
* 三列在 9001 显示。其余字段给涂绿、发布和库存地点筛选用，不显示。
         zwwjgbs     TYPE zmmt0010-zwwjgbs,
         aejp_ebeln  TYPE ebeln,
         aejp_ebelp  TYPE ebelp,
         zaejp_lifnr TYPE lifnr,
         zaejp_werks TYPE werks_d,
         zcfg_hit    TYPE char1,
         zaejp_ok    TYPE char1,
         zlgort      TYPE ekpo-lgort,
* End of Addition-20251204-AEJP
       END OF ty_display.
DATA: gt_display TYPE STANDARD TABLE OF ty_display,
      gt_new_ver TYPE STANDARD TABLE OF ty_display.

* Begin of Addition-20251204-AEJP
*DATA: gt_detail TYPE STANDARD TABLE OF zmmt_bh_detail.
DATA: gt_detail TYPE STANDARD TABLE OF ty_detail_ae.
DATA: gt_src TYPE STANDARD TABLE OF ty_src.
DATA: gt_grp TYPE STANDARD TABLE OF ty_grp.
DATA: gv_alv_9001 TYPE char1.
* End of Addition-20251204-AEJP

DATA: ok_code TYPE sy-ucomm,
      gv_ok   TYPE sy-ucomm.

DATA: go_cont_9000 TYPE REF TO cl_gui_custom_container,
      go_alv_9000  TYPE REF TO cl_gui_alv_grid,
      gs_layo_9000 TYPE lvc_s_layo,
      gt_fcat_9000 TYPE lvc_t_fcat.

DATA: go_cont_9001 TYPE REF TO cl_gui_custom_container,
      go_alv_9001  TYPE REF TO cl_gui_alv_grid,
      gs_layo_9001 TYPE lvc_s_layo,
      gt_fcat_9001 TYPE lvc_t_fcat.

data: gv_week_s TYPE scal-week.
DATA: gt_tools     TYPE ui_functions.  "功能码表，工具条集合 add by alice 20240116
DATA: lr_werks TYPE RANGE OF likp-werks WITH HEADER LINE. " add by alice 20240126 增加权限校验
