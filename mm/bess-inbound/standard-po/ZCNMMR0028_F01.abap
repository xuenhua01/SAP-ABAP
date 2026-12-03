*&---------------------------------------------------------------------*
*& Include          ZCNMMR0028_F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form frm_init_button
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_init_button .
  CLEAR:
    gt_zcnmmcp01,
    gt_zmmt0031,
    gt_t001w,
    gt_zcnmmt0060,
    gt_zcnmmt0060_update,
    gs_zcnmmt0060_update,
    gt_fieldcat,
    gs_fieldcat,
    gs_layout,
    gt_alv,
    gs_alv,
    gt_job.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_get_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_get_data.

  DATA:
    lt_zmmt0031_t001w TYPE STANDARD TABLE OF zmmt0031.

  SELECT *
    FROM zmmt0031
    INTO TABLE @gt_zmmt0031
   WHERE project IN @s_proj
*     AND bukrs_qy = @p_bukrs.
     AND bukrs_ly = @p_bukrs.

  lt_zmmt0031_t001w = gt_zmmt0031.
  SORT lt_zmmt0031_t001w BY bukrs_ly ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_zmmt0031_t001w COMPARING bukrs_ly.
  IF lt_zmmt0031_t001w IS NOT INITIAL.
    SELECT *
      FROM t001w
      INTO TABLE gt_t001w
       FOR ALL ENTRIES IN lt_zmmt0031_t001w
     WHERE werks = lt_zmmt0031_t001w-bukrs_ly.
  ENDIF.

  SELECT *
    FROM zcnmmcp01
    INTO TABLE @gt_zcnmmcp01
   WHERE sele_func = 'ZMM0620'.

  IF sy-batch = 'X'.
    SELECT *
      FROM zcnmmt0060
      INTO TABLE gt_zcnmmt0060
     WHERE ( status = 'E' OR status = space )
       AND pspid IN s_proj
       AND zdatum IN s_date.
  ELSE.
    SELECT *
      FROM zcnmmt0060
      INTO TABLE gt_zcnmmt0060
     WHERE status = p_status
       AND pspid IN s_proj
       AND zdatum IN s_date.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_show_alv
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_show_alv .

  DEFINE set_fieldcat1.
    CLEAR gs_fieldcat .
    gs_fieldcat-fieldname  = &1."内表的字段
    gs_fieldcat-scrtext_l  = &2."在ALV里面显示的名字
    gs_fieldcat-scrtext_m  = &2."在ALV里面显示的名字
    gs_fieldcat-scrtext_s  = &2."在ALV里面显示的名字
    gs_fieldcat-reptext    = &2."在ALV里面显示的名字
*    IF gs_fieldcat-fieldname = 'SEL'.
*      gs_fieldcat-checkbox = 'X'.
*    ENDIF.

    APPEND gs_fieldcat TO gt_fieldcat .
  END-OF-DEFINITION.

  CLEAR:
  gs_layout.

  gs_layout-zebra      = abap_true.
  gs_layout-cwidth_opt = abap_true.
  gs_layout-box_fname  = 'SEL'.

*  set_fieldcat1  'SEL'        '选择'.
  set_fieldcat1  'PSPID'      '项目号'.
  set_fieldcat1  'VBELN'      'DN'.
  set_fieldcat1  'POSNR'      '行项目'.
  set_fieldcat1  'MATNR'      '物料编码'.
  set_fieldcat1  'LFIMG'      '交货数量'.
  set_fieldcat1  'MESSAGE'    '消息'.
  set_fieldcat1  'BUKRS_LY'   '履约公司'.
  set_fieldcat1  'BUKRS_MY1'  '贸易公司1'.
  set_fieldcat1  'EBELN'      'PO'.
* >>> [NEW] Begin loose-parts columns. /P=大部件，/后非P=散件。
  set_fieldcat1  'STATUS'  '状态'.
  set_fieldcat1  'PSPID_S' '原始PSPID'.
* >>> [NEW] End loose-parts columns.


  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_callback_program       = sy-repid
      i_callback_pf_status_set = 'FRM_STATUS'
      i_callback_user_command  = 'FRM_USER_COMMAND'
      is_layout_lvc            = gs_layout
      it_fieldcat_lvc          = gt_fieldcat
      i_save                   = 'A'
    TABLES
      t_outtab                 = gt_alv
    EXCEPTIONS
      program_error            = 1
      OTHERS                   = 2.

  IF sy-subrc NE 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
          WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*&      Form  FRM_STATUS
