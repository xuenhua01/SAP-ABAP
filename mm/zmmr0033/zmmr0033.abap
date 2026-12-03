*&---------------------------------------------------------------------*
*& Report ZMMR0033
*&---------------------------------------------------------------------*
REPORT zmmr0033.

INCLUDE:  zcnmmr0033_d01.
INCLUDE:  zcnmmr0033_s01.
INCLUDE:  zcnmmr0033_f01.
INCLUDE:  zcnmmr0033_a01.
*
INITIALIZATION.
*  PERFORM check_authority.

START-OF-SELECTION.
  PERFORM frm_initialization.
  PERFORM frm_get_data.

END-OF-SELECTION.

  PERFORM frm_show_alv.
