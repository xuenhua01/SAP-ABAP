FORM frm_call_alv .
  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_callback_program = sy-repid
      is_layout_lvc      = gs_layout
      it_fieldcat_lvc    = gt_fieldcat
      it_events          = gt_event
      i_save             = 'A'
    TABLES
      t_outtab           = gt_header
    EXCEPTIONS
      program_error      = 1
      OTHERS             = 2.
ENDFORM.

FORM frm_set_fieldcat .
  DEFINE set_fieldcat.
    CLEAR gs_fieldcat .
    gs_fieldcat-fieldname  = &1.
    gs_fieldcat-scrtext_l  = &2.
    gs_fieldcat-edit       = &3.
    gs_fieldcat-f4availabl = &4.
    IF gs_fieldcat-fieldname = 'SEL'.
      gs_fieldcat-checkbox = 'X'.
      gs_fieldcat-hotspot = 'X'.
    ENDIF.
    IF gs_fieldcat-fieldname = 'ZPACKAGE'.
      gs_fieldcat-convexit = 'MATN1'.
    ENDIF.
    APPEND gs_fieldcat TO gt_fieldcat .
  END-OF-DEFINITION.
  set_fieldcat  'SEL         '   TEXT-t01  'X'  ' '.
  set_fieldcat  'STATUS      '   TEXT-t02  ''   ' '.
  set_fieldcat  'MSG         '   TEXT-t03  ''   ' '.
  set_fieldcat  'WERKS       '   TEXT-t04  ''   ' '.
  set_fieldcat  'ZPACKAGE    '   TEXT-t05  ''   ' '.
  set_fieldcat  'RSNUM       '   TEXT-t06  ''   ' '.
  set_fieldcat  'EBELN       '   TEXT-t07  ''   ' '.
  set_fieldcat  'ZVBELN_SO'      '销售订单号' ''   ' '.
  set_fieldcat  'ZVBELN_IR'      '独立需求号' ''   ' '.
  set_fieldcat  'BDTER       '   TEXT-t08  ''   ' '.
  set_fieldcat  'PSPEL       '   TEXT-t09  ''   ' '.
  set_fieldcat  'STATUS2     '   TEXT-t10  ''   ' '.
  set_fieldcat  'STATUS2_TXT '   '历史状态描述' ''   ' '.
  set_fieldcat  'STATUS_TEXT '   TEXT-t11  ''   ' '.
ENDFORM.

FORM frm_show_alv .
  PERFORM frm_set_fieldcat.
  PERFORM frm_build_event.
  PERFORM frm_call_alv.
ENDFORM.

FORM frm_build_event .
  CLEAR :gt_event.
  CLEAR gs_event.
  gs_event-name = 'PF_STATUS_SET'.
  gs_event-form = 'FRM_STATUS'.
  APPEND gs_event TO gt_event.
  gs_event-name = 'USER_COMMAND'.
  gs_event-form = 'FRM_USER_COMMAND'.
  APPEND gs_event TO gt_event.
ENDFORM.

FORM frm_user_command USING p_ucomm TYPE sy-ucomm
                             p_rs_selfield TYPE slis_selfield.
  CASE p_ucomm.
    WHEN '&IC1' .
      READ TABLE gt_header ASSIGNING FIELD-SYMBOL(<fs_alv>) INDEX p_rs_selfield-tabindex.
      IF p_rs_selfield-fieldname = 'SEL' .
        IF sy-subrc = 0.
          IF <fs_alv>-sel = ''.
            <fs_alv>-sel = 'X'.
          ELSE.
            CLEAR <fs_alv>-sel.
          ENDIF.
        ENDIF.
      ENDIF.
    WHEN 'BACK' OR 'EXIT' OR 'CANC'.
      LEAVE TO SCREEN 0.
    WHEN '&POST' or '&SEND'.
       PERFORM frm_execute USING p_ucomm.
    WHEN '&SELALL'.
      gs_header-sel = 'X'.
      MODIFY gt_header FROM gs_header TRANSPORTING sel WHERE sel IS INITIAL.
    WHEN '&DETAIL'.
      PERFORM display_details.
    WHEN '&SELUNALL'.
      gs_header-sel = ''.
      MODIFY gt_header FROM gs_header TRANSPORTING sel WHERE sel IS NOT INITIAL.
  ENDCASE.
  PERFORM frm_refresh_display.
ENDFORM.

FORM frm_refresh_display .
  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = go_grid.
  IF go_grid IS INITIAL.
    RETURN.
  ENDIF.
  DATA(ls_stbl) = VALUE lvc_s_stbl( row = abap_true col = abap_true ).
  go_grid->refresh_table_display( EXPORTING is_stable = ls_stbl ).
ENDFORM.

FORM frm_status USING rt_extab TYPE slis_t_extab.
  DATA : rs_extab LIKE LINE OF rt_extab.
  REFRESH rt_extab.
  SET PF-STATUS 'LVC_ALV_STATUS' EXCLUDING rt_extab.
ENDFORM.