*&---------------------------------------------------------------------*
*       Called on FRM_STATUS ALV event.
*----------------------------------------------------------------------*
FORM frm_status USING rt_extab TYPE slis_t_extab.

  SET PF-STATUS 'ZSTATUS01'.

ENDFORM.
*&---------------------------------------------------------------------*
*&      Form  user_command
*&---------------------------------------------------------------------*
*       Called on user_command ALV event
*       Executes custom commands
*----------------------------------------------------------------------*
FORM frm_user_command  USING  u_ucomm LIKE sy-ucomm
                              us_selfield TYPE slis_selfield.

  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = go_grid.
  CALL METHOD go_grid->check_changed_data.


  CASE u_ucomm.
    WHEN '&POST'.
      PERFORM frm_post.
  ENDCASE.


  us_selfield-refresh = 'X'.
  us_selfield-col_stable = 'X'.
  us_selfield-row_stable = 'X'.

ENDFORM.                    " user_command
*&---------------------------------------------------------------------*
*& Form frm_post
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_post.

  DATA:
    ls_header    TYPE bapimepoheader,
    ls_headerx   TYPE bapimepoheaderx,
    lt_item      TYPE TABLE OF bapimepoitem,
    ls_item      TYPE bapimepoitem,
    lt_itemx     TYPE TABLE OF bapimepoitemx,
    ls_itemx     TYPE bapimepoitemx,
    lt_pocond    TYPE STANDARD TABLE OF bapimepocond,
    lt_pocondx   TYPE STANDARD TABLE OF bapimepocondx,
    ls_pocond    TYPE bapimepocond,
    ls_pocondx   TYPE bapimepocondx,
    lt_return    TYPE TABLE OF bapiret2,
    ls_return    TYPE bapiret2,
    lv_po        TYPE bapimepoheader-po_number,
    lv_ebelp     TYPE ebelp,
    ls_zcnmmcp01 TYPE zcnmmcp01,
    lv_message   TYPE char200,
    lv_zdatum    TYPE sy-datum,
    lv_zuzeit    TYPE sy-uzeit,
    lv_zuname    TYPE sy-uname.
  FIELD-SYMBOLS:
    <fs_zcnmmt0060> TYPE zcnmmt0060.


  lv_zdatum = sy-datum.
  lv_zuzeit = sy-uzeit.
  lv_zuname = sy-uname.

  CLEAR gt_zcnmmt0060_update.

  DATA(lt_alv_sel) = gt_alv.
  DELETE lt_alv_sel WHERE sel = space.
  SORT lt_alv_sel BY vbeln ASCENDING
                     posnr ASCENDING.

* >>> [NEW] Begin hand loose-parts rows to F02. Original loop keeps standard DNs.
  PERFORM frm_lp_handoff CHANGING lt_alv_sel.
* >>> [NEW] End hand loose-parts rows to F02.

  LOOP AT lt_alv_sel INTO DATA(ls_alv).
    DATA(ls_alv_sel) = ls_alv.
    MOVE-CORRESPONDING ls_alv_sel TO gs_zcnmmt0060_update.
    READ TABLE gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060) WITH KEY vbeln = ls_alv_sel-vbeln
                                                         posnr = ls_alv_sel-posnr .
    IF sy-subrc = 0 .
      MOVE-CORRESPONDING ls_zcnmmt0060 TO gs_zcnmmt0060_update.
    ENDIF.
    gs_zcnmmt0060_update-zdatum = lv_zdatum.
    gs_zcnmmt0060_update-zuzeit = lv_zuzeit.
    gs_zcnmmt0060_update-zuname = lv_zuname.
    APPEND gs_zcnmmt0060_update TO gt_zcnmmt0060_update.
    " 行项目
    lv_ebelp = lv_ebelp + 10.
    CLEAR ls_item.
    ls_item-po_item    = lv_ebelp.
    ls_item-material   = ls_alv_sel-matnr.
    ls_item-plant      = ls_alv_sel-bukrs_ly.
    ls_item-quantity   = ls_alv_sel-lfimg.
    ls_item-stge_loc   = ls_alv_sel-lgort.
    ls_item-conf_ctrl  = '0004' .

