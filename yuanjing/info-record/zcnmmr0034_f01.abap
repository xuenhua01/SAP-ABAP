*&---------------------------------------------------------------------*
*& 包含               ZCNMMR0034_F01
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form frm_run
*&---------------------------------------------------------------------*
*& 主流程：读能源工厂和邮件、取未清物料、读接口地址、调用取价
*&---------------------------------------------------------------------*
FORM frm_run.

  DATA: lv_val  TYPE zcnmmcp01-value1,
        ls_conf TYPE zcnurlconf,
        lv_txt  TYPE string.

  CLEAR: gv_plant, gv_mail, gv_url, gv_seq,
         gv_ins, gv_upd, gv_same, gt_matnr, gt_err.

  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0034'
     AND sele_key  = 'INPLANT'
     AND rec_no    = '00000001'.
  IF sy-subrc = 0.
    CONDENSE lv_val NO-GAPS.
    IF lv_val IS NOT INITIAL AND strlen( lv_val ) <= 4.
      gv_plant = lv_val.
    ENDIF.
  ENDIF.

  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO gv_mail
   WHERE bukrs     = p_werks
     AND sele_func = 'ZCNMMR0034'
     AND sele_key  = 'INMAILINFO'
     AND rec_no    = '00000001'.
  IF sy-subrc <> 0.
    CLEAR gv_mail.
  ENDIF.
  SHIFT gv_mail LEFT DELETING LEADING space.
  SHIFT gv_mail RIGHT DELETING TRAILING space.

  SELECT MAX( seq )
    FROM zcnmmt0034log
    INTO gv_seq.

  WRITE: / '动力工厂', p_werks, '能源工厂', gv_plant, '日期', p_datum.

  IF gv_plant IS INITIAL.
    CONCATENATE '动力工厂' p_werks '未配置能源工厂(INPLANT)'
      INTO lv_txt SEPARATED BY space.
*& 未配置能源工厂，记日志
    PERFORM frm_log USING '' '' '' 'E001' lv_txt.
*& 收尾后退出
    PERFORM frm_end.
    RETURN.
  ENDIF.

*& 散件包来自最新推送批次。组件物料等取完去重后再核对
  PERFORM frm_comp.
  IF gt_err IS NOT INITIAL.
    PERFORM frm_end.
    RETURN.
  ENDIF.
  IF gt_matnr IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E003' '没有预留'.
    PERFORM frm_end.
    RETURN.
  ENDIF.

*& 价格地址：ZCNURLCONF，FUNCD = PIR_PRICE，SYSID = 当前系统，DEACTIVE 空
  CLEAR ls_conf.
  SELECT SINGLE *
    INTO ls_conf
    FROM zcnurlconf
    WHERE funcd    = 'PIR_PRICE'
      AND sysid    = sy-sysid
      AND deactive = ''.
  gv_url = ls_conf-url.
  CONDENSE gv_url NO-GAPS.
  IF gv_url IS INITIAL.
*& 未配置接口地址，记日志
    PERFORM frm_log USING '' '' '' 'E002'
      '接口地址未配置(ZCNURLCONF FUNCD=PIR_PRICE，SYSID=当前系统，DEACTIVE空)，停止调用'.
*& 收尾后退出
    PERFORM frm_end.
    RETURN.
  ENDIF.

*& 调接口，按物料判断写不写价格
  PERFORM frm_call.
*& 有报错发邮件，并输出结果
  PERFORM frm_end.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_comp
*&---------------------------------------------------------------------*
*& 每个散件包取最新推送。清单用屏幕动力工厂、日期有效的最大备选。屏幕物料最后按内部号核对
*&---------------------------------------------------------------------*
FORM frm_comp.

  TYPES: BEGIN OF ty_log,
           zpackage TYPE matnr,
           werks    TYPE werks_d,
           ztsqr    TYPE zcnppt0024-ztsqr,
           ztssj    TYPE zcnppt0024-ztssj,
         END OF ty_log,
         BEGIN OF ty_pkg,
           zpackage TYPE matnr,
           werks    TYPE werks_d,
         END OF ty_pkg,
         BEGIN OF ty_alt,
           stlal TYPE stlal,
           stlnr TYPE stnum,
         END OF ty_alt,
         BEGIN OF ty_res,
           rsnum TYPE rsnum,
           rspos TYPE rspos,
           bdter TYPE bdter,
           aufnr TYPE aufnr,
         END OF ty_res,
         BEGIN OF ty_key,
           rsnum TYPE rsnum,
         END OF ty_key,
         BEGIN OF ty_auf,
           aufnr TYPE aufnr,
         END OF ty_auf,
         BEGIN OF ty_item,
           idnrk TYPE idnrk,
           menge TYPE kmpmg,
           meins TYPE meins,
         END OF ty_item,
         BEGIN OF ty_ps,
           psmng TYPE afpo-psmng,
         END OF ty_ps.

  DATA: lt_log   TYPE STANDARD TABLE OF ty_log,
        ls_log   TYPE ty_log,
        lt_alt   TYPE STANDARD TABLE OF ty_alt,
        ls_alt   TYPE ty_alt,
        lt_pkg   TYPE STANDARD TABLE OF ty_pkg,
        ls_pkg   TYPE ty_pkg,
        lt_scr   TYPE STANDARD TABLE OF matnr,
        lt_res   TYPE STANDARD TABLE OF ty_res,
        ls_res   TYPE ty_res,
        lt_key   TYPE STANDARD TABLE OF ty_key,
        ls_key   TYPE ty_key,
        lt_auf   TYPE STANDARD TABLE OF ty_auf,
        ls_auf   TYPE ty_auf,
        lt_item  TYPE STANDARD TABLE OF ty_item,
        lt_stb   TYPE STANDARD TABLE OF stpox,
        ls_stb   TYPE stpox,
        lt_ps    TYPE STANDARD TABLE OF ty_ps,
        lv_stlal TYPE stlal,
        lv_stlnr TYPE stnum,
        lv_n     TYPE i,
        lv_txt   TYPE string,
        lv_show  TYPE string,
        lv_wrk   TYPE string,
        lv_rs    TYPE string,
        lv_in    TYPE matnr,
        BEGIN OF ls_ex,
          matnr TYPE c LENGTH 40,
        END OF ls_ex,
        lt_ex LIKE STANDARD TABLE OF ls_ex.

