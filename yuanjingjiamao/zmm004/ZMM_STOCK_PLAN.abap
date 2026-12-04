*&---------------------------------------------------------------------*
*& Report ZMM_STOCK_PLAN
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*

INCLUDE zmm_stock_plan_top.

SELECTION-SCREEN BEGIN OF BLOCK blk1 WITH FRAME.
  PARAMETERS:
    p_dispo TYPE zmmt_bh_sum-dispo.
SELECTION-SCREEN END OF BLOCK blk1.

SELECTION-SCREEN BEGIN OF BLOCK blk2 WITH FRAME.

  PARAMETERS:
    p_gen   TYPE boolean USER-COMMAND opt DEFAULT 'X' RADIOBUTTON GROUP rd1,
    p_qry   TYPE boolean RADIOBUTTON GROUP rd1,
    p_zweek TYPE zmmt_bh_sum-zweek MODIF ID mf1,
    p_zver  TYPE zmmt_bh_sum-zversion MODIF ID mf1.
  SELECT-OPTIONS:

** change by alice 20240115
*    s_werks FOR zmmt_bh_sum-werks MODIF ID mf1,
    s_werks FOR zmmt_bh_sum-werks,
*    s_matnr FOR zmmt_bh_sum-matnr MODIF ID mf1,
    s_matnr FOR zmmt_bh_sum-matnr ,
*    s_lifnr FOR zmmt_bh_sum-lifnr MODIF ID mf1.
* Begin of Addition-20251204-AEJP
*    s_lifnr FOR zmmt_bh_sum-lifnr .
    s_lifnr FOR zmmt_bh_sum-lifnr ,
    s_lgort FOR ekpo-lgort MODIF ID mp2.
* End of Addition-20251204-AEJP
** change by alice 20240115
SELECTION-SCREEN END OF BLOCK blk2.
* Add by Ryan 26.03.2024 start
SELECTION-SCREEN BEGIN OF BLOCK blk3 WITH FRAME.
  PARAMETERS:p_pr  AS CHECKBOX DEFAULT 'X', "采购申请
             p_po  AS CHECKBOX DEFAULT 'X', "采购订单
             p_pop AS CHECKBOX DEFAULT 'X'. "采购计划协议
  SELECT-OPTIONS s_bsart FOR ekko-bsart NO-DISPLAY.
SELECTION-SCREEN END OF BLOCK blk3.
* Add by Ryan 26.03.2024 end
AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF screen-name = 'P_DISPO'.
      screen-required = '2'.
    ENDIF.
    IF screen-group1 = 'MF1'.
      IF p_qry = abap_true.
        screen-active = '1'.
      ELSE.
        screen-active = '0'.
      ENDIF.
    ENDIF.
* Begin of Addition-20251204-AEJP
* 库存地点只在生成这一支显示。查询那一支保持原来的屏幕。
    IF screen-group1 = 'MP2'.
      IF p_gen = abap_true.
        screen-active = '1'.
      ELSE.
        screen-active = '0'.
      ENDIF.
    ENDIF.
* End of Addition-20251204-AEJP
    MODIFY SCREEN.
  ENDLOOP.

  INCLUDE zmm_stock_plan_c01.
  INCLUDE zmm_stock_plan_i01.
  INCLUDE zmm_stock_plan_o01.
  INCLUDE zmm_stock_plan_f01.

INITIALIZATION.
  PERFORM get_weeks.

START-OF-SELECTION.
  PERFORM frm_check_data.
  PERFORM init_global.
  IF p_gen = abap_true.
    PERFORM get_data.
    PERFORM further_data.
* Begin of Addition-20251204-AEJP
* 原取数结束以后再找两张计划协议、涂 9001、按库存地点筛。
    PERFORM frm_aejp_prepare.
* End of Addition-20251204-AEJP
  ELSE.
    PERFORM frm_query.
  ENDIF.
  CALL SCREEN 9000.