* TAX CODE
    READ TABLE gt_zcnmmcp01 INTO ls_zcnmmcp01 WITH KEY bukrs = ls_alv_sel-bukrs_ly
                                                    sele_key = 'TAXCODE'.
    IF sy-subrc = 0 .
      ls_item-tax_code = ls_zcnmmcp01-value1 .
    ENDIF.

    APPEND ls_item TO lt_item.

    CLEAR ls_itemx.
    ls_itemx-po_item    = lv_ebelp.
    ls_itemx-po_itemx   = 'X'.
    ls_itemx-material   = 'X'.
    ls_itemx-plant      = 'X'.
    ls_itemx-quantity   = 'X'.
    ls_itemx-stge_loc   = 'X'.
    ls_itemx-conf_ctrl  = 'X'.
    IF ls_item-tax_code IS NOT INITIAL .
      ls_itemx-tax_code   = 'X'.
    ENDIF.
    APPEND ls_itemx TO lt_itemx.

    IF ls_alv_sel-kbetr IS NOT INITIAL .

* condition
      CLEAR: ls_pocond , ls_pocondx .

* 条件行：PBXX 毛价
      ls_pocond-itm_number = lv_ebelp.       " 对应 POITEM 行号
      ls_pocond-cond_type  = 'PBXX' .          " 条件类型：毛价
      ls_pocond-cond_value = ls_alv_sel-kbetr ." 条件金额（单价）
      IF ls_alv_sel-konwa = 'RMB'.
        ls_pocond-currency   = 'CNY' ." 币种（或 currency_iso）
      ELSE .
        ls_pocond-currency   = ls_alv_sel-konwa ." 币种（或 currency_iso）
      ENDIF.

      IF ls_alv_sel-kpein IS NOT INITIAL.
        ls_pocond-cond_p_unt   = ls_alv_sel-kpein .
        ls_pocondx-cond_p_unt   = 'X' .
      ENDIF.

      IF ls_alv_sel-kmein IS NOT INITIAL.
        ls_pocond-cond_unit    = ls_alv_sel-kmein .
        ls_pocondx-cond_unit   = 'X' .
      ENDIF.

*    ls_pocond-cond_p_unt = '1' .             " 定价单位：每 1 个单位
      ls_pocond-change_id  = 'U' .             "
      APPEND ls_pocond TO lt_pocond .

* 对应的 X 结构：标记哪些字段有效
      ls_pocondx-itm_number   = lv_ebelp.
      ls_pocondx-itm_numberx  = 'X' .
*    ls_pocondx-cond_st_no   = '000001' .
*    ls_pocondx-cond_count   = '01' .
      ls_pocondx-cond_type    = 'X' .
      ls_pocondx-cond_value   = 'X' .
      ls_pocondx-currency     = 'X' .
*    ls_pocondx-cond_p_unt   = 'X' .
      ls_pocondx-change_id    = 'X' .
      APPEND ls_pocondx TO lt_pocondx .

    ENDIF.

    AT END OF vbeln.
      " 抬头
      ls_header-doc_type   = 'Z029'.        "PO 类型
      READ TABLE gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060_vendor) WITH KEY vbeln = ls_alv_sel-vbeln
                                                                        posnr = ls_alv_sel-posnr.
      IF sy-subrc = 0.
        LOOP AT gt_zcnmmcp01 INTO ls_zcnmmcp01
          WHERE bukrs = ls_alv_sel-bukrs_ly
            AND sele_key = 'VENDOR'.
          IF ls_zcnmmcp01-value1+0(4) = ls_zcnmmt0060_vendor-bukrs.
            CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' "供应商
              EXPORTING
                input  = ls_zcnmmcp01-value1+4(10)
              IMPORTING
                output = ls_header-vendor.
            IF ls_header-vendor IS NOT INITIAL .
              SELECT SINGLE spras
                FROM lfa1
                INTO ls_header-langu
                WHERE lifnr = ls_header-vendor .
            ENDIF.
          ENDIF.
        ENDLOOP.
      ENDIF.

      READ TABLE gt_t001w INTO DATA(ls_t001w)
        WITH KEY werks = ls_alv_sel-bukrs_ly.
      IF sy-subrc = 0.
        ls_header-comp_code = ls_t001w-bwkey.      "公司代码  履约
        ls_header-purch_org = ls_t001w-ekorg.      "采购组织
      ENDIF.

      ls_header-doc_date   = sy-datum.
      SELECT SINGLE ekgrp
        FROM marc
        INTO ls_header-pur_group
       WHERE matnr = ls_alv_sel-matnr
         AND werks = ls_alv_sel-bukrs_ly. "采购组

      ls_header-incoterms1 = 'DDP'.
      ls_header-incoterms2 = 'BESS'.
