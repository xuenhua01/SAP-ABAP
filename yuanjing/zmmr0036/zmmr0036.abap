*&---------------------------------------------------------------------*
*& Report ZMMR0036
*&---------------------------------------------------------------------*
*& 散件直发件表维护
*&---------------------------------------------------------------------*
REPORT zmmr0036.

START-OF-SELECTION.
  CALL FUNCTION 'VIEW_MAINTENANCE_CALL'
    EXPORTING
      action                         = 'U'
      view_name                      = 'ZMATFRVEN'
      generate_maint_tool_if_missing = 'X'
      no_warning_for_clientindep     = 'X'
    EXCEPTIONS
      others                         = 1.
  IF sy-subrc <> 0.
    MESSAGE '维护视图调用失败' TYPE 'S' DISPLAY LIKE 'E'.
  ENDIF.
