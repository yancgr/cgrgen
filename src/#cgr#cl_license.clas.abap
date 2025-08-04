class /CGR/CL_LICENSE definition
  public
  create public .

public section.

  class-methods CHECK
    importing
      !IV_PRODUCT type STRING
    returning
      value(RV_VALID) type SAP_BOOL .
protected section.
private section.

  constants GC_SALT type XSTRING value '95357C01476B86040EF4C4DFEE492C1D' ##NO_TEXT.
  constants GC_MAGIC_STRING type STRING value 'Q0dSIFNvZnR3YXJlIEluYy4=' ##NO_TEXT.
  constants C_OBFUSCATION_GUID type STRING value '30206990-08BE-13D6-1226-030CB51EC008' ##NO_TEXT.

  class-methods DECRYPT
    importing
      !IV_KEY_ENCRYPTED type XSTRING
    returning
      value(RV_KEY_DECRYPTED) type STRING
    raising
      CX_SEC_SXML_ENCRYPT_ERROR .
  class-methods DEOBFUSCATE
    importing
      !IV_STRING type STRING
    returning
      value(RV_DEOBFUSCATED) type STRING .
ENDCLASS.



CLASS /CGR/CL_LICENSE IMPLEMENTATION.


  method CHECK.

    data lv_key_encrypted type string.
    data lv_key_decrypted type string.
    data ls_key_fields type /CGR/LICENSE_KEY_FIELDS.
    data lo_ex type ref to CX_SEC_SXML_ENCRYPT_ERROR.
    DATA lv_xored_string TYPE string.
    data lv_deobfuscated type string.
    data lv_encrypted_xstr    TYPE xstring.
    data lv_obfuscated_payload type string.
    data lv_decrypted_payload type string.

    select single product_key into lv_key_encrypted from /CGR/LICENSE
      where product_name = iv_product.

    try.

      CALL FUNCTION 'SSFC_BASE64_DECODE'
        EXPORTING
          b64data = lv_key_encrypted
        IMPORTING
          bindata = lv_encrypted_xstr
        EXCEPTIONS
          OTHERS    = 1.


      lv_decrypted_payload = DECRYPT( IV_key_ENCRYPTED = lv_encrypted_xstr ).

      " Step 3: Extract the obfuscated payload from between the markers.
      " This robustly handles any padding issues.
      DATA: lv_payload_start TYPE i,
            lv_payload_end   TYPE i,
            lv_payload_len   TYPE i.

      FIND '[START]' IN lv_decrypted_payload MATCH OFFSET lv_payload_start.
      IF sy-subrc <> 0.
        clear rv_valid.
        RETURN.
      ENDIF.
      " Move offset past the marker itself
      lv_payload_start = lv_payload_start + 7. " Length of '[START]'

      FIND '[END]' IN lv_decrypted_payload MATCH OFFSET lv_payload_end.
      IF sy-subrc <> 0.
        clear rv_valid.
        RETURN.
      ENDIF.

      lv_payload_len = lv_payload_end - lv_payload_start.
      IF lv_payload_len < 0.
        clear rv_valid.
        RETURN.
      ENDIF.

      lv_obfuscated_payload = lv_decrypted_payload+lv_payload_start(lv_payload_len).

      lv_deobfuscated = deobfuscate( lv_obfuscated_payload ).

      SPLIT lv_deobfuscated AT ';' INTO ls_key_fields-SYSTEM_ID ls_key_fields-VALID_TO.

      if ls_key_fields-SYSTEM_ID = sy-SYSID and ls_key_fields-VALID_TO >= sy-datum.
        rv_valid = abap_true.
      else.
        rv_valid = abap_false.
      endif.

    catch CX_SEC_SXML_ENCRYPT_ERROR into lo_ex.
      rv_valid = abap_false.
    endtry.


  endmethod.


  method DECRYPT.

    data lv_message_decrypted type xstring.
    DATA lt_binary TYPE STANDARD TABLE OF x255.
    data lv_length type i.

    check iv_key_encrypted is not initial.

    cl_sec_sxml_writer=>decrypt(
      EXPORTING
        ciphertext = iv_key_encrypted
        key        =  GC_SALT
        algorithm =  cl_sec_sxml_writer=>co_aes128_algorithm
      IMPORTING
        plaintext =  lv_message_decrypted ).

    "Convert xstring to binary
    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING
        buffer        = lv_message_decrypted
      IMPORTING
        output_length = lv_length
      TABLES
        binary_tab    = lt_binary.

    "Binary to string
    CALL FUNCTION 'SCMS_BINARY_TO_STRING'
      EXPORTING
        input_length = lv_length
      IMPORTING
        text_buffer  = rv_key_decrypted
      TABLES
        binary_tab   = lt_binary
      EXCEPTIONS
        failed       = 1
        OTHERS       = 2.

  endmethod.


  method DEOBFUSCATE.
   DATA: l_x           TYPE x,
          l_off         TYPE i,
          l_off2        TYPE i,
          l_reverse_key TYPE string,
          l_key         TYPE string,
          l_xkey        TYPE xstring,
          lx_data_in    TYPE xstring,
          lx_data_out   TYPE xstring.

    " Base64 decode the input string to get the raw data for XORing.
    CALL FUNCTION 'SSFC_BASE64_DECODE'
      EXPORTING
        b64data = iv_string
      IMPORTING
        bindata = lx_data_in
      EXCEPTIONS
        OTHERS    = 1.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Build the obfuscation key from the GUID.
    CONCATENATE c_obfuscation_guid+0(8)  c_obfuscation_guid+9(4)
                c_obfuscation_guid+14(4) c_obfuscation_guid+19(4)
                c_obfuscation_guid+24(12) INTO l_reverse_key.
    l_off = 32.
    DO 16 TIMES.
      l_off = l_off - 2.
      CONCATENATE l_key l_reverse_key+l_off(2) INTO l_key.
    ENDDO.
    l_xkey = l_key.

    " XOR the data with the key.
    l_off = 0.
    l_off2 = 0.
    DO ( xstrlen( lx_data_in ) ) TIMES.
      l_x = lx_data_in+l_off(1) BIT-XOR l_xkey+l_off2(1).
      CONCATENATE lx_data_out l_x INTO lx_data_out IN BYTE MODE.
      l_off = l_off + 1.
      l_off2 = ( l_off2 + 1 ) MOD 16.
    ENDDO.

    " Convert the result back to a string.
    TRY.
        CALL METHOD cl_abap_conv_in_ce=>create( input = lx_data_out )->read(
          IMPORTING
            data = rv_deobfuscated ).
      CATCH cx_root.
        CLEAR rv_deobfuscated.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