*& 每个散件包取自己最新的推送。日志和清单都用屏幕动力工厂。
  SELECT matnr_k AS zpackage, werks, ztsqr, ztssj
    FROM zcnppt0024
    INTO TABLE @lt_log
   WHERE matnr_k <> @space
     AND werks = @p_werks.
  IF lt_log IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E003' '没有预留'.
    RETURN.
  ENDIF.
  SORT lt_log BY zpackage ztsqr DESCENDING ztssj DESCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_log COMPARING zpackage.
  CLEAR lt_pkg.
  LOOP AT lt_log INTO ls_log.
    ls_pkg-zpackage = ls_log-zpackage.
    ls_pkg-werks    = ls_log-werks.
    APPEND ls_pkg TO lt_pkg.
  ENDLOOP.

  LOOP AT lt_pkg INTO ls_pkg.
    CLEAR: lv_stlal, lv_stlnr, lt_alt, lt_res, lt_key, lt_auf, lt_item, lt_stb, lt_ps.
    lv_show = ls_pkg-zpackage.
    CONDENSE lv_show NO-GAPS.
    lv_wrk = ls_pkg-werks.
    CONDENSE lv_wrk NO-GAPS.

*& 屏幕动力工厂上、屏幕日期有效期内，备选 BOM 最大的一版
    SELECT mast~stlal, mast~stlnr
      FROM mast
      INNER JOIN stko
        ON  stko~stlty = 'M'
        AND stko~stlnr = mast~stlnr
        AND stko~stlal = mast~stlal
      INTO TABLE @lt_alt
     WHERE mast~matnr = @ls_pkg-zpackage
       AND mast~werks = @ls_pkg-werks
       AND mast~stlan = '1'
       AND stko~datuv <= @p_datum.
    SORT lt_alt BY stlal DESCENDING.
    READ TABLE lt_alt INTO ls_alt INDEX 1.
    IF sy-subrc <> 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '没有预留'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E003' lv_txt.
      CLEAR gt_matnr.
      RETURN.
    ENDIF.
    lv_stlal = ls_alt-stlal.
    lv_stlnr = ls_alt-stlnr.

    SELECT rsnum rspos bdter aufnr
      FROM resb
      INTO TABLE lt_res
     WHERE stlnr = lv_stlnr
       AND xloek = space.
    LOOP AT lt_res INTO ls_res.
      IF ls_res-rsnum IS INITIAL.
        CONTINUE.
      ENDIF.
      READ TABLE lt_key WITH KEY rsnum = ls_res-rsnum
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        ls_key-rsnum = ls_res-rsnum.
        APPEND ls_key TO lt_key.
      ENDIF.
      IF ls_res-aufnr IS NOT INITIAL.
        READ TABLE lt_auf WITH KEY aufnr = ls_res-aufnr
          TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          ls_auf-aufnr = ls_res-aufnr.
          APPEND ls_auf TO lt_auf.
        ENDIF.
      ENDIF.
    ENDLOOP.
    DESCRIBE TABLE lt_key LINES lv_n.
    IF lv_n = 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '没有预留'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E003' lv_txt.
      CLEAR gt_matnr.
      RETURN.
    ENDIF.
    IF lv_n > 1.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk '预留不唯一'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E004' lv_txt.
      CLEAR gt_matnr.
      RETURN.
    ENDIF.

    SELECT stpo~idnrk stpo~menge stpo~meins
      FROM stpo
      INNER JOIN stas
        ON  stas~stlty = stpo~stlty
        AND stas~stlnr = stpo~stlnr
        AND stas~stlkn = stpo~stlkn
      INTO TABLE lt_item
     WHERE stas~stlty = 'M'
       AND stas~stlnr = lv_stlnr
       AND stas~stlal = lv_stlal
       AND stpo~idnrk <> space.

    CALL FUNCTION 'CS_BOM_EXPL_MAT_V2'
      EXPORTING
        capid                 = 'PP01'
        datuv                 = p_datum
        mehrs                 = 'X'
        mtnrv                 = ls_pkg-zpackage
        stlan                 = '1'
        stlal                 = lv_stlal
        werks                 = ls_pkg-werks
      TABLES
        stb                   = lt_stb
      EXCEPTIONS
        alt_not_found         = 1
        call_invalid          = 2
        material_not_found    = 3
        missing_authorization = 4
        no_bom_found          = 5
        no_plant_data         = 6
        no_suitable_bom_found = 7
        conversion_error      = 8
        OTHERS                = 9.
    IF sy-subrc <> 0.
      CONCATENATE '散件包' lv_show '工厂' lv_wrk 'BOM展开失败'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E005' lv_txt.
      CLEAR gt_matnr.
      RETURN.
    ENDIF.
    LOOP AT lt_stb INTO ls_stb.
      IF ls_stb-idnrk IS INITIAL.
        CONTINUE.
      ENDIF.
      CLEAR lv_in.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = ls_stb-idnrk
        IMPORTING
          output = lv_in
        EXCEPTIONS
          OTHERS = 1.
      IF sy-subrc <> 0 OR lv_in IS INITIAL.
        lv_in = ls_stb-idnrk.
      ENDIF.
      IF lv_in IS NOT INITIAL.
        APPEND lv_in TO gt_matnr.
      ENDIF.
    ENDLOOP.

    READ TABLE lt_key INTO ls_key INDEX 1.
    lv_rs = ls_key-rsnum.
    CONDENSE lv_rs NO-GAPS.
    IF lt_auf IS NOT INITIAL.
      SELECT psmng
        FROM afpo
        INTO TABLE lt_ps
        FOR ALL ENTRIES IN lt_auf
       WHERE aufnr = lt_auf-aufnr.
    ENDIF.
    DESCRIBE TABLE lt_ps LINES lv_n.
    IF lv_n > 1.
      CONCATENATE '散件包' lv_show '预留' lv_rs '一条预留多条订单'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls_pkg-zpackage '' '' 'E004' lv_txt.
      CLEAR gt_matnr.
      RETURN.
    ENDIF.
  ENDLOOP.

  SORT gt_matnr.
  DELETE ADJACENT DUPLICATES FROM gt_matnr.

  SELECT matnr
    FROM zmatfrven
    INTO TABLE lt_ex
   WHERE werks = p_werks
     AND sele_func = 'MATFRVEN'.
  LOOP AT lt_ex INTO ls_ex.
    CLEAR lv_in.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = ls_ex-matnr
      IMPORTING
        output = lv_in
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc = 0 AND lv_in IS NOT INITIAL.
      DELETE gt_matnr WHERE table_line = lv_in.
    ENDIF.
  ENDLOOP.

