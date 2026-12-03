*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0033_D01
*&---------------------------------------------------------------------*
TABLES:
  sscrfields,resb,ekko,zmmt0033_head.
TYPES:
  BEGIN OF ty_header,
    sel         TYPE char1,
    status      TYPE char1,
    msg         TYPE char255,
    werks       TYPE zmmt0033_head-werks,
    zpackage    TYPE zmmt0033_head-zpackage,
    rsnum       TYPE zmmt0033_head-rsnum,
    ebeln       TYPE zmmt0033_head-ebeln,
    stlan       TYPE mast-stlan,
    stlnr       TYPE mast-stlnr,
    stlal       TYPE mast-stlal,
    bdter       TYPE resb-bdter,
    pspel       TYPE resb-pspel,
    posid       TYPE prps-posid,
    status2     TYPE zmmt0033_head-zstatus,
    status2_txt TYPE char20,
    status_text TYPE zmmt0033_head-message,
    flg         TYPE char1,
    zvbeln_so   TYPE vbeln,                 "销售订单编号（SE11 日志抬头同名）
    zvbeln_ir   TYPE vbeln,                 "独立需求编号（从 ZCNPPT0024 读，列名待确认）
    zir_stat    TYPE char10,                "独立需求状态：建PO成功=活动；关闭成功=关闭
    zmsgno      TYPE char32,                "接口消息号
  END OF ty_header,
  BEGIN OF ty_component,
    bom_ref    TYPE c LENGTH 80,
    matnr      TYPE matnr,
    quantity   TYPE menge_d,
    unit       TYPE meins,
    price      TYPE bapimepoitem-net_price,
    price_unit TYPE bapimepoitem-price_unit,
    currency   TYPE waers,
    ebeln      TYPE ebeln,
    ebelp      TYPE ebelp,
    zedatu     TYPE datum,                  "交货日期
  END OF ty_component,
  tt_component TYPE STANDARD TABLE OF ty_component WITH EMPTY KEY,
  tt_messages  TYPE STANDARD TABLE OF string WITH EMPTY KEY.
DATA: gt_header   TYPE TABLE OF ty_header,
      gs_header   TYPE  ty_header,
      gt_detail   TYPE TABLE OF ty_component,
      gs_detail   TYPE  ty_component,
      gt_errors   TYPE tt_messages,
      gt_fieldcat TYPE lvc_t_fcat,
      gs_fieldcat TYPE lvc_s_fcat,
      gs_layout   TYPE lvc_s_layo,
      gt_event    TYPE slis_t_event,
      gs_event    TYPE slis_alv_event,
      go_grid     TYPE REF TO cl_gui_alv_grid.

DATA: gv_lgort  TYPE lgort_d,
      gv_date   TYPE datum,
      gv_wbs    TYPE ps_posid,
      gv_locked TYPE abap_bool,
      gv_po     TYPE ebeln,
      gv_flg    TYPE char1,
      gv_action TYPE c LENGTH 10.
