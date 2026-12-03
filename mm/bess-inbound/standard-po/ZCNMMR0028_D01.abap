*&---------------------------------------------------------------------*
*& Include          ZCNMMR0028_D01
*&---------------------------------------------------------------------*
TABLES:
  zmmt0031,
  zcnmmt0060.

TYPES:
  BEGIN OF typ_alv ,
    vbeln    TYPE zcnmmt0060-vbeln,
    posnr    TYPE zcnmmt0060-posnr,
    pspid    TYPE zcnmmt0060-pspid,
    matnr    TYPE zcnmmt0060-matnr,
    lfimg    TYPE zcnmmt0060-lfimg,
    ebeln    TYPE zcnmmt0060-ebeln,
    message  TYPE zcnmmt0060-message,
    zuname   TYPE zcnmmt0060-zuname,
    zdatum   TYPE zcnmmt0060-zdatum,
    zuzeit   TYPE zcnmmt0060-zuzeit,
    kbetr    TYPE zcnmmt0060-kbetr,
    konwa    TYPE zcnmmt0060-konwa,
    kpein    TYPE zcnmmt0060-kpein,
    kmein    TYPE zcnmmt0060-kmein,
    bukrs_ly TYPE zmmt0031-bukrs_ly,
    lgort    TYPE zmmt0031-lgort,
    zzhwxm   TYPE proj-zzhwxm,
* >>> [NEW] Begin loose-parts fields. 散件=/后第一位不是P；大部件=/P；无/仍按散件。
    status     TYPE zcnmmt0060-status,      "initial / 2 / S / E
    pspid_s    TYPE zcnmmt0060-pspid_s,     "original incoming PSPID
    zmatnr_pkg TYPE zcnmmt0060-zmatnr_pkg,  "散件包物料号（DE: MATNR）
* >>> [NEW] End loose-parts fields.
    sel      TYPE char1,
  END OF typ_alv.

DATA:
  gt_zcnmmcp01         TYPE STANDARD TABLE OF zcnmmcp01,
  gt_zmmt0031          TYPE STANDARD TABLE OF zmmt0031,
  gt_t001w             TYPE STANDARD TABLE OF t001w,
  gt_zcnmmt0060        TYPE STANDARD TABLE OF zcnmmt0060,
  gt_zcnmmt0060_update TYPE STANDARD TABLE OF zcnmmt0060,
  gs_zcnmmt0060_update TYPE zcnmmt0060,
  gt_fieldcat          TYPE lvc_t_fcat,
  gs_fieldcat          TYPE lvc_s_fcat,
  gs_layout            TYPE lvc_s_layo,
  go_grid              TYPE REF TO cl_gui_alv_grid,
  gt_alv               TYPE STANDARD TABLE OF typ_alv,
  gs_alv               TYPE typ_alv.

* >>> [NEW] 029 作业：先定义、COMMIT 0060 后再释放
TYPES:
  BEGIN OF typ_job,
    jobname  TYPE tbtcjob-jobname,
    jobcount TYPE tbtcjob-jobcount,
    ebeln    TYPE ebeln,
  END OF typ_job.

DATA:
  gt_job     TYPE STANDARD TABLE OF typ_job,
  gt_lp_warn TYPE STANDARD TABLE OF zcnmmt0060. " >>> [NEW] ELIKZ=X 仍有可收数量，W 消息，029 成功后回写
