METHOD send_po_json.
  DATA: ls_conf TYPE zcnurlconf,
        lv_url  TYPE string,
        lv_resp TYPE string,
        lo_http TYPE REF TO if_http_client,
        lv_err  TYPE string,
        lv_code TYPE i,
        lv_code_c TYPE char10,
        lv_msg  TYPE string,
        lv_flag TYPE string,
        lv_mess TYPE string,
        lv_so   TYPE string,
        lv_pos  TYPE i.
  CLEAR: et_errors, ev_vbeln.

  CLEAR ls_conf.
  SELECT SINGLE *
    INTO ls_conf
    FROM zcnurlconf
    WHERE funcd    = 'PO_SEND'
      AND sysid    = sy-sysid
      AND deactive = ''.
  lv_url = ls_conf-url.
  CONDENSE lv_url NO-GAPS.
  IF lv_url IS INITIAL.
    APPEND '接口地址未配置(ZCNURLCONF FUNCD=PO_SEND，SYSID=当前系统，DEACTIVE空)，无法发送采购订单' TO et_errors.
    RETURN.
  ENDIF.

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
    APPEND 'HTTP客户端创建失败，推送PO失败' TO et_errors.
    RETURN.
  ENDIF.

  lo_http->request->set_method( if_http_entity=>co_request_method_post ).
  lo_http->request->set_content_type( 'application/soap+xml; charset=utf-8' ).
  lo_http->request->set_cdata( iv_json ).

  lo_http->send(
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2
      OTHERS                     = 3 ).
  IF sy-subrc <> 0.
    lo_http->get_last_error( IMPORTING message = lv_err ).
    lo_http->close( ).
    CONCATENATE '发送失败' lv_err INTO lv_msg SEPARATED BY space.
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
    CONCATENATE '接收失败' lv_err INTO lv_msg SEPARATED BY space.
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
    CONCATENATE 'HTTP' lv_code_c '无有效回执' INTO lv_msg SEPARATED BY space.
    APPEND lv_msg TO et_errors.
    RETURN.
  ENDIF.

  CLEAR: lv_flag, lv_mess, lv_so.
  FIND '<EFlag>' IN lv_resp MATCH OFFSET lv_pos.
  IF sy-subrc = 0.
    lv_flag = lv_resp+lv_pos.
    SHIFT lv_flag LEFT BY 7 PLACES.
    FIND '<' IN lv_flag MATCH OFFSET lv_pos.
    IF sy-subrc = 0.
      lv_flag = lv_flag(lv_pos).
    ENDIF.
  ENDIF.
  FIND '<EMess>' IN lv_resp MATCH OFFSET lv_pos.
  IF sy-subrc = 0.
    lv_mess = lv_resp+lv_pos.
    SHIFT lv_mess LEFT BY 7 PLACES.
    FIND '<' IN lv_mess MATCH OFFSET lv_pos.
    IF sy-subrc = 0.
      lv_mess = lv_mess(lv_pos).
    ENDIF.
  ENDIF.
  FIND '<ESalesdocument>' IN lv_resp MATCH OFFSET lv_pos.
  IF sy-subrc = 0.
    lv_so = lv_resp+lv_pos.
    SHIFT lv_so LEFT BY 17 PLACES.
    IF lv_so(1) = '/'.
      CLEAR lv_so.
    ELSE.
      FIND '<' IN lv_so MATCH OFFSET lv_pos.
      IF sy-subrc = 0.
        lv_so = lv_so(lv_pos).
      ENDIF.
    ENDIF.
  ENDIF.
  CONDENSE: lv_flag, lv_mess, lv_so.
  TRANSLATE lv_flag TO UPPER CASE.

  IF lv_flag <> 'S' OR lv_so IS INITIAL.
    IF lv_mess IS INITIAL.
      lv_mess = '销售订单未创建'.
    ENDIF.
    APPEND lv_mess TO et_errors.
    RETURN.
  ENDIF.

  ev_vbeln = lv_so.
ENDMETHOD.