*& 屏幕组件物料放在最后核对。先转成内部号，再按内部号留下。
  IF s_matnr[] IS NOT INITIAL.
    CLEAR lt_scr.
    LOOP AT s_matnr.
      IF s_matnr-sign <> 'I' OR s_matnr-option <> 'EQ'.
        CONTINUE.
      ENDIF.
      CLEAR lv_in.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input  = s_matnr-low
        IMPORTING
          output = lv_in
        EXCEPTIONS
          OTHERS = 1.
      IF sy-subrc <> 0 OR lv_in IS INITIAL.
        lv_in = s_matnr-low.
      ENDIF.
      READ TABLE gt_matnr WITH KEY table_line = lv_in
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        lv_show = s_matnr-low.
        CONDENSE lv_show NO-GAPS.
        CONCATENATE '组件物料' lv_show '不在清单内'
          INTO lv_txt SEPARATED BY space.
        PERFORM frm_log USING lv_in '' '' 'E003' lv_txt.
        CLEAR gt_matnr.
        RETURN.
      ENDIF.
      APPEND lv_in TO lt_scr.
    ENDLOOP.
    SORT lt_scr.
    DELETE ADJACENT DUPLICATES FROM lt_scr.
    LOOP AT gt_matnr INTO lv_in.
      READ TABLE lt_scr WITH KEY table_line = lv_in
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        DELETE gt_matnr.
      ENDIF.
    ENDLOOP.
    IF gt_matnr IS INITIAL.
      PERFORM frm_log USING '' '' '' 'E003' '组件物料不在清单内'.
      RETURN.
    ENDIF.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_end
*&---------------------------------------------------------------------*
*& 收尾：有报错才发邮件，屏幕上写出写入和报错条数
*&---------------------------------------------------------------------*
FORM frm_end.

  DATA lv_cnt TYPE i.

  IF gt_err IS NOT INITIAL.
    PERFORM frm_mail.
  ENDIF.

  DESCRIBE TABLE gt_err LINES lv_cnt.
  WRITE: / '写入', gv_ins, '更新', gv_upd, '未变化', gv_same, '报错', lv_cnt.

  IF gt_err IS INITIAL.
    MESSAGE '取价完成' TYPE 'S'.
  ELSE.
    MESSAGE '取价有报错，请看清单' TYPE 'S' DISPLAY LIKE 'E'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_log
*&---------------------------------------------------------------------*
*& 写一条日志到 ZCNMMT0034LOG，功能固定 INT，同时在屏幕打出这行字
*&---------------------------------------------------------------------*
FORM frm_log USING iv_matnr TYPE matnr
                   iv_ekorg TYPE ekorg
                   iv_lifnr TYPE lifnr
                   iv_no    TYPE char20
                   iv_msg   TYPE string.

  DATA: ls   TYPE zcnmmt0034log,
        lv_n TYPE n LENGTH 10.

  lv_n = gv_seq.
  lv_n = lv_n + 1.
  gv_seq = lv_n.

  ls-mandt  = sy-mandt.
  ls-seq    = gv_seq.
  ls-zfunc  = 'INT'.
  ls-matnr  = iv_matnr.
  ls-werks  = gv_plant.
  ls-ekorg  = iv_ekorg.
  ls-lifnr  = iv_lifnr.
  ls-datum  = sy-datum.
  ls-uzeit  = sy-uzeit.
  ls-zmsgno = iv_no.
  ls-zmsg   = iv_msg.
  IF strlen( iv_msg ) > 255.
    ls-zmsg = iv_msg(255).
  ENDIF.

  INSERT zcnmmt0034log FROM ls.
  APPEND iv_msg TO gt_err.
  WRITE: / ls-zmsg.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_call
