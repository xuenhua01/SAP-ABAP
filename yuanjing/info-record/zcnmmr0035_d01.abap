*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0035_D01
*&---------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_comp,
    matnr    TYPE matnr,
    zpackage TYPE matnr, "散件包，采购组回退
  END OF ty_comp.

TYPES:
  BEGIN OF ty_out,
    status TYPE char10,
    matnr  TYPE matnr,
    zpackage TYPE matnr, "散件包，采购组回退
    werks TYPE werks_d,
    ekorg TYPE ekorg,
    lifnr TYPE lifnr,
    netpr TYPE zcnmmt0034-netpr,
    waers TYPE waers,
    peinh TYPE zcnmmt0034-peinh,
    meins TYPE meins,
    datef TYPE zcnmmt0034-datef,
    datet TYPE zcnmmt0034-datet,
    ekgrp TYPE ekgrp,
    infnr TYPE infnr,
    msg   TYPE char255,
  END OF ty_out.

DATA: gv_plant TYPE werks_d,
      gv_lifnr TYPE lifnr,
      gv_tax   TYPE mwskz,
      gv_mail  TYPE zcnmmcp01-value1,
      gv_ratio TYPE p LENGTH 8 DECIMALS 2,
      gv_decode TYPE p LENGTH 8 DECIMALS 5, "配置 INDECODE，价格先除这个数
      gv_standqu TYPE norbm, "配置 STANDQU，标准数量 EINE-NORBM
      gv_plandel TYPE plifz, "配置 PLANDEL，计划交货时间
      gv_seq   TYPE zcnmmt0034log-seq,
      gv_ok    TYPE i,
      gv_err   TYPE i,
      gt_matnr TYPE STANDARD TABLE OF matnr,
      gt_comp  TYPE STANDARD TABLE OF ty_comp,
      gt_price TYPE STANDARD TABLE OF zcnmmt0034,
      gt_out   TYPE STANDARD TABLE OF ty_out,
      gt_err   TYPE STANDARD TABLE OF string WITH EMPTY KEY.