*      ls_header-langu      = sy-langu .

      ls_headerx-doc_type   = 'X'.
      ls_headerx-vendor     = 'X'.
      ls_headerx-purch_org  = 'X'.
      ls_headerx-comp_code  = 'X'.
      ls_headerx-doc_date   = 'X'.
      ls_headerx-pur_group  = 'X'.
      ls_headerx-incoterms1 = 'X'.
      ls_headerx-incoterms2 = 'X'.
      ls_headerx-langu      = 'X'.

      IF lt_item IS NOT INITIAL.
        CALL FUNCTION 'BAPI_PO_CREATE1'
          EXPORTING
            poheader         = ls_header
            poheaderx        = ls_headerx
          IMPORTING
            exppurchaseorder = lv_po
          TABLES
            return           = lt_return
            poitem           = lt_item
            poitemx          = lt_itemx
            pocond           = lt_pocond
            pocondx          = lt_pocondx.
      ENDIF.
      READ TABLE lt_return INTO ls_return
        WITH KEY type = 'E'.
      IF sy-subrc <> 0.
        READ TABLE lt_return INTO ls_return
          WITH KEY type = 'A'.
      ENDIF.
      IF sy-subrc = 0.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.

        LOOP AT lt_return INTO ls_return.
          lv_message = |{ lv_message }{ ls_return-message }|.
        ENDLOOP.
        LOOP AT gt_zcnmmt0060_update ASSIGNING <fs_zcnmmt0060>
          WHERE vbeln = ls_alv_sel-vbeln.
          <fs_zcnmmt0060>-message = lv_message.
          <fs_zcnmmt0060>-status = 'E'.
        ENDLOOP.
      ELSE.
        LOOP AT gt_zcnmmt0060_update ASSIGNING <fs_zcnmmt0060>
          WHERE vbeln = ls_alv_sel-vbeln.
          <fs_zcnmmt0060>-ebeln = lv_po.
          <fs_zcnmmt0060>-status = 'S'.
        ENDLOOP.

        LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<fs_alv>)
          WHERE sel = 'X'
            AND vbeln = ls_alv_sel-vbeln.
          <fs_alv>-ebeln = lv_po.
        ENDLOOP.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.

* JOB for ZCNMMR0029: 只定义作业、不释放
        PERFORM frm_job_create
          USING lv_po.

*        SUBMIT ZCNMMR0029 WITH s_ebeln IN lrt_ebeln.

*        SUBMIT ZCNMMR0030 WITH s_ebeln IN lrt_ebeln.
      ENDIF.

      CLEAR:
        ls_header,
        ls_headerx,
        lt_item,
        lt_itemx,
        lt_pocond,
        lt_pocondx,
        lt_return,
        lv_ebelp,
        lv_message.
    ENDAT.

  ENDLOOP.
  IF gt_zcnmmt0060_update IS NOT INITIAL.
    MODIFY zcnmmt0060 FROM TABLE gt_zcnmmt0060_update.
  ENDIF.

  COMMIT WORK AND WAIT.
  PERFORM frm_job_release.
* >>> [NEW] 等 029 跑完再读 0060，散件异常才能进邮件
  PERFORM frm_lp_wait_jobs.
  PERFORM frm_lp_mail_after.

  READ TABLE gt_zcnmmt0060_update INTO gs_zcnmmt0060_update WITH KEY status = 'E' .
  IF sy-subrc = 0 .
    PERFORM frm_send_mail TABLES gt_zcnmmt0060_update  .
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_edit_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM frm_edit_data .

  DATA lv_is_lp TYPE xfeld.

  LOOP AT gt_zcnmmt0060 INTO DATA(ls_zcnmmt0060).
    CLEAR gs_alv.
    MOVE-CORRESPONDING ls_zcnmmt0060 TO gs_alv.