*&---------------------------------------------------------------------*
*& 组请求、调接口、按物料判断：一条有效价写入，两条价只记日志
*&---------------------------------------------------------------------*
FORM frm_call.

  DATA: lv_json   TYPE string,
        lv_resp   TYPE string,
        lv_err    TYPE string,
        lv_code   TYPE i,
        lv_m      TYPE matnr,
        lv_in     TYPE matnr,
        lv_back   TYPE string,
        lv_res    TYPE string,
        lv_msg    TYPE string,
        lv_no     TYPE char20,
        lv_ok     TYPE c,
        lv_bad    TYPE c,
        lv_n      TYPE i,
        lv_p      TYPE i,
        lv_txt    TYPE string,
        lv_code_c TYPE char10,
        lv_mat    TYPE string,
        ls_req    TYPE ty_req,
        ls_ri     TYPE ty_req_item,
        ls_rsp    TYPE ty_rsp,
        ls_js     TYPE ty_js,
        ls_one    TYPE ty_js,
        ls_pr     TYPE zcnmmt0034,
        lt_hit    TYPE ty_js_t,
        lt_one    TYPE ty_js_t,
        lt_ok     TYPE tt_price,
        lo_http   TYPE REF TO if_http_client,
        lx        TYPE REF TO cx_root,
        lv_src    TYPE string,
        lv_attr   TYPE string,
        lv_typ    TYPE string,
        lv_del    TYPE string,
        lv_dat    TYPE string,
        lt_all    TYPE ty_js_t,
        lv_off    TYPE i,
        lv_chk    TYPE string,
        lv_base   TYPE string,
        lv_purl   TYPE string,
        lv_lim    TYPE string,
        lv_day    TYPE string,
        lv_ymd    TYPE char8,
        lv_ofs    TYPE string,
        lv_offn   TYPE i,
        lv_cnt    TYPE i,
        lv_outm   TYPE char18,
        ls_body   TYPE ty_body,
        ls_row    TYPE ty_row,
        lt_map    TYPE /ui2/cl_json=>name_mappings,
        ls_map    LIKE LINE OF lt_map.

  CALL FUNCTION 'GUID_CREATE'
    IMPORTING
      ev_guid_32 = gv_reqid.
  WRITE: / '请求号', gv_reqid.

  ls_req-request_id = gv_reqid.
  LOOP AT gt_matnr INTO lv_m.
    CLEAR ls_ri.
    ls_ri-matnr = lv_m.
    ls_ri-plant = gv_plant.
    ls_ri-date  = p_datum.
    APPEND ls_ri TO ls_req-item.
  ENDLOOP.

*& 请求仍带物料、工厂、日期、请求号。只调 PIR_PRICE 这一个地址
  CALL METHOD /ui2/cl_json=>serialize
    EXPORTING
      data        = ls_req
      compress    = space
      pretty_name = /ui2/cl_json=>pretty_mode-camel_case
    RECEIVING
      r_json      = lv_json.

