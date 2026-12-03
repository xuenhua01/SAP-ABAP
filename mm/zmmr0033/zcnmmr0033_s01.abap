*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0033_S01
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001..
  PARAMETERS   : p_werks TYPE werks_d." OBLIGATORY,
  SELECT-OPTIONS:s_pack  FOR resb-matnr  ," OBLIGATORY,
                 s_rsnum FOR resb-rsnum,
                 s_ebeln FOR ekko-ebeln ,
                 s_status FOR zmmt0033_head-zstatus .

SELECTION-SCREEN END OF BLOCK b1.
