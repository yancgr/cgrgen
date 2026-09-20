CLASS /cgr/cl_license DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_validation_result,
        valid     TYPE sap_bool,
        detail    TYPE string,
        product   TYPE string,
        system_id TYPE slic_sysid,
        valid_to  TYPE d,
      END OF ty_validation_result.

    CLASS-METHODS check
      IMPORTING
        iv_product      TYPE string
      RETURNING
        VALUE(rv_valid) TYPE sap_bool.

    CLASS-METHODS validate_key
      IMPORTING
        iv_license_key      TYPE string
        iv_product          TYPE string
        iv_system_id        TYPE slic_sysid OPTIONAL
        iv_date             TYPE d OPTIONAL
      RETURNING
        VALUE(rs_result)    TYPE ty_validation_result.

  PRIVATE SECTION.
    CONSTANTS:
      gc_prefix        TYPE string VALUE 'CGR1:',
      gc_format        TYPE ssfparms-ssfformat VALUE 'PKCS7',
      gc_result_ok     TYPE ssfinfo-result VALUE 0,
      gc_cert_01 TYPE string VALUE 'MIIDJzCCAg8CCAogJggTFQIBMA0GCSqGSIb3DQEBCwUAMFYxCzAJBgNVBAYTAlVTMRUwEwYDVQQKEwxDR1IgU29mdHdhcmUxEjAQ',
      gc_cert_02 TYPE string VALUE 'BgNVBAsTCUxpY2Vuc2luZzEcMBoGA1UEAxMTQ0dSIExpY2Vuc2UgU2lnbmluZzAeFw0yNjA4MTMxNTAyMDFaFw0zODAxMDEwMDAw',
      gc_cert_03 TYPE string VALUE 'MDFaMFYxCzAJBgNVBAYTAlVTMRUwEwYDVQQKEwxDR1IgU29mdHdhcmUxEjAQBgNVBAsTCUxpY2Vuc2luZzEcMBoGA1UEAxMTQ0dS',
      gc_cert_04 TYPE string VALUE 'IExpY2Vuc2UgU2lnbmluZzCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAKHc6IprkwC80MkqdJ0kwf9ERrn6G4EtwEBo',
      gc_cert_05 TYPE string VALUE 'c2tTGzoFEEae3O0gNhpIWVZUdy1Jo2XOeqDxMqXdI870/L8U3qtgZMe3puBoUMmfdASWpsTu4ouM4oGtlmXpHarp8WN3WWEp8GwM',
      gc_cert_06 TYPE string VALUE '0ygrmIuF3SWVYQZFA+qcrROMmi8l1HCSy70D0cj8vee088ieekX/OxcyiBMGB3V9+thPeA/t1FK2Zbg8BAggN0yea5E5rdwNJa9V',
      gc_cert_07 TYPE string VALUE 'nHM1K90ymdsFhCNU7aW4hbkZ2yE/tysEmYo/u4b0QH9BVHBBQcDiNt2jANEzV846y8Of+daSP/DRhoBP6ejTStsvcttauBQYg9t1',
      gc_cert_08 TYPE string VALUE 'Aj0njHECAwEAATANBgkqhkiG9w0BAQsFAAOCAQEAbHZHh8Qf7ym7faGrxPZAVIcwy43FMyb+TKcfGZw5HtbuK7FcFqgaA+fZdJYk',
      gc_cert_09 TYPE string VALUE 'xbjvf6skVY6cdAXxkwe1r6mPsCw6ajr9tml1d7bVj/LDtJlofb0KYE6+kvhD8VIkUIMJxpMxx2fBdaha1vO8fMTD7ieOn579Zf5y',
      gc_cert_10 TYPE string VALUE 'p0EPE4GXv4DLi6J8gdbFhhoKXBmNZfLRrzCY+ooshYv3g/cDef5tXp0uVaC7GtUugQ4H0Velc40iPgptn3jpcRjST8efV0AsIhyj',
      gc_cert_11 TYPE string VALUE 'zlYoHbYJr+xedThbJIkLHsLqdTbuaJaZPr0WK7qcM7CdDqNEhAO1uWHGrWPv6s2XT5SvRQmup8QNBM9X/Q=='.

    CLASS-METHODS verify_signature
      IMPORTING
        iv_license_key TYPE string
      EXPORTING
        ev_payload     TYPE string
        ev_error       TYPE string.

    CLASS-METHODS get_field
      IMPORTING
        iv_payload      TYPE string
        iv_name         TYPE string
      RETURNING
        VALUE(rv_value) TYPE string.