*& 一个物料一次请求，过滤物料、工厂。最多 5 页，内容和上一页一样就停
  lv_base = gv_url.
  CONDENSE lv_base NO-GAPS.
  lv_lim = '100'.
  lv_ymd = p_datum.
  CONCATENATE lv_ymd(4) '-' lv_ymd+4(2) '-' lv_ymd+6(2) INTO lv_day.

  LOOP AT gt_matnr INTO lv_m.
    CLEAR lv_outm.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
      EXPORTING
        input  = lv_m
      IMPORTING
        output = lv_outm.
    lv_mat = lv_outm.
    CONDENSE lv_mat NO-GAPS.
    lv_offn = 0.
    CLEAR lv_back.

  DO 5 TIMES.
    lv_ofs = lv_offn.
    CONDENSE lv_ofs NO-GAPS.
    IF lv_base CS '?'.
      CONCATENATE lv_base
        '&PAGE[LIMIT]=' lv_lim
        '&PAGE[OFFSET]=' lv_ofs
        '&filter[plant]=' gv_plant
        '&filter[material_number]=' lv_mat
        '&filter[validity_start_date_of_the_condition_record][LT]=' lv_day
        '&filter[validity_end_date_of_the_condition_record][GT]=' lv_day
        INTO lv_purl.
    ELSE.
      CONCATENATE lv_base
        '?PAGE[LIMIT]=' lv_lim
        '&PAGE[OFFSET]=' lv_ofs
        '&filter[plant]=' gv_plant
        '&filter[material_number]=' lv_mat
        '&filter[validity_start_date_of_the_condition_record][LT]=' lv_day
        '&filter[validity_end_date_of_the_condition_record][GT]=' lv_day
        INTO lv_purl.
    ENDIF.

    CLEAR lo_http.
    CALL METHOD cl_http_client=>create_by_url
      EXPORTING
        url                = lv_purl
      IMPORTING
        client             = lo_http
      EXCEPTIONS
        argument_not_found = 1
        plugin_not_active  = 2
        internal_error     = 3
        OTHERS             = 4.
    IF sy-subrc <> 0 OR lo_http IS INITIAL.
      PERFORM frm_log USING lv_m '' '' 'E004' 'HTTP客户端创建失败，未调用接口'.
      EXIT.
    ENDIF.

    lo_http->request->set_method( if_http_entity=>co_request_method_get ).

    lo_http->send(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        OTHERS                     = 3 ).
    IF sy-subrc <> 0.
      lo_http->get_last_error( IMPORTING message = lv_err ).
      lo_http->close( ).
      CONCATENATE '接口发送失败' lv_err INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_m '' '' 'E004' lv_txt.
      EXIT.
    ENDIF.

    lo_http->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed     = 3
        OTHERS                     = 4 ).
    IF sy-subrc <> 0.
      lo_http->get_last_error( IMPORTING message = lv_err ).
      lo_http->close( ).
      CONCATENATE '接口接收失败' lv_err INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_m '' '' 'E004' lv_txt.
      EXIT.
    ENDIF.

    lo_http->response->get_status( IMPORTING code = lv_code ).
    CLEAR lv_resp.
    lv_resp = lo_http->response->get_cdata( ).
    lo_http->close( ).
    IF lv_code < 200 OR lv_code > 299 OR lv_resp IS INITIAL.
      lv_code_c = lv_code.
      CONDENSE lv_code_c NO-GAPS.
      CONCATENATE '接口调用失败' lv_code_c INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_m '' '' 'E004' lv_txt.
      EXIT.
    ENDIF.

    IF lv_offn > 0 AND lv_resp = lv_back.
      EXIT.
    ENDIF.
    lv_back = lv_resp.

    CLEAR lv_chk.
    FIND '"success"' IN lv_resp MATCH OFFSET lv_off.
    IF sy-subrc = 0.
      lv_chk = lv_resp+lv_off(30).
      CONDENSE lv_chk NO-GAPS.
    ENDIF.
    IF lv_chk NS '"success":true'.
      PERFORM frm_log USING lv_m '' '' 'E004' '接口返回失败'.
      EXIT.
    ENDIF.
    CLEAR lv_chk.
    FIND '"code"' IN lv_resp MATCH OFFSET lv_off.
    IF sy-subrc = 0.
      lv_chk = lv_resp+lv_off(40).
      CONDENSE lv_chk NO-GAPS.
    ENDIF.
    IF lv_chk NS '"code":"ESB-0000"'.
      PERFORM frm_log USING lv_m '' '' 'E004' '接口返回失败'.
      EXIT.
    ENDIF.

    CLEAR: ls_body, lt_map.
    ls_map-abap = 'WAERS'.
    ls_map-json = 'rate_unit_currency_or_percentage'.
    INSERT ls_map INTO TABLE lt_map.
    ls_map-abap = 'DATE_FROM'.
    ls_map-json = 'validity_start_date_of_the_condition_record'.
    INSERT ls_map INTO TABLE lt_map.
    ls_map-abap = 'DATE_TO'.
    ls_map-json = 'validity_end_date_of_the_condition_record'.
    INSERT ls_map INTO TABLE lt_map.
    CALL METHOD /ui2/cl_json=>deserialize
      EXPORTING
        json             = lv_resp
        pretty_name      = /ui2/cl_json=>pretty_mode-low_case
        name_mappings    = lt_map
      CHANGING
        data             = ls_body.

    CLEAR lv_cnt.
    LOOP AT ls_body-data-result-data INTO ls_row.
      lv_cnt = lv_cnt + 1.
      lv_typ = ls_row-attributes-condition_type.
      lv_del = ls_row-attributes-caspian_delete_flag.
      TRANSLATE lv_typ TO UPPER CASE.
      CONDENSE lv_del NO-GAPS.
      TRANSLATE lv_del TO UPPER CASE.

      CLEAR ls_js.
      ls_js-matnr = ls_row-attributes-material_number.
      ls_js-plant = ls_row-attributes-plant.
      ls_js-net_price = ls_row-attributes-price.
      ls_js-currency = ls_row-attributes-waers.
      ls_js-price_unit = ls_row-attributes-condition_pricing_unit.
      ls_js-unit = ls_row-attributes-condition_unit.
      ls_js-lifnr = ls_row-attributes-vendors_account_number.
      ls_js-ekorg = ls_row-attributes-purchasing_organization.
      CONDENSE ls_js-lifnr NO-GAPS.
      CONDENSE ls_js-ekorg NO-GAPS.
      TRANSLATE ls_js-ekorg TO UPPER CASE.
      lv_dat = ls_row-attributes-date_from.
      IF lv_dat CS 'T'.
        lv_dat = lv_dat(10).
      ENDIF.
      ls_js-datef = lv_dat.
      lv_dat = ls_row-attributes-date_to.
      IF lv_dat CS 'T'.
        lv_dat = lv_dat(10).
      ENDIF.
      ls_js-datet = lv_dat.
      ls_js-result = 'SUCCESS'.

      CONDENSE ls_js-plant NO-GAPS.
      TRANSLATE ls_js-plant TO UPPER CASE.
      CLEAR ls_js-matnr_i.
      IF strlen( ls_js-matnr ) BETWEEN 1 AND 18.
        lv_in = ls_js-matnr.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input  = lv_in
          IMPORTING
            output = ls_js-matnr_i
          EXCEPTIONS
            OTHERS = 1.
        IF sy-subrc <> 0.
          CLEAR ls_js-matnr_i.
        ENDIF.
      ENDIF.
      IF lv_typ <> 'PB00' OR lv_del = 'Y'
         OR ls_js-plant <> gv_plant
         OR ls_js-matnr_i IS INITIAL.
        CONTINUE.
      ENDIF.
      READ TABLE gt_matnr WITH KEY table_line = ls_js-matnr_i
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      APPEND ls_js TO lt_all.
    ENDLOOP.

    IF lv_cnt < 100.
      EXIT.
    ENDIF.
    lv_offn = lv_offn + 100.
  ENDDO.
  ENDLOOP.

  LOOP AT gt_matnr INTO lv_m.
    CLEAR lt_hit.
    LOOP AT lt_all INTO ls_js WHERE matnr_i = lv_m.
      APPEND ls_js TO lt_hit.
    ENDLOOP.
    IF lt_hit IS INITIAL.
      lv_bad = 'X'.
      lv_mat = lv_m.
      CONDENSE lv_mat NO-GAPS.
      CONCATENATE '物料' lv_mat '工厂' gv_plant '没有有效价格'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_m '' '' 'E007' lv_txt.
      CONTINUE.
    ENDIF.
    DESCRIBE TABLE lt_hit LINES lv_n.
    IF lv_n >= 2.
      lv_mat = lv_m.
      CONDENSE lv_mat NO-GAPS.
      CONCATENATE '物料' lv_mat '工厂' gv_plant '有多条价格，不写价格表'
        INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING lv_m '' '' 'E006' lv_txt.
      CONTINUE.
    ENDIF.
