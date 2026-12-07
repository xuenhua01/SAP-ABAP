*&---------------------------------------------------------------------*
*& Report             ZCNMMR0034  散件PIR接口取价
*&---------------------------------------------------------------------*
*& 明细数组 ITEM，请求日期 DATE（YYYYMMDD）。返回行有 LIFNR、EKORG 才写表。
*& 地址在 ZCNURLCONF：FUNCD = PIR_PRICE，SYSID = 当前系统，DEACTIVE 空。
*& 不解密，不建信息记录，不写 COMMIT WORK。
*&---------------------------------------------------------------------*
REPORT zcnmmr0034 NO STANDARD PAGE HEADING LINE-SIZE 255.

INCLUDE zcnmmr0034_d01.
INCLUDE zcnmmr0034_s01.
INCLUDE zcnmmr0034_f01.

START-OF-SELECTION.
*& 进入主流程
  PERFORM frm_run.