ENDCLASS.

CLASS /cgr/cl_license IMPLEMENTATION.
  METHOD check.
    DATA lv_product TYPE string.
    DATA lv_license_key TYPE string.
    DATA ls_result TYPE ty_validation_result.

    CLEAR rv_valid.
    lv_product = iv_product.
    TRANSLATE lv_product TO UPPER CASE.

    IF lv_product IS INITIAL.
      RETURN.
    ENDIF.

    SELECT SINGLE product_key
      FROM /cgr/license
      INTO lv_license_key
      WHERE product_name = lv_product.

    IF sy-subrc <> 0 OR lv_license_key IS INITIAL.
      RETURN.
    ENDIF.

    ls_result = validate_key(
      iv_license_key = lv_license_key
      iv_product     = lv_product
      iv_date        = sy-datum ).

    rv_valid = ls_result-valid.
  ENDMETHOD.

  METHOD validate_key.
    DATA lv_payload TYPE string.
    DATA lv_error TYPE string.
    DATA lv_expected_product TYPE string.
    DATA lv_expected_system TYPE slic_sysid.
    DATA lv_check_date TYPE d.
    DATA lv_version TYPE string.
    DATA lv_product TYPE string.
    DATA lv_system TYPE string.
    DATA lv_valid_to_text TYPE string.
    DATA lv_valid_to TYPE d.

    CLEAR rs_result.

    lv_expected_product = iv_product.
    TRANSLATE lv_expected_product TO UPPER CASE.

    IF iv_system_id IS INITIAL.
      CALL FUNCTION 'SLIC_GET_SYSTEM_ID'
        IMPORTING
          systemid = lv_expected_system.
      IF lv_expected_system IS INITIAL.
        lv_expected_system = sy-sysid.
      ENDIF.
    ELSE.
      lv_expected_system = iv_system_id.
    ENDIF.
    TRANSLATE lv_expected_system TO UPPER CASE.

    IF iv_date IS INITIAL.
      lv_check_date = sy-datum.
    ELSE.
      lv_check_date = iv_date.
    ENDIF.

    verify_signature(
      EXPORTING
        iv_license_key = iv_license_key
      IMPORTING
        ev_payload     = lv_payload
        ev_error       = lv_error ).

    IF lv_error IS NOT INITIAL.
      rs_result-detail = lv_error.
      RETURN.
    ENDIF.

    lv_version = get_field(
      iv_payload = lv_payload
      iv_name    = 'version' ).
    lv_product = get_field(
      iv_payload = lv_payload
      iv_name    = 'product' ).
    lv_system = get_field(
      iv_payload = lv_payload
      iv_name    = 'system' ).
    lv_valid_to_text = get_field(
      iv_payload = lv_payload
      iv_name    = 'valid_to' ).

    TRANSLATE lv_product TO UPPER CASE.
    TRANSLATE lv_system TO UPPER CASE.

    IF lv_version <> '1'.
      rs_result-detail = 'Unsupported license format'.
      RETURN.
    ENDIF.

    IF lv_product IS INITIAL OR lv_product <> lv_expected_product.
      rs_result-detail = 'License product does not match'.
      RETURN.
    ENDIF.

    IF lv_system IS INITIAL OR lv_system <> lv_expected_system.
      rs_result-detail = 'License system does not match'.
      RETURN.
    ENDIF.

    IF strlen( lv_valid_to_text ) <> 8.
      rs_result-detail = 'License validity date is malformed'.
      RETURN.
    ENDIF.

    IF lv_valid_to_text CN '0123456789'.
      rs_result-detail = 'License validity date is malformed'.
      RETURN.
    ENDIF.

    lv_valid_to = lv_valid_to_text.
    CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
      EXPORTING
        date                      = lv_valid_to
      EXCEPTIONS
        plausibility_check_failed = 1
        OTHERS                    = 2.
    IF sy-subrc <> 0.
      rs_result-detail = 'License validity date is invalid'.
      RETURN.
    ENDIF.

    rs_result-product = lv_product.
    rs_result-system_id = lv_system.
    rs_result-valid_to = lv_valid_to.

    IF lv_valid_to < lv_check_date.
      rs_result-detail = 'License has expired'.
      RETURN.
    ENDIF.

    rs_result-valid = abap_true.
    rs_result-detail = 'License is valid'.
  ENDMETHOD.

  METHOD verify_signature.
    DATA lv_key_b64 TYPE string.
    DATA lv_signed_x TYPE xstring.
    DATA lv_signed_len TYPE ssfparms-sigdatalen.
    DATA lv_output_len TYPE ssfparms-outdatalen.
    DATA lv_output_x TYPE xstring.
    DATA lv_cert_b64 TYPE string.
    DATA lv_public_cert TYPE xstring.
    DATA lv_verify_profile TYPE ssfparms-pab.
    DATA lv_crc TYPE ssfparms-ssfcrc.
    DATA lv_verify_subrc TYPE sysubrc.
    DATA lo_verify_pse TYPE REF TO cl_abap_pse.
    DATA lx_error TYPE REF TO cx_root.
    DATA lx_cleanup TYPE REF TO cx_abap_pse.
    DATA ls_verify_result TYPE ssfinfo.
    DATA lt_signed TYPE STANDARD TABLE OF ssfbin.
    DATA lt_verify_input TYPE STANDARD TABLE OF ssfbin.
    DATA lt_output TYPE STANDARD TABLE OF ssfbin.
    DATA lt_verify_results TYPE STANDARD TABLE OF ssfinfo.
    DATA lt_certificates TYPE STANDARD TABLE OF ssfcertlin.

    CLEAR: ev_payload, ev_error.

    IF strlen( iv_license_key ) <= 5.
      ev_error = 'License key is missing or malformed'.
      RETURN.
    ENDIF.

    IF iv_license_key(5) <> gc_prefix.
      ev_error = 'Unsupported license key prefix'.
      RETURN.
    ENDIF.

    lv_key_b64 = iv_license_key+5.

    CALL FUNCTION 'SSFC_BASE64_DECODE'
      EXPORTING
        b64data = lv_key_b64
      IMPORTING
        bindata = lv_signed_x
      EXCEPTIONS
        OTHERS  = 1.
    IF sy-subrc <> 0 OR lv_signed_x IS INITIAL.
      ev_error = 'License key is not valid Base64'.
      RETURN.
    ENDIF.

    lv_signed_len = xstrlen( lv_signed_x ).
    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING
        buffer        = lv_signed_x
      IMPORTING
        output_length = lv_signed_len
      TABLES
        binary_tab    = lt_signed.
    IF sy-subrc <> 0 OR lt_signed IS INITIAL.
      ev_error = 'License signature could not be decoded'.
      RETURN.
    ENDIF.

    lv_cert_b64 =
      gc_cert_01 &&
      gc_cert_02 &&
      gc_cert_03 &&
      gc_cert_04 &&
      gc_cert_05 &&
      gc_cert_06 &&
      gc_cert_07 &&
      gc_cert_08 &&
      gc_cert_09 &&
      gc_cert_10 &&
      gc_cert_11.

    CALL FUNCTION 'SSFC_BASE64_DECODE'
      EXPORTING
        b64data = lv_cert_b64
      IMPORTING
        bindata = lv_public_cert
      EXCEPTIONS
        OTHERS  = 1.
    IF sy-subrc <> 0 OR lv_public_cert IS INITIAL.
      ev_error = 'Pinned license certificate is invalid'.
      RETURN.
    ENDIF.

    TRY.
        CREATE OBJECT lo_verify_pse.
        lo_verify_pse->add_trusted_certificate(
          iv_certificate = lv_public_cert ).
        lv_verify_profile = lo_verify_pse->get_mem_pse_name( ).

        CALL FUNCTION 'SSF_KRN_VERIFY'
          EXPORTING
            str_format                   = gc_format
            b_inc_certs                  = space
            b_inenc                      = abap_true
            b_outdec                     = abap_true
            io_spec                      = 'T'
            ostr_signed_data_l           = lv_signed_len
            ostr_input_data_l            = 0
            str_pab                      = lv_verify_profile
            str_pab_password             = space
          IMPORTING
            ostr_output_data_l           = lv_output_len
            crc                          = lv_crc
          TABLES
            ostr_signed_data             = lt_signed
            ostr_input_data              = lt_verify_input
            signer_result_list           = lt_verify_results
            ostr_output_data             = lt_output
            certificatelist              = lt_certificates
          EXCEPTIONS
            ssf_krn_error                = 1
            ssf_krn_noop                 = 2
            ssf_krn_nomemory             = 3
            ssf_krn_opinv                = 4
            ssf_krn_nossflib             = 5
            ssf_krn_input_data_error     = 6
            ssf_krn_invalid_par          = 7
            ssf_krn_invalid_parlen       = 8
            ssf_fb_input_parameter_error = 9
            OTHERS                       = 10.
        lv_verify_subrc = sy-subrc.

        READ TABLE lt_verify_results
          INTO ls_verify_result INDEX 1.
        IF lv_verify_subrc <> 0 OR
           lv_crc <> 0 OR
           sy-subrc <> 0 OR
           ls_verify_result-result <> gc_result_ok OR
           lv_output_len <= 0.
          ev_error = 'License signature verification failed'.
        ELSE.
          CALL FUNCTION 'SCMS_BINARY_TO_XSTRING'
            EXPORTING
              input_length = lv_output_len
            IMPORTING
              buffer       = lv_output_x
            TABLES
              binary_tab   = lt_output
            EXCEPTIONS
              OTHERS       = 1.
          IF sy-subrc <> 0 OR lv_output_x IS INITIAL.
            ev_error = 'Verified license payload could not be read'.
          ELSE.
            cl_abap_conv_in_ce=>create(
              encoding = 'UTF-8'
              input    = lv_output_x )->read(
                IMPORTING
                  data = ev_payload ).
          ENDIF.
        ENDIF.
      CATCH cx_root INTO lx_error.
        ev_error = lx_error->get_text( ).
    ENDTRY.

    IF lo_verify_pse IS BOUND.
      TRY.
          lo_verify_pse->clean_up( ).
        CATCH cx_abap_pse INTO lx_cleanup.
          IF ev_error IS INITIAL.
            ev_error = lx_cleanup->get_text( ).
          ENDIF.
      ENDTRY.
    ENDIF.

    IF ev_error IS INITIAL AND ev_payload IS INITIAL.
      ev_error = 'Verified license payload is empty'.
    ENDIF.
  ENDMETHOD.

  METHOD get_field.
    DATA lt_tokens TYPE STANDARD TABLE OF string.
    DATA lv_token TYPE string.
    DATA lv_name TYPE string.
    DATA lv_value TYPE string.
    DATA lv_offset TYPE i.
    DATA lv_value_offset TYPE i.

    CLEAR rv_value.
    SPLIT iv_payload AT ';' INTO TABLE lt_tokens.

    LOOP AT lt_tokens INTO lv_token.
      CLEAR: lv_name, lv_value, lv_offset.
      FIND FIRST OCCURRENCE OF '=' IN lv_token
        MATCH OFFSET lv_offset.
      IF sy-subrc <> 0 OR lv_offset <= 0.
        CONTINUE.
      ENDIF.

      lv_name = lv_token(lv_offset).
      lv_value_offset = lv_offset + 1.
      lv_value = lv_token+lv_value_offset.
      TRANSLATE lv_name TO LOWER CASE.

      IF lv_name = iv_name.
        rv_value = lv_value.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