*& 唯一性：物料、工厂、采购组织、供应商。同一组多条则排除
    SORT lt_hit BY matnr_i plant ekorg lifnr.
    CLEAR ls_one.
    LOOP AT lt_hit INTO ls_js.
      IF ls_one-matnr_i IS INITIAL
         OR ls_js-plant <> ls_one-plant
         OR ls_js-ekorg <> ls_one-ekorg
         OR ls_js-lifnr <> ls_one-lifnr.
        IF ls_one-matnr_i IS NOT INITIAL.
          PERFORM frm_key USING ls_one lt_one CHANGING lt_ok.
        ENDIF.
        CLEAR lt_one.
        ls_one = ls_js.
      ENDIF.
      APPEND ls_js TO lt_one.
    ENDLOOP.
    IF ls_one-matnr_i IS NOT INITIAL.
      PERFORM frm_key USING ls_one lt_one CHANGING lt_ok.
    ENDIF.
  ENDLOOP.

  LOOP AT lt_ok INTO ls_pr.
    PERFORM frm_save USING ls_pr.
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_key
*&---------------------------------------------------------------------*
*& 物料、工厂、采购组织、供应商相同的多条价格排除并报错，一条则继续检查
*&---------------------------------------------------------------------*
FORM frm_key USING is TYPE ty_js
                   it TYPE ty_js_t
             CHANGING ct TYPE tt_price.

  DATA: lv_n   TYPE i,
        ls_js  TYPE ty_js,
        ls_pr  TYPE zcnmmt0034,
        lv_msg TYPE string,
        lv_no  TYPE char20,
        lv_ok  TYPE c,
        lv_txt TYPE string,
        lv_mat TYPE string,
        lv_ven TYPE string,
        lv_org TYPE string,
        lv_eko TYPE ekorg,
        lv_lif TYPE lifnr.

  DESCRIBE TABLE it LINES lv_n.
  lv_mat = is-matnr.
  CONDENSE lv_mat NO-GAPS.
  lv_ven = is-lifnr.
  CONDENSE lv_ven NO-GAPS.
  lv_org = is-ekorg.
  CONDENSE lv_org NO-GAPS.
  lv_eko = lv_org.
  lv_lif = lv_ven.
  IF lv_n >= 2.
    CONCATENATE '物料' lv_mat '工厂' is-plant
                '采购组织' lv_org '供应商' lv_ven
                '有多条价格，不写价格表'
      INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING is-matnr_i lv_eko lv_lif 'E006' lv_txt.
    RETURN.
  ENDIF.

  READ TABLE it INDEX 1 INTO ls_js.
  PERFORM frm_one USING ls_js
                  CHANGING ls_pr lv_msg lv_no lv_ok.
  IF lv_ok = 'X'.
    APPEND ls_pr TO ct.
  ELSE.
    PERFORM frm_log USING is-matnr_i ls_pr-ekorg ls_pr-lifnr lv_no lv_msg.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_one
*&---------------------------------------------------------------------*
*& 检查接口返回的一行：工厂、供应商、采购组织、价格、有效期都合法才算可写
*&---------------------------------------------------------------------*
FORM frm_json_val USING iv_json TYPE string
                        iv_name TYPE string
                  CHANGING cv_val TYPE string.

  DATA: lv_key  TYPE string,
        lv_pos  TYPE i,
        lv_rest TYPE string,
        lv_ch   TYPE c LENGTH 1.

  CLEAR cv_val.
  CONCATENATE '"' iv_name '"' INTO lv_key.
  FIND lv_key IN iv_json MATCH OFFSET lv_pos.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  lv_rest = iv_json+lv_pos.
  SHIFT lv_rest LEFT BY strlen( lv_key ) PLACES.
  SHIFT lv_rest LEFT DELETING LEADING space.
  IF strlen( lv_rest ) > 0 AND lv_rest(1) = ':'.
    SHIFT lv_rest LEFT BY 1 PLACES.
  ENDIF.
  SHIFT lv_rest LEFT DELETING LEADING space.
  IF strlen( lv_rest ) >= 4 AND lv_rest(4) = 'null'.
    RETURN.
  ENDIF.
  IF strlen( lv_rest ) > 0 AND lv_rest(1) = '"'.
    SHIFT lv_rest LEFT BY 1 PLACES.
    FIND '"' IN lv_rest MATCH OFFSET lv_pos.
    IF sy-subrc = 0.
      cv_val = lv_rest(lv_pos).
    ENDIF.
    RETURN.
  ENDIF.
  DO 40 TIMES.
    IF lv_rest IS INITIAL.
      EXIT.
    ENDIF.
    lv_ch = lv_rest(1).
    IF lv_ch CA '0123456789.-'.
      CONCATENATE cv_val lv_ch INTO cv_val.
      IF strlen( lv_rest ) <= 1.
        CLEAR lv_rest.
      ELSE.
        SHIFT lv_rest LEFT BY 1 PLACES.
      ENDIF.
    ELSE.
      EXIT.
    ENDIF.
  ENDDO.

ENDFORM.

