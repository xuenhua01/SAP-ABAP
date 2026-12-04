*&---------------------------------------------------------------------*
*& 包含               ZMM_STOCK_PLAN_C01
*&---------------------------------------------------------------------*
* 事件处理类
CLASS lcl_evt_9000 DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS:
      handle_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
        IMPORTING
          e_object e_interactive,

      handle_user_command FOR EVENT user_command OF cl_gui_alv_grid
        IMPORTING
          e_ucomm,

      handle_hotspot_click FOR EVENT hotspot_click OF cl_gui_alv_grid
        IMPORTING
          e_row_id
          e_column_id.

ENDCLASS.

CLASS lcl_evt_9000 IMPLEMENTATION.
* 增加自定义按钮
  METHOD handle_toolbar.
    DATA: ls_toolbar  TYPE stb_button.
* append a separator to normal toolbar
    CLEAR ls_toolbar.
    MOVE 3 TO ls_toolbar-butn_type.
    APPEND ls_toolbar TO e_object->mt_toolbar.
* 生成版本按钮
    IF p_gen = abap_true.
      CLEAR ls_toolbar.
      MOVE 'ZGEN' TO ls_toolbar-function.
      MOVE icon_mail TO ls_toolbar-icon.
      MOVE '生成版本'(111) TO ls_toolbar-quickinfo.
      MOVE '生成版本'(112) TO ls_toolbar-text.
      MOVE ' ' TO ls_toolbar-disabled.
      APPEND ls_toolbar TO e_object->mt_toolbar.

** add by alice 20240116 start
*      CLEAR ls_toolbar.
*      MOVE 'SELE_ALL' TO ls_toolbar-function.
*      MOVE icon_select_all TO ls_toolbar-icon.
*      MOVE '全选' TO ls_toolbar-quickinfo.
*      MOVE '全选' TO ls_toolbar-text.
*      APPEND ls_toolbar TO e_object->mt_toolbar.
*
*      CLEAR ls_toolbar.
*      MOVE 'CANC_SELE_ALL' TO ls_toolbar-function.
*      MOVE icon_deselect_all TO ls_toolbar-icon.
*      MOVE '取消全选' TO ls_toolbar-quickinfo.
*      MOVE '取消全选' TO ls_toolbar-text.
*      APPEND ls_toolbar TO e_object->mt_toolbar.
** add by alice 20240116 end

    ENDIF.
  ENDMETHOD.

* 相应按钮事件
  METHOD handle_user_command.
    CASE e_ucomm.
      WHEN 'ZGEN'.
*        PERFORM new_ver.
        PERFORM check_vendor.
*        " add by alice 20240115  start
*      WHEN 'SELE_ALL'.
*        PERFORM frm_select_all.
*      WHEN 'CANC_SELE_ALL'.
*        PERFORM frm_deselect_all.
*** add by alice 20240115  end.
    ENDCASE.


    go_alv_9000->refresh_table_display( ).  "add by alice 20240115
  ENDMETHOD.

  METHOD handle_hotspot_click.
    PERFORM frm_click USING e_row_id e_column_id.
  ENDMETHOD.

ENDCLASS.

CLASS lcl_evt_9001 DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS:
      handle_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
        IMPORTING
          e_object e_interactive,

      handle_user_command FOR EVENT user_command OF cl_gui_alv_grid
        IMPORTING
          e_ucomm,

      handle_hotspot_click FOR EVENT hotspot_click OF cl_gui_alv_grid
        IMPORTING
          e_row_id
          e_column_id.

ENDCLASS.

CLASS lcl_evt_9001 IMPLEMENTATION.
* 增加自定义按钮
  METHOD handle_toolbar.
    DATA: ls_toolbar  TYPE stb_button.
* append a separator to normal toolbar
    CLEAR ls_toolbar.
    MOVE 3 TO ls_toolbar-butn_type.
    APPEND ls_toolbar TO e_object->mt_toolbar.
* 发布SRM按钮
    IF p_gen = abap_true.
      CLEAR ls_toolbar.
      MOVE 'ZSRM' TO ls_toolbar-function.
      MOVE icon_mail TO ls_toolbar-icon.
      MOVE '发布SRM'(111) TO ls_toolbar-quickinfo.
      MOVE '发布SRM'(112) TO ls_toolbar-text.
      MOVE ' ' TO ls_toolbar-disabled.
      APPEND ls_toolbar TO e_object->mt_toolbar.

** add by alice 20240116 start
      CLEAR ls_toolbar.
      MOVE 'SELE_ALL' TO ls_toolbar-function.
      MOVE icon_select_all TO ls_toolbar-icon.
      MOVE '全选' TO ls_toolbar-quickinfo.
      MOVE '全选' TO ls_toolbar-text.
      APPEND ls_toolbar TO e_object->mt_toolbar.

      CLEAR ls_toolbar.
      MOVE 'CANC_SELE_ALL' TO ls_toolbar-function.
      MOVE icon_deselect_all TO ls_toolbar-icon.
      MOVE '取消全选' TO ls_toolbar-quickinfo.
      MOVE '取消全选' TO ls_toolbar-text.
      APPEND ls_toolbar TO e_object->mt_toolbar.
* add by alice 20240116 end


    ENDIF.
  ENDMETHOD.

* 相应按钮事件
  METHOD handle_user_command.
    CASE e_ucomm.
      WHEN 'ZSRM'.
        PERFORM send_srm.
*        " add by alice 20240115  start
      WHEN 'SELE_ALL'.
        PERFORM frm_select_all.
      WHEN 'CANC_SELE_ALL'.
        PERFORM frm_deselect_all.
*** add by alice 20240115  end.
    ENDCASE.

    go_alv_9001->refresh_table_display( ).
  ENDMETHOD.

  METHOD handle_hotspot_click.
    PERFORM frm_click USING e_row_id e_column_id.
  ENDMETHOD.

ENDCLASS.