* >>> [NEW] 散件不走 ZMMT0031；大部件 /P 仍走项目拆分
    CLEAR lv_is_lp.
    PERFORM frm_lp_is_loose USING gs_alv-pspid_s CHANGING lv_is_lp.
    IF lv_is_lp = 'X'.
      gs_alv-bukrs_ly = p_bukrs.
      IF sy-batch = 'X'.
        gs_alv-sel = 'X'.
      ENDIF.
      APPEND gs_alv TO gt_alv.
      CONTINUE.
    ENDIF.
* >>> [NEW] End LP skip
    SPLIT gs_alv-pspid AT '/' INTO DATA(lv_str1) DATA(lv_str2).
    gs_alv-pspid = lv_str1.
    READ TABLE gt_zmmt0031 INTO DATA(ls_zmmt0031)
      WITH KEY project = gs_alv-pspid.
    IF sy-subrc = 0.
      gs_alv-bukrs_ly  = ls_zmmt0031-bukrs_ly.
      gs_alv-lgort     = ls_zmmt0031-lgort.
      APPEND gs_alv TO gt_alv.
    ENDIF.

  ENDLOOP.

* PROJECT
  IF gt_alv IS NOT INITIAL .
    SELECT pspid,
           zzhwxm
      FROM proj
      INTO TABLE @DATA(lt_proj)
      FOR ALL ENTRIES IN @gt_alv
      WHERE pspid = @gt_alv-pspid .
    SORT lt_proj BY pspid zzhwxm .

    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<fs_alv>) .

      READ TABLE lt_proj INTO DATA(ls_proj) WITH KEY pspid = <fs_alv>-pspid
                                                     BINARY SEARCH .
      IF sy-subrc = 0 .
        <fs_alv>-zzhwxm = ls_proj-zzhwxm .
      ENDIF.

    ENDLOOP.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_job_create
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LV_PO
*&---------------------------------------------------------------------*
FORM frm_job_create USING lv_po TYPE bapimepoheader-po_number.

  DATA:
    lv_job_name TYPE tbtcjob-jobname,
    lv_jobcount TYPE tbtcjob-jobcount,
    lv_report2  TYPE syrepid VALUE 'ZCNMMR0029',
    lt_selscr   TYPE TABLE OF rsparams,
    ls_selscr   TYPE rsparams.

* 作业名唯一化(含 PO 号)，便于 SM37 按 PO 追溯
  CONCATENATE 'ZCNMMR0029_' lv_po INTO lv_job_name.
* 获取唯一Jobcount

  CALL FUNCTION 'JOB_OPEN'
    EXPORTING
      jobname          = lv_job_name
    IMPORTING
      jobcount         = lv_jobcount
    EXCEPTIONS
      cant_create_job  = 1
      invalid_job_data = 2
      username_missing = 3
      OTHERS           = 4.

  CLEAR ls_selscr .
  ls_selscr-selname = 'S_EBELN'.
  ls_selscr-sign    = 'I'.
  ls_selscr-option  = 'EQ'.
  ls_selscr-low     = |{ lv_po ALPHA = OUT }|.
  APPEND ls_selscr TO lt_selscr .

* 定义job(不释放)
  SUBMIT (lv_report2)
    WITH SELECTION-TABLE lt_selscr
    VIA JOB lv_job_name NUMBER lv_jobcount
    AND RETURN .

  APPEND VALUE #( jobname  = lv_job_name
                  jobcount = lv_jobcount
                  ebeln    = lv_po ) TO gt_job.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_job_release
*&---------------------------------------------------------------------*
FORM frm_job_release.

  DATA ls_job TYPE typ_job.

  LOOP AT gt_job INTO ls_job.
    CALL FUNCTION 'JOB_CLOSE'
      EXPORTING
        jobname   = ls_job-jobname
        jobcount  = ls_job-jobcount
        strtimmed = abap_true.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_wait_jobs