FORM frm_one USING is    TYPE ty_js
             CHANGING cs    TYPE zcnmmt0034
                      cv_msg TYPE string
                      cv_no  TYPE char20
                      cv_ok  TYPE c.

  DATA: lv     TYPE string,
        lv_in  TYPE lifnr,
        lv_lif TYPE lifnr,
        lv_p   TYPE p LENGTH 15 DECIMALS 5,
        lv_dec TYPE i,
        lv_ok  TYPE c,
        lv_out TYPE datum,
        lv_who TYPE string,
        lv_mat TYPE string,
        lv_ven TYPE string.

  CLEAR: cs, cv_msg, cv_no, cv_ok.
  cs-mandt = sy-mandt.
  cs-matnr = is-matnr_i.
  cs-werks = gv_plant.
  cs-dlwrk = p_werks.

  lv_mat = cs-matnr.
  CONDENSE lv_mat NO-GAPS.
  CONCATENATE '物料' lv_mat '工厂' gv_plant INTO lv_who SEPARATED BY space.

  lv = is-plant.
  CONDENSE lv NO-GAPS.
  IF lv IS NOT INITIAL AND lv <> gv_plant.
    cv_no = 'E005'.
    CONCATENATE lv_who '返回工厂与能源工厂不一致，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.

  lv = is-lifnr.
  CONDENSE lv NO-GAPS.
  IF lv IS INITIAL OR strlen( lv ) > 10.
    cv_no = 'E008'.
    CONCATENATE lv_who '接口未返回供应商，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.

  lv_in = lv.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_in
    IMPORTING
      output = lv_lif.
  cs-lifnr = lv_lif.

  lv_ven = lv_lif.
  CONDENSE lv_ven NO-GAPS.
  CONCATENATE '物料' lv_mat '供应商' lv_ven '工厂' gv_plant
    INTO lv_who SEPARATED BY space.

  lv = is-ekorg.
  CONDENSE lv NO-GAPS.
  TRANSLATE lv TO UPPER CASE.
  IF lv IS INITIAL OR strlen( lv ) > 4.
    cv_no = 'E008'.
    CONCATENATE lv_who '接口未返回采购组织，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-ekorg = lv.

  PERFORM frm_dec USING is-net_price
                  CHANGING lv_p lv_dec lv_ok.
  IF lv_ok <> 'X' OR lv_dec > 5.
    cv_no = 'E011'.
    CONCATENATE lv_who '净价不合法，不写价格表' is-message
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-netpr = lv_p.

  lv = is-currency.
  CONDENSE lv NO-GAPS.
  TRANSLATE lv TO UPPER CASE.
  IF lv IS INITIAL OR strlen( lv ) > 5.
    cv_no = 'E011'.
    CONCATENATE lv_who '货币不合法，不写价格表' INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-waers = lv.

  PERFORM frm_dec USING is-price_unit
                  CHANGING lv_p lv_dec lv_ok.
  IF lv_ok <> 'X' OR lv_dec <> 0 OR lv_p <= 0 OR lv_p > 99999.
    cv_no = 'E011'.
    CONCATENATE lv_who '价格单位必须大于0，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-peinh = lv_p.

  lv = is-unit.
  CONDENSE lv NO-GAPS.
  TRANSLATE lv TO UPPER CASE.
  IF lv IS INITIAL OR strlen( lv ) > 3.
    cv_no = 'E011'.
    CONCATENATE lv_who '单位不合法，不写价格表' INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-meins = lv.

  PERFORM frm_dat USING is-datef
                  CHANGING lv_out lv_ok.
  IF lv_ok <> 'X'.
    cv_no = 'E011'.
    CONCATENATE lv_who '有效期从不合法，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-datef = lv_out.

  PERFORM frm_dat USING is-datet
                  CHANGING lv_out lv_ok.
  IF lv_ok <> 'X'.
    cv_no = 'E011'.
    CONCATENATE lv_who '有效期到不合法，不写价格表'
      INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  IF cs-datef > lv_out
     OR p_datum <= cs-datef
     OR p_datum >= lv_out.
    cv_no = 'E007'.
    CONCATENATE lv_who '没有有效价格' INTO cv_msg SEPARATED BY space.
    RETURN.
  ENDIF.
  cs-datet = lv_out.
  cv_ok = 'X'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_dat
*&---------------------------------------------------------------------*
*& 把接口日期文本转成 SAP 日期
*&---------------------------------------------------------------------*
FORM frm_dat USING iv TYPE string
             CHANGING cv    TYPE datum
                      cv_ok TYPE c.

  DATA: lv TYPE string,
        ld TYPE datum.

  CLEAR: cv, cv_ok.
  lv = iv.
  REPLACE ALL OCCURRENCES OF '-' IN lv WITH ''.
  REPLACE ALL OCCURRENCES OF '/' IN lv WITH ''.
  CONDENSE lv NO-GAPS.
  IF strlen( lv ) <> 8.
    RETURN.
  ENDIF.
  ld = lv.
  CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
    EXPORTING
      date                      = ld
    EXCEPTIONS
      plausibility_check_failed = 1
      OTHERS                    = 2.
  IF sy-subrc = 0.
    cv = ld.
    cv_ok = 'X'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_dec
