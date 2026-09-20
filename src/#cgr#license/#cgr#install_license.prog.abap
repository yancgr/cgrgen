REPORT /cgr/install_license.

TYPES ty_file_line TYPE c LENGTH 4096.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(20) gv_prod FOR FIELD p_prod.
    PARAMETERS p_prod TYPE /cgr/product_name OBLIGATORY.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(20) gv_file FOR FIELD p_file.
    PARAMETERS p_file TYPE string LOWER CASE OBLIGATORY
                      VISIBLE LENGTH 55.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN COMMENT /1(79) gv_hint.
SELECTION-SCREEN END OF BLOCK b1.

INITIALIZATION.
  gv_prod = 'Product'.
  gv_file = 'License File'.
  gv_hint = 'Select the customer license text file, then execute.'.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.
  DATA lt_files TYPE filetable.
  DATA ls_file TYPE file_table.
  DATA lv_file_count TYPE i.
  DATA lv_user_action TYPE i.

  CALL METHOD cl_gui_frontend_services=>file_open_dialog
    EXPORTING
      window_title      = 'Select CGR license file'
      default_extension = 'txt'
      file_filter       = 'Text files (*.txt)|*.txt|All files (*.*)|*.*|'
      multiselection    = abap_false
    CHANGING
      file_table        = lt_files
      rc                = lv_file_count
      user_action       = lv_user_action
    EXCEPTIONS
      file_open_dialog_failed = 1
      cntl_error             = 2
      error_no_gui           = 3
      not_supported_by_gui   = 4
      OTHERS                 = 5.

  IF sy-subrc = 0 AND
     lv_user_action = cl_gui_frontend_services=>action_ok AND
     lv_file_count > 0.
    READ TABLE lt_files INTO ls_file INDEX 1.
    IF sy-subrc = 0.
      p_file = ls_file-filename.
    ENDIF.
  ENDIF.

START-OF-SELECTION.
  DATA lt_file_lines TYPE STANDARD TABLE OF ty_file_line.
  DATA lv_file_line TYPE ty_file_line.
  DATA lv_file_length TYPE i.
  DATA lv_filename TYPE string.
  DATA lv_license_key TYPE string.
  DATA lv_product TYPE string.
  DATA lv_prefix_offset TYPE i.
  DATA lv_old_count TYPE i.
  DATA lv_runtime_valid TYPE sap_bool.
  DATA ls_validation TYPE /cgr/cl_license=>ty_validation_result.
  DATA ls_license TYPE /cgr/license.

  lv_product = p_prod.
  TRANSLATE lv_product TO UPPER CASE.
  lv_filename = p_file.

  CALL METHOD cl_gui_frontend_services=>gui_upload
    EXPORTING
      filename                = lv_filename
      filetype                = 'ASC'
      read_by_line            = abap_true
    IMPORTING
      filelength              = lv_file_length
    CHANGING
      data_tab                = lt_file_lines
    EXCEPTIONS
      file_open_error         = 1
      file_read_error         = 2
      no_batch                = 3
      gui_refuse_filetransfer = 4
      invalid_type            = 5
      no_authority            = 6
      unknown_error           = 7
      bad_data_format         = 8
      header_not_allowed      = 9
      separator_not_allowed   = 10
      header_too_long         = 11
      unknown_dp_error        = 12
      access_denied           = 13
      dp_out_of_memory        = 14
      disk_full               = 15
      dp_timeout              = 16
      not_supported_by_gui    = 17
      error_no_gui            = 18
      OTHERS                  = 19.
  IF sy-subrc <> 0 OR lt_file_lines IS INITIAL.
    WRITE: / 'License installation failed:',
             'The selected license file could not be read.'.
    RETURN.
  ENDIF.

  LOOP AT lt_file_lines INTO lv_file_line.
    lv_license_key = lv_license_key && lv_file_line.
  ENDLOOP.

  REPLACE ALL OCCURRENCES OF ` ` IN lv_license_key WITH ``.
  REPLACE ALL OCCURRENCES OF
    cl_abap_char_utilities=>horizontal_tab IN lv_license_key WITH ``.
  REPLACE ALL OCCURRENCES OF
    cl_abap_char_utilities=>cr_lf IN lv_license_key WITH ``.
  REPLACE ALL OCCURRENCES OF
    cl_abap_char_utilities=>newline IN lv_license_key WITH ``.

  FIND FIRST OCCURRENCE OF 'CGR1:' IN lv_license_key
    MATCH OFFSET lv_prefix_offset.
  IF sy-subrc <> 0.
    WRITE: / 'License installation failed:',
             'The file does not contain a CGR1: license key.'.
    RETURN.
  ENDIF.

  IF lv_prefix_offset > 0.
    lv_license_key = lv_license_key+lv_prefix_offset.
  ENDIF.

  IF strlen( lv_license_key ) > 1000.
    WRITE: / 'License installation failed:',
             'The license key exceeds the 1000-character storage limit.'.
    RETURN.
  ENDIF.

  ls_validation = /cgr/cl_license=>validate_key(
    iv_license_key = lv_license_key
    iv_product     = lv_product
    iv_date        = sy-datum ).

  IF ls_validation-valid <> abap_true.
    WRITE: / 'License installation failed:', ls_validation-detail.
    RETURN.
  ENDIF.

  SELECT COUNT( * )
    FROM /cgr/license
    INTO lv_old_count
    WHERE product_name = lv_product.

  DELETE FROM /cgr/license
    WHERE product_name = lv_product.

  CLEAR ls_license.
  ls_license-product_name = lv_product.
  ls_license-product_key = lv_license_key.
  INSERT /cgr/license FROM ls_license.
  IF sy-subrc <> 0.
    ROLLBACK WORK.
    WRITE: / 'License installation failed:',
             'The license record could not be written.'.
    RETURN.
  ENDIF.

  lv_runtime_valid = /cgr/cl_license=>check( lv_product ).
  IF lv_runtime_valid <> abap_true.
    ROLLBACK WORK.
    WRITE: / 'License installation failed:',
             'The stored license failed the runtime check.'.
    RETURN.
  ENDIF.

  COMMIT WORK AND WAIT.

  IF lv_old_count > 0.
    WRITE: / 'License replaced successfully.'.
  ELSE.
    WRITE: / 'License installed successfully.'.
  ENDIF.
  WRITE: / 'Product:', ls_validation-product,
         / 'System ID:', ls_validation-system_id,
         / 'Valid Until:', ls_validation-valid_to.
