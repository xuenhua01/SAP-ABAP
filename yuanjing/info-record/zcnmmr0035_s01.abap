*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0035_S01
*&---------------------------------------------------------------------*
TABLES: mara .

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  PARAMETERS: p_werks TYPE werks_d OBLIGATORY, "动力工厂
              p_datum TYPE datum OBLIGATORY DEFAULT sy-datum. "日期
  SELECT-OPTIONS: s_matnr FOR mara-matnr. "物料，可空
  PARAMETERS: p_test AS CHECKBOX DEFAULT 'X'. "试运行
SELECTION-SCREEN END OF BLOCK b1.