*&---------------------------------------------------------------------*
*& 把接口里的价格、价格单位从文本转成数字，并记下小数位数
*&---------------------------------------------------------------------*
FORM frm_dec USING iv TYPE string
             CHANGING cv     TYPE p
                      cv_dec TYPE i
                      cv_ok  TYPE c.

  DATA: t     TYPE string,
        a     TYPE string,
        b     TYPE string,
        n     TYPE i,
        p_int TYPE p LENGTH 15 DECIMALS 0,
        p_frc TYPE p LENGTH 15 DECIMALS 5,
        p_out TYPE p LENGTH 15 DECIMALS 5.

  CLEAR: cv, cv_dec, cv_ok.
  t = iv.
  CONDENSE t NO-GAPS.
  IF t IS INITIAL OR t CN '0123456789.' OR t NA '0123456789'.
    RETURN.
  ENDIF.
  FIND ALL OCCURRENCES OF '.' IN t MATCH COUNT n.
  IF n > 1.
    RETURN.
  ENDIF.
  SPLIT t AT '.' INTO a b.
  IF a IS INITIAL.
    a = '0'.
  ENDIF.
  cv_dec = strlen( b ).
  IF strlen( a ) > 9 OR cv_dec > 5.
    RETURN.
  ENDIF.
  IF b IS NOT INITIAL AND b CN '0123456789'.
    RETURN.
  ENDIF.
  p_int = a.
  p_out = p_int.
  IF b IS NOT INITIAL.
    p_frc = b.
    DO cv_dec TIMES.
      p_frc = p_frc / 10.
    ENDDO.
    p_out = p_out + p_frc.
  ENDIF.
  cv = p_out.
  cv_ok = 'X'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_save
*&---------------------------------------------------------------------*
*& 按物料、工厂、采购组织、供应商写入或更新价格表，内容相同则不更新
*&---------------------------------------------------------------------*
FORM frm_save USING is TYPE zcnmmt0034.

  DATA: ls     TYPE zcnmmt0034,
        lo     TYPE zcnmmt0034,
        lv     TYPE string,
        lv_mat TYPE string,
        lv_ven TYPE string,
        lv_txt TYPE string.

  ls = is.
  ls-mandt = sy-mandt.
  lv_mat = ls-matnr.
  CONDENSE lv_mat NO-GAPS.
  lv_ven = ls-lifnr.
  CONDENSE lv_ven NO-GAPS.
  CONCATENATE '物料' lv_mat '供应商' lv_ven '工厂' ls-werks
    INTO lv SEPARATED BY space.

  SELECT SINGLE *
    FROM zcnmmt0034
    INTO lo
   WHERE matnr = ls-matnr
     AND werks = ls-werks
     AND dlwrk = ls-dlwrk
     AND ekorg = ls-ekorg
     AND lifnr = ls-lifnr.
  IF sy-subrc <> 0.
    ls-updat  = sy-datum.
    ls-uptime = sy-uzeit.
    INSERT zcnmmt0034 FROM ls.
    IF sy-subrc <> 0.
      CONCATENATE lv '写入失败' INTO lv_txt SEPARATED BY space.
      PERFORM frm_log USING ls-matnr ls-ekorg ls-lifnr 'E009' lv_txt.
      RETURN.
    ENDIF.
    gv_ins = gv_ins + 1.
    WRITE: / lv, '已写入价格表'.
    RETURN.
  ENDIF.

  IF lo-datef = ls-datef
     AND lo-datet = ls-datet
     AND lo-netpr = ls-netpr
     AND lo-waers = ls-waers
     AND lo-peinh = ls-peinh
     AND lo-meins = ls-meins.
    gv_same = gv_same + 1.
    WRITE: / lv, '价格未变化'.
    RETURN.
  ENDIF.

  ls-updat  = sy-datum.
  ls-uptime = sy-uzeit.
  UPDATE zcnmmt0034 FROM ls.
  IF sy-subrc <> 0.
    CONCATENATE lv '更新失败' INTO lv_txt SEPARATED BY space.
    PERFORM frm_log USING ls-matnr ls-ekorg ls-lifnr 'E009' lv_txt.
    RETURN.
  ENDIF.
  gv_upd = gv_upd + 1.
  WRITE: / lv, '已更新价格表'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form frm_mail
*&---------------------------------------------------------------------*
*& 把本次报错清单合成一封邮件，发给 INMAILINFO
*&---------------------------------------------------------------------*
FORM frm_mail.

  DATA: ls_doc TYPE sodocchgi1,
        lt_txt TYPE soli_tab,
        ls_txt TYPE soli,
        lt_rec TYPE STANDARD TABLE OF somlreci1,
        ls_rec TYPE somlreci1,
        lv_msg TYPE string,
        lv_cnt TYPE i.

  IF gv_mail IS INITIAL.
    PERFORM frm_log USING '' '' '' 'E010' '未配置报错邮件(INMAILINFO)，未发送邮件'.
    RETURN.
  ENDIF.

  ls_doc-obj_name  = 'ZCNMMR0034'.
  ls_doc-obj_descr = '散件PIR取价报错'.
  LOOP AT gt_err INTO lv_msg.
    IF strlen( lv_msg ) > 255.
      ls_txt-line = lv_msg(255).
    ELSE.
      ls_txt-line = lv_msg.
    ENDIF.
    APPEND ls_txt TO lt_txt.
  ENDLOOP.
  DESCRIBE TABLE lt_txt LINES lv_cnt.
  ls_doc-doc_size = lv_cnt * 255.

  ls_rec-receiver = gv_mail.
  ls_rec-rec_type = 'U'.
  APPEND ls_rec TO lt_rec.

  CALL FUNCTION 'SO_NEW_DOCUMENT_SEND_API1'
    EXPORTING
      document_data = ls_doc
      put_in_outbox = 'X'
      commit_work   = ' '
    TABLES
      object_content = lt_txt
      receivers      = lt_rec
    EXCEPTIONS
      OTHERS = 1.
  IF sy-subrc <> 0.
    PERFORM frm_log USING '' '' '' 'E010' '邮件发送失败'.
  ENDIF.

ENDFORM.
