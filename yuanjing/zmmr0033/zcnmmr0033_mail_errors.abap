METHOD mail_errors.

  CLEAR et_errors.

  " 1. 获取 MRP 控制者及描述
  SELECT SINGLE dispo
    FROM marc
    WHERE matnr = @iv_package
      AND werks = @iv_werks
    INTO @DATA(lv_dispo).

  SELECT SINGLE usrkey
    FROM t024d
    WHERE werks = @iv_werks
      AND dispo = @lv_dispo
    INTO @DATA(lv_description).

  " 2. 校验主送邮箱格式
  DATA lv_to TYPE string.
  lv_to = condense( lv_description ).
  " 描述字段可能短于完整邮箱，须核实实际维护值未被截断。
  FIND REGEX '^[^ @]+@[^ @]+[.][^ @]+$' IN lv_to.
  IF sy-subrc <> 0.
    APPEND '散件包MRP Controller描述未维护有效邮箱' TO et_errors.
    RETURN.
  ENDIF.

  " 3. 抄送邮箱：功能选择 ZCNMMR0033。发送用 MAILPOCR，创建用 MAILINFO
  DATA: lv_key TYPE zcnmmcp01-sele_key,
        lv_val TYPE zcnmmcp01-value1,
        lv_cc  TYPE string.

  IF iv_action = '&SEND'.
    lv_key = 'MAILPOCR'.
  ELSE.
    lv_key = 'MAILINFO'.
  ENDIF.

  SELECT SINGLE value1
    FROM zcnmmcp01
    INTO lv_val
    WHERE bukrs     = iv_werks
      AND sele_func = 'ZCNMMR0033'
      AND sele_key  = lv_key
      AND rec_no    = '00000001'.
  IF sy-subrc <> 0 OR lv_val IS INITIAL.
    APPEND '报错邮箱未配置(ZCNMMCP01)' TO et_errors.
    RETURN.
  ENDIF.
  lv_cc = lv_val.
  CONDENSE lv_cc NO-GAPS.

  FIND REGEX '^[^ @]+@[^ @]+[.][^ @]+$' IN lv_cc.
  IF sy-subrc <> 0.
    APPEND '固定抄送邮箱格式不正确' TO et_errors.
    RETURN.
  ENDIF.

  " 4. 组装邮件正文
  DATA lt_body TYPE soli_tab.

  APPEND VALUE #( line = |工厂：{ iv_werks } 散件包：{ iv_package }| ) TO lt_body.
  APPEND VALUE #( line = |预留：{ iv_reservation } PO：{ iv_po } 操作：{ iv_action }| ) TO lt_body.

  LOOP AT it_errors INTO DATA(lv_error).
    DATA(lv_remaining) = lv_error.
    WHILE strlen( lv_remaining ) > 255.
      APPEND VALUE #( line = lv_remaining(255) ) TO lt_body.
      lv_remaining = lv_remaining+255.
    ENDWHILE.
    APPEND VALUE #( line = lv_remaining ) TO lt_body.
  ENDLOOP.

  " 5. 发送邮件
  TRY.
      DATA(lo_send) = cl_bcs=>create_persistent( ).

      DATA(lo_document) = cl_document_bcs=>create_document(
        i_type    = 'RAW'
        i_text    = lt_body
        i_subject = '散件采购订单处理错误通知' ).

      lo_send->set_document( lo_document ).

      " 添加主送
      lo_send->add_recipient(
        cl_cam_address_bcs=>create_internet_address( CONV #( lv_to ) ) ).

      " 添加抄送 (如果抄送与主送不同)
      IF lv_cc <> lv_to.
        lo_send->add_recipient(
          i_recipient = cl_cam_address_bcs=>create_internet_address( CONV #( lv_cc ) )
          i_copy      = abap_true ).
      ENDIF.

      " 发送并提交
      DATA(lv_sent) = lo_send->send( i_with_error_screen = abap_false ).
      COMMIT WORK AND WAIT.

      IF lv_sent = abap_false.
        APPEND '错误邮件未成功加入全部收件人的发送队列' TO et_errors.
      ENDIF.

    CATCH cx_bcs INTO DATA(lx_mail).
      ROLLBACK WORK.
      APPEND lx_mail->get_text( ) TO et_errors.
  ENDTRY.

ENDMETHOD.