*&---------------------------------------------------------------------*
FORM frm_lp_wait_jobs.

  DATA:
    ls_job TYPE typ_job,
    lv_sta TYPE tbtco-status,
    lv_n   TYPE i,
    lv_run TYPE xfeld.

  CHECK gt_job IS NOT INITIAL.

  DO 90 TIMES.
    lv_run = space.
    LOOP AT gt_job INTO ls_job.
      CLEAR lv_sta.
      CALL FUNCTION 'BP_JOB_STATUS_GET'
        EXPORTING
          jobcount = ls_job-jobcount
          jobname  = ls_job-jobname
        IMPORTING
          status   = lv_sta
        EXCEPTIONS
          OTHERS   = 1.
      IF sy-subrc <> 0 OR lv_sta CA 'RSPY'.
        lv_run = 'X'.
      ENDIF.
    ENDLOOP.
    IF lv_run IS INITIAL.
      EXIT.
    ENDIF.
    WAIT UP TO 2 SECONDS.
    lv_n = lv_n + 1.
  ENDDO.

  CLEAR gt_job.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form frm_lp_mail_after
*&---------------------------------------------------------------------*
FORM frm_lp_mail_after.

  DATA:
    lt_key    TYPE STANDARD TABLE OF typ_alv,
    lt_mail   TYPE STANDARD TABLE OF zcnmmt0060,
    lv_key_lp TYPE xfeld.

  lt_key = gt_alv.
  DELETE lt_key WHERE sel = space.
  LOOP AT lt_key INTO DATA(ls_key).
    CLEAR lv_key_lp.
    PERFORM frm_lp_is_loose USING ls_key-pspid_s CHANGING lv_key_lp.
    IF lv_key_lp IS INITIAL.
      DELETE lt_key.
    ENDIF.
  ENDLOOP.
  IF lt_key IS INITIAL.
    PERFORM frm_lp_send_mail TABLES gt_zcnmmt0060.
    RETURN.
  ENDIF.

  SELECT *
    FROM zcnmmt0060
    INTO TABLE lt_mail
     FOR ALL ENTRIES IN lt_key
   WHERE vbeln = lt_key-vbeln
     AND posnr = lt_key-posnr.

  IF lt_mail IS INITIAL.
    lt_mail = gt_zcnmmt0060.
  ENDIF.

* >>> [NEW] 029 成功会清 W，发信前补回；0061 失败也进附件，029 不发信
  PERFORM frm_lp_restore_w CHANGING lt_mail.
  PERFORM frm_lp_sync_0061 CHANGING lt_mail.
  PERFORM frm_lp_send_mail TABLES lt_mail.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form FRM_SEND_MAIL
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GT_ZCNMMT0060_UPDATE
*&---------------------------------------------------------------------*
FORM frm_send_mail  TABLES   pt_zcnmmt0060 STRUCTURE zcnmmt0060.

  TYPES:BEGIN OF ty_ebeln ,
          vbeln   TYPE zcnmmt0060-vbeln,
*          ebeln   TYPE ekpo-ebeln,
          bukrs   TYPE bukrs,
          status  TYPE zcnmmt0060-status,
          message TYPE zcnmmt0060-message,
        END OF ty_ebeln .
  DATA lt_ebeln TYPE TABLE OF ty_ebeln .
  DATA ls_ebeln TYPE ty_ebeln .

