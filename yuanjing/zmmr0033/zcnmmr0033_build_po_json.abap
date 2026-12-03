*&---------------------------------------------------------------------*
*& 类 ZCL_PKG_ADAPTER 方法 BUILD_PO_JSON
*& Plant、CondType 标签保留，值传空
*&---------------------------------------------------------------------*
METHOD build_po_json.

  DATA: ls_ekko TYPE ekko,
        lt_ekpo TYPE STANDARD TABLE OF ekpo,
        ls_ekpo TYPE ekpo,
        lt_eket TYPE STANDARD TABLE OF eket,
        ls_eket TYPE eket,
        ls_cp01 TYPE zcnmmcp01,
        lv_uuid TYPE sysuuid_c32.

  DATA: lv_aufnr    TYPE aufnr,
        lv_rsnum    TYPE rsnum,
        lv_pspel    TYPE ps_psp_pnr,
        lv_psphi    TYPE prps-psphi,
        lv_proj_ext TYPE proj-pspid,
        lv_aufpl    TYPE afko-aufpl,
        lv_rfpnt    TYPE afvc-rfpnt.

  DATA: lv_items  TYPE string,
        lv_item   TYPE string,
        lv_kunnr  TYPE string,
        lv_kunnr2 TYPE string,
        lv_curr   TYPE string,
        lv_purch  TYPE string,
        lv_posex  TYPE string,
        lv_matnr  TYPE string,
        lv_qty    TYPE string,
        lv_qu     TYPE string,
        lv_etdat  TYPE string,
        lv_price  TYPE string,
        lv_punt   TYPE string,
        lv_punit  TYPE string,
        lv_ref1   TYPE string,
        lv_raw    TYPE char8.

  CLEAR: ev_json, ev_message_id.

  SELECT SINGLE * FROM ekko INTO ls_ekko WHERE ebeln = iv_po.
  IF sy-subrc <> 0.
    APPEND |PO { iv_po } 不存在| TO et_errors.
    RETURN.
  ENDIF.

  SELECT * FROM ekpo INTO TABLE lt_ekpo
    WHERE ebeln = iv_po
      AND loekz = space.
  IF lt_ekpo IS INITIAL.
    APPEND |PO { iv_po } 无有效行| TO et_errors.
    RETURN.
  ENDIF.

  SELECT * FROM eket INTO TABLE lt_eket WHERE ebeln = iv_po.

  TRY.
      lv_uuid = cl_system_uuid=>create_uuid_c32_static( ).
    CATCH cx_uuid_error.
      lv_uuid = |{ sy-datum }{ sy-uzeit }{ iv_po }|.
  ENDTRY.
  ev_message_id = lv_uuid.

  SELECT SINGLE * FROM zcnmmcp01 INTO ls_cp01
    WHERE bukrs     = ls_ekko-bukrs
      AND sele_func = 'ZCNMMR0033'
      AND sele_key  = 'SOLDTO'
      AND rec_no    = '00000001'.
  IF sy-subrc <> 0.
    SELECT SINGLE * FROM zcnmmcp01 INTO ls_cp01
      WHERE bukrs     = ls_ekko-bukrs
        AND sele_func = 'ZCNMMR0033'
        AND sele_key  = 'SOLDTO'.
  ENDIF.

  lv_kunnr = ls_cp01-value1.
  CONDENSE lv_kunnr NO-GAPS.
  IF lv_kunnr IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_kunnr
      IMPORTING
        output = lv_kunnr.
  ENDIF.
  lv_kunnr2 = ls_cp01-value2.
  CONDENSE lv_kunnr2 NO-GAPS.
  IF lv_kunnr2 IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_kunnr2
      IMPORTING
        output = lv_kunnr2.
  ENDIF.
  lv_curr = ls_ekko-waers.
  CONDENSE lv_curr NO-GAPS.
  lv_purch = ls_ekko-ebeln.
  CONDENSE lv_purch NO-GAPS.

  LOOP AT lt_ekpo INTO ls_ekpo.
    CLEAR: lv_aufnr, lv_rsnum, lv_pspel, lv_psphi, lv_proj_ext,
           lv_aufpl, lv_rfpnt.

    lv_rsnum = iv_reservation.
    IF lv_rsnum IS NOT INITIAL.
      SELECT SINGLE aufnr FROM resb INTO lv_aufnr
        WHERE rsnum = lv_rsnum
          AND matnr = ls_ekpo-matnr
          AND xloek = space.
    ENDIF.

    IF lv_aufnr IS NOT INITIAL.
      SELECT SINGLE pspel FROM aufk INTO lv_pspel
        WHERE aufnr = lv_aufnr.
      SELECT SINGLE aufpl FROM afko INTO lv_aufpl
        WHERE aufnr = lv_aufnr.

      IF lv_pspel IS NOT INITIAL.
        SELECT SINGLE psphi FROM prps INTO lv_psphi
          WHERE pspnr = lv_pspel.
        IF sy-subrc = 0 AND lv_psphi IS NOT INITIAL.
          CALL FUNCTION 'CONVERSION_EXIT_KONPD_OUTPUT'
            EXPORTING
              input  = lv_psphi
            IMPORTING
              output = lv_proj_ext.
        ENDIF.
      ENDIF.

      IF lv_aufpl IS NOT INITIAL.
        SELECT SINGLE a~rfpnt
          INTO lv_rfpnt
          FROM afvc AS a
          INNER JOIN resb AS b
            ON  a~aufpl = b~aufpl
            AND a~aplzl = b~aplzl
          WHERE a~aufpl = lv_aufpl
            AND b~rsnum = lv_rsnum
            AND b~matnr = ls_ekpo-matnr
            AND b~xloek = space.
        IF sy-subrc <> 0.
          SELECT SINGLE rfpnt FROM afvc INTO lv_rfpnt
            WHERE aufpl = lv_aufpl.
        ENDIF.
      ENDIF.
    ENDIF.

    LOOP AT lt_eket INTO ls_eket
                    WHERE ebeln = ls_ekpo-ebeln
                      AND ebelp = ls_ekpo-ebelp.
      CLEAR: lv_posex, lv_matnr, lv_qty, lv_qu, lv_etdat,
             lv_price, lv_punt, lv_punit, lv_ref1, lv_raw.
      lv_posex = ls_ekpo-ebelp.
      CONDENSE lv_posex NO-GAPS.
      WHILE strlen( lv_posex ) < 6.
        CONCATENATE '0' lv_posex INTO lv_posex.
      ENDWHILE.
      lv_matnr = ls_ekpo-matnr.
      CONDENSE lv_matnr NO-GAPS.
      lv_qty = ls_ekpo-menge.
      CONDENSE lv_qty NO-GAPS.
      lv_qu = ls_ekpo-meins.
      CONDENSE lv_qu NO-GAPS.
      lv_raw = ls_eket-eindt.
      IF lv_raw IS NOT INITIAL AND lv_raw <> '00000000'.
        CONCATENATE lv_raw(4) '-' lv_raw+4(2) '-' lv_raw+6(2)
          INTO lv_etdat.
      ENDIF.
      lv_price = ls_ekpo-netpr.
      CONDENSE lv_price NO-GAPS.
      lv_punt = ls_ekpo-peinh.
      CONDENSE lv_punt NO-GAPS.
      lv_punit = ls_ekpo-bprme.
      CONDENSE lv_punit NO-GAPS.
      IF lv_proj_ext IS NOT INITIAL AND lv_rfpnt IS NOT INITIAL.
        CONCATENATE lv_proj_ext '/' lv_rfpnt INTO lv_ref1.
      ENDIF.
      REPLACE ALL OCCURRENCES OF '&' IN lv_ref1 WITH '&amp;'.
      REPLACE ALL OCCURRENCES OF '<' IN lv_ref1 WITH '&lt;'.
      REPLACE ALL OCCURRENCES OF '>' IN lv_ref1 WITH '&gt;'.

      CLEAR lv_item.
      CONCATENATE
        '<item>'
        '<Bstkd>' lv_purch '</Bstkd>'
        '<Posex>' lv_posex '</Posex>'
        '<Material>' lv_matnr '</Material>'
        '<TargetQty>' lv_qty '</TargetQty>'
        '<TargetQu>' lv_qu '</TargetQu>'
        '<Etdat>' lv_etdat '</Etdat>'
        '<Plant></Plant>'
        '<CondType></CondType>'
        '<CondValue>' lv_price '</CondValue>'
        '<Currency>' lv_curr '</Currency>'
        '<CondPUnt>' lv_punt '</CondPUnt>'
        '<CondUnit>' lv_punit '</CondUnit>'
        '<Ref1>' lv_ref1 '</Ref1>'
        '</item>'
        INTO lv_item.
      CONCATENATE lv_items lv_item INTO lv_items.
    ENDLOOP.
  ENDLOOP.

  IF lv_items IS INITIAL.
    APPEND |PO { iv_po } 无交货计划，禁止发送| TO et_errors.
    RETURN.
  ENDIF.

  CONCATENATE
    '<soap:Envelope xmlns:soap="http://www.w3.org/2003/05/soap-envelope"'
    ' xmlns:urn="urn:sap-com:document:sap:soap:functions:mc-style">'
    '<soap:Header/>'
    '<soap:Body>'
    '<urn:ZfmSoCreateAesc>'
    '<PsHead>'
    '<Currency>' lv_curr '</Currency>'
    '<Kunnr>' lv_kunnr '</Kunnr>'
    '<Kunnr2>' lv_kunnr2 '</Kunnr2>'
    '<PurchNoC>' lv_purch '</PurchNoC>'
    '</PsHead>'
    '<PtItem>' lv_items '</PtItem>'
    '</urn:ZfmSoCreateAesc>'
    '</soap:Body>'
    '</soap:Envelope>'
    INTO ev_json.

ENDMETHOD.
