METHOD close_ind_req.
  TYPES: BEGIN OF ty_req,
           message_id TYPE sysuuid_c32,
           vbeln      TYPE vbeln,
           flag       TYPE char1,
         END OF ty_req,
         BEGIN OF ty_resp,
           message_id     TYPE sysuuid_c32,
           vbeln          TYPE vbeln,
           result         TYPE string,
           msgtype        TYPE char1,
           error_code     TYPE string,
           return_message TYPE string,
         END OF ty_resp.

  DATA: ls_req     TYPE ty_req,
        ls_resp    TYPE ty_resp,
        ls_conf    TYPE zcnurlconf,
        lv_json    TYPE string,
        lv_url     TYPE string,
        lv_resp    TYPE string,
        lo_http    TYPE REF TO if_http_client,
        lv_err     TYPE string,
        lv_code    TYPE i,
        lv_code_c  TYPE char10,
        lv_msg     TYPE string,
        lv_vbeln   TYPE string,
        lx         TYPE REF TO cx_root.
  CLEAR et_errors.

  IF iv_vbeln_ir IS INITIAL.
    APPEND '独立需求编号为空，无法关闭' TO et_errors.
    RETURN.
  ENDIF.

*& 关闭地址：ZCNURLCONF，FUNCD = IND_REQ_CL，SYSID = 当前系统，DEACTIVE 空
  CLEAR ls_conf.
  SELECT SINGLE *
    INTO ls_conf
    FROM zcnurlconf
    WHERE funcd    = 'IND_REQ_CL'
      AND sysid    = sy-sysid
      AND deactive = ''.
  lv_url = ls_conf-url.
  CONDENSE lv_url NO-GAPS.
  IF lv_url IS INITIAL.
    APPEND '接口地址未配置(ZCNURLCONF FUNCD=IND_REQ_CL，SYSID=当前系统，DEACTIVE空)，无法关闭独立需求' TO et_errors.
    RETURN.
  ENDIF.

  lv_vbeln = iv_vbeln_ir.
  CONDENSE lv_vbeln NO-GAPS.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING
      input  = lv_vbeln
    IMPORTING
      output = lv_vbeln.

*& 关闭发 JSON。head.UPDATEFLAG 固定 D，SALESDOCUMENT_EX 填 iv_vbeln_ir。
*& PLANT、REQMTS_TYP、VERSION、DOC_TYPE 传空字符串。item 传空数组，不放行。
  CONCATENATE
    '{"head":{'
    '"PLANT":"",'
    '"REQMTS_TYP":"",'
    '"VERSION":"",'
    '"DOC_TYPE":"",'
    '"UPDATEFLAG":"D",'
    '"SALESDOCUMENT_EX":"' lv_vbeln '"'
    '},"item":[]}'
    INTO lv_json.

  CLEAR lo_http.
  CALL METHOD cl_http_client=>create_by_url
    EXPORTING
      url                = lv_url
    IMPORTING
      client             = lo_http
    EXCEPTIONS
      argument_not_found = 1
      plugin_not_active  = 2
      internal_error     = 3
      OTHERS             = 4.
  IF sy-subrc <> 0 OR lo_http IS INITIAL.
    APPEND 'HTTP客户端创建失败，关闭独立需求失败' TO et_errors.
    RETURN.
  ENDIF.

  lo_http->request->set_method( if_http_entity=>co_request_method_post ).
  lo_http->request->set_content_type( 'application/json' ).
  lo_http->request->set_cdata( lv_json ).

  lo_http->send(
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2
      OTHERS                     = 3 ).
  IF sy-subrc <> 0.
    lo_http->get_last_error( IMPORTING message = lv_err ).
    lo_http->close( ).
    CONCATENATE '关闭独立需求发送失败' lv_err INTO lv_msg SEPARATED BY space.
    APPEND lv_msg TO et_errors.
    RETURN.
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
    CONCATENATE '关闭独立需求接收失败' lv_err INTO lv_msg SEPARATED BY space.
    APPEND lv_msg TO et_errors.
    RETURN.
  ENDIF.

  lo_http->response->get_status( IMPORTING code = lv_code ).
  CLEAR lv_resp.
  lv_resp = lo_http->response->get_cdata( ).
  lo_http->close( ).
  IF lv_code < 200 OR lv_code > 299 OR lv_resp IS INITIAL.
    lv_code_c = lv_code.
    CONDENSE lv_code_c NO-GAPS.
    CONCATENATE '关闭独立需求 HTTP' lv_code_c INTO lv_msg SEPARATED BY space.
    APPEND lv_msg TO et_errors.
    RETURN.
  ENDIF.

*& ESB JSON：success 为 true，且 RETURN 里 TYPE 为 S，算关闭成功。
*& 旧 XML：<str name="TYPE">S</str>，或 MESSAGE 含「已删除」，也算成功。
  IF ( lv_resp CS '"success":true' OR lv_resp CS '"success": true' )
  AND ( lv_resp CS '"TYPE":"S"' OR lv_resp CS '"TYPE": "S"' ).
    RETURN.
  ENDIF.
  IF lv_resp CS '<str name="TYPE">S</str>'
  OR lv_resp CS '已删除'.
    RETURN.
  ENDIF.

  IF lv_resp CS '<array>' OR lv_resp CS '<str name="TYPE">'.
    CLEAR lv_err.
    FIND REGEX '<str name="MESSAGE">([^<]+)</str>' IN lv_resp SUBMATCHES lv_err.
    IF lv_err IS INITIAL.
      lv_err = '关闭独立需求失败'.
    ELSE.
      CONCATENATE '关闭独立需求失败' lv_err INTO lv_msg SEPARATED BY space.
      lv_err = lv_msg.
    ENDIF.
    APPEND lv_err TO et_errors.
    RETURN.
  ENDIF.

  TRY.
      CALL METHOD /ui2/cl_json=>deserialize
        EXPORTING
          json        = lv_resp
          pretty_name = /ui2/cl_json=>pretty_mode-camel_case
        CHANGING
          data        = ls_resp.
    CATCH cx_root INTO lx.
      lv_err = lx->get_text( ).
      APPEND lv_err TO et_errors.
      RETURN.
  ENDTRY.

  IF ls_resp-result <> 'SUCCESS' AND ls_resp-msgtype <> 'S'.
    CONCATENATE '关闭独立需求失败' ls_resp-error_code ls_resp-return_message
      INTO lv_msg SEPARATED BY space.
    APPEND lv_msg TO et_errors.
  ENDIF.
ENDMETHOD.