*"EMAIL
  DATA: ls_attach TYPE wlfs_mail_attachment,
        lt_attach TYPE wlftt_mail_attachment,
        lt_recipt TYPE rsra_t_mail_recipient,
        ls_recipt TYPE rsra_s_mail_recipient.
  DATA: lv_string      TYPE string,
        lv_string_item TYPE string..
  DATA: lt_solix   TYPE solix_tab,
        lv_size    TYPE so_obj_len,
        lv_objtxts TYPE c.
  DATA: lv_des    TYPE char50,
        lv_sender TYPE char50,
        lv_name   TYPE char50,
        lv_zrerec TYPE char20,
        lv_zremax TYPE char20.

  CONSTANTS: c_objtp TYPE so_obj_tp VALUE 'XLS'.

  LOOP AT pt_zcnmmt0060[] INTO DATA(ls_zcnmmt0060) WHERE status = 'E'.
    ls_ebeln-vbeln   = ls_zcnmmt0060-vbeln .
    ls_ebeln-bukrs   = p_bukrs .
    ls_ebeln-status  = ls_zcnmmt0060-status .
    ls_ebeln-message = ls_zcnmmt0060-message .

    APPEND ls_ebeln TO lt_ebeln .
    CLEAR ls_ebeln .
  ENDLOOP.

  SORT lt_ebeln BY bukrs vbeln .
  DELETE ADJACENT DUPLICATES FROM lt_ebeln COMPARING bukrs vbeln .



  CHECK NOT lt_ebeln IS INITIAL.

  LOOP AT lt_ebeln ASSIGNING FIELD-SYMBOL(<fs_ebeln>) GROUP BY ( bukrs = <fs_ebeln>-bukrs ).
    "附件header信息
    CONCATENATE TEXT-002  "dn
                TEXT-003  "公司代码
                TEXT-004  "状态
                TEXT-005  "消息文本
           INTO lv_string SEPARATED BY cl_bcs_convert=>gc_tab.
    "附件行项目
    LOOP AT GROUP <fs_ebeln> INTO DATA(ls_member).
      CONCATENATE
                  ls_member-vbeln   "dn
                  ls_member-bukrs   "公司代码
                  ls_member-status  "状态
                  ls_member-message "消息文本
             INTO lv_string_item SEPARATED BY cl_bcs_convert=>gc_tab.
      CONCATENATE lv_string cl_bcs_convert=>gc_crlf lv_string_item INTO lv_string.

    ENDLOOP.

    TRY.
        cl_bcs_convert=>string_to_solix(
          EXPORTING
            iv_string   = lv_string
            iv_codepage = '4103'      "suitable for ms excel, leave empty
            iv_add_bom  = 'X'         "for other doc types
          IMPORTING
            et_solix  = lt_solix
            ev_size   = lv_size ).
      CATCH cx_bcs.
        MESSAGE e445(so).
    ENDTRY.
    SELECT * FROM zcnmmt0011
      INTO TABLE @DATA(lt_sender)
     WHERE itype EQ 'MM'
       AND zobjcode EQ 'ZMM0620'
       AND werks EQ @<fs_ebeln>-bukrs.
    IF sy-subrc NE 0.
      CONTINUE.
    ENDIF.
    LOOP AT lt_sender INTO DATA(ls_sender).
      ls_recipt-recipient = ls_sender-smtp_addr.   "收件人
      APPEND ls_recipt TO lt_recipt.
    ENDLOOP.
    "主题
    CONCATENATE TEXT-012            "[自动邮件]
                <fs_ebeln>-bukrs      "公司代码
                ls_sender-zemsubject"主题
                '_' sy-datum        "年月日
                INTO lv_des.
    "附件名
    CONCATENATE 'ERROR_'
                'ZCNMM0028'         "事务码
                '_' TEXT-013        "公司间采购订单创建失败
                '_' sy-datum        "年月日
                sy-uzeit            "时分秒
                INTO lv_name.

    CLEAR: lt_attach.
    lt_attach = VALUE #( (
        binary_content = lt_solix
        type           = c_objtp
        description    = lv_name
        filename       = |{ lv_name }.XLS|
        binary_size    = lv_size
        ) ).

    SELECT SINGLE smtp_addr
      INTO lv_sender
      FROM adr6 AS a
     INNER JOIN usr21 AS b
        ON a~addrnumber =  b~addrnumber
       AND a~persnumber =  b~persnumber
      WHERE b~bname =  sy-uname.
    IF lv_sender IS INITIAL.
      lv_sender = 'NOREPLY@ENVISION-AESC.COM'.
    ENDIF.
    CALL FUNCTION 'ZSCM_SEND_EMAIL'
      EXPORTING
        iv_subject      = lv_des
        iv_sender       = lv_sender
        iv_template     = 'ZMM0008' "模板 - SMW0维护
        it_recipient    = lt_recipt
        it_attachment   = lt_attach
      CHANGING
        cv_message_text = lv_objtxts.
*    IF lv_objtxts IS INITIAL.
*      "发送成功
*      WRITE:'Sending email successfully'.
*    ELSE.
*      "发送失败
*      WRITE:'Sending email failed'.
*    ENDIF.
    CLEAR:lv_string,lt_sender.
    CLEAR:lv_sender,
          lt_solix,
          lv_size,
          lv_des,
          lv_name,
          lt_recipt.

  ENDLOOP.

ENDFORM.
