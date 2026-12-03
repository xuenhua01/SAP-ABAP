*&---------------------------------------------------------------------*
*& Report             ZCNMMR0035  散件PIR解密建信息记录
*&---------------------------------------------------------------------*
*& 读 ZCNMMT0034，加成后建或更新标准信息记录。不调接口。
*&---------------------------------------------------------------------*
REPORT zcnmmr0035 NO STANDARD PAGE HEADING LINE-SIZE 255.

INCLUDE zcnmmr0035_d01.
INCLUDE zcnmmr0035_s01.
INCLUDE zcnmmr0035_f01.

START-OF-SELECTION.
*& 进入主流程
  PERFORM frm_run.
