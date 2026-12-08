CLASS zcl_data_uploader DEFINITION
  PUBLIC
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_http_service_extension .

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA: tablename  TYPE string.
    DATA: filename   TYPE string.
    DATA: fileext    TYPE string.
    DATA: dataoption TYPE string.
    DATA: filedata   TYPE string.

    METHODS: get_input_field_value IMPORTING name         TYPE string
                                             dataref      TYPE data
                                   RETURNING VALUE(value) TYPE string.
    METHODS: get_html RETURNING VALUE(ui_html) TYPE string.

    METHODS: get_col_letter IMPORTING idx           TYPE i
                            RETURNING VALUE(letter) TYPE string.

    METHODS: download_table IMPORTING table_name TYPE string
                                      format     TYPE string
                            EXPORTING content    TYPE string
                                      error      TYPE string.
ENDCLASS.

CLASS zcl_data_uploader IMPLEMENTATION.

  METHOD if_http_service_extension~handle_request.

    CASE request->get_method(  ).

*--------------------------------------------------------------------*
* GET : return the UI, or table name suggestions
*--------------------------------------------------------------------*
      WHEN CONV string( if_web_http_client=>get ).

              DATA(dl_table) = to_upper( condense( request->get_header_field( 'sap-download-table' ) ) ).
        IF dl_table IS NOT INITIAL.
          DATA(dl_format) = to_lower( condense( request->get_header_field( 'sap-download-format' ) ) ).
          IF dl_table NP 'Z*' AND dl_table NP 'Y*'.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = `Only custom tables (Z*/Y*) can be downloaded` ).
            response->set_text( `Only custom tables (Z*/Y*) can be downloaded` ).
            RETURN.
          ENDIF.
          IF xco_cp_abap_repository=>object->tabl->database_table->for(
               iv_name = CONV #( dl_table ) )->exists( ) = abap_false.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = |Table { dl_table } does not exist| ).
            response->set_text( |Table { dl_table } does not exist| ).
            RETURN.
          ENDIF.
          IF dl_format <> `json` AND dl_format <> `xlsx`.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = `Format must be json or xlsx` ).
            response->set_text( `Format must be json or xlsx` ).
            RETURN.
          ENDIF.
          download_table( EXPORTING table_name = dl_table
                                    format     = dl_format
                          IMPORTING content    = DATA(dl_content)
                                    error      = DATA(dl_error) ).
          IF dl_error IS NOT INITIAL.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = `Download failed` ).
            response->set_text( dl_error ).
            RETURN.
          ENDIF.
          response->set_text( dl_content ).
          RETURN.
        ENDIF.

        DATA(sap_table_request) = request->get_header_field( 'sap-table-request' ).
        IF sap_table_request IS INITIAL.
          response->set_text( get_html(   ) ).
        ELSE.
          DATA(name_filter) = xco_cp_abap_repository=>object_name->get_filter(
                               xco_cp_abap_sql=>constraint->contains_pattern( to_upper( sap_table_request ) && '%' )  ).
          DATA(objects) = xco_cp_abap_repository=>objects->tabl->where( VALUE #(
                              ( name_filter ) ) )->in( xco_cp_abap=>repository  )->get(  ).
          DATA(res) = `[`.
          LOOP AT objects INTO DATA(object).
            res &&= |\{ "TABLE_NAME": "{ object->name }" \}|.
            IF sy-tabix NE lines( objects ).
              res &&= `,`.
            ENDIF.
          ENDLOOP.
          res &&= `]`.
          response->set_text( res ).
        ENDIF.

*--------------------------------------------------------------------*
* POST : delete all data (Delete button) OR upload a file
*--------------------------------------------------------------------*
      WHEN CONV string( if_web_http_client=>post ).

* ---- Delete all data request (sent by the Delete button) ----
        DATA(delete_table) = to_upper( condense( request->get_header_field( 'sap-delete-table' ) ) ).
        IF delete_table IS NOT INITIAL.
          " Only custom tables may be cleared
          IF delete_table NP 'Z*' AND delete_table NP 'Y*'.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = `Only custom tables (Z*/Y*) can be cleared` ).
            response->set_text( `Only custom tables (Z*/Y*) can be cleared` ).
            RETURN.
          ENDIF.
          IF xco_cp_abap_repository=>object->tabl->database_table->for(
               iv_name = CONV #( delete_table ) )->exists( ) = abap_false.
            response->set_status( i_code = if_web_http_status=>bad_request
                                  i_reason = |Table { delete_table } does not exist| ).
            response->set_text( |Table { delete_table } does not exist| ).
            RETURN.
          ENDIF.
          TRY.
              DELETE FROM (delete_table).
              response->set_status( i_code = if_web_http_status=>ok
                                    i_reason = `Table cleared` ).
              response->set_text( |All data deleted from { delete_table } ({ sy-dbcnt } rows)| ).
            CATCH cx_sy_open_sql_db INTO DATA(del_exception).
              response->set_status( i_code = if_web_http_status=>bad_request
                                    i_reason = del_exception->get_text( ) ).
              response->set_text( del_exception->get_text( ) ).
          ENDTRY.
          RETURN.
        ENDIF.

* ---- File upload ----
* the request comes in with metadata around the actual file data,
* extract the filename and fileext from this metadata as well as the raw file data.
        SPLIT request->get_text(  )  AT cl_abap_char_utilities=>cr_lf INTO TABLE DATA(content).
        READ TABLE content REFERENCE INTO DATA(content_item) INDEX 2.
        IF sy-subrc = 0.
          SPLIT content_item->* AT ';' INTO TABLE DATA(content_dis).
          READ TABLE content_dis REFERENCE INTO DATA(content_dis_item) INDEX 3.
          IF sy-subrc = 0.
            SPLIT content_dis_item->* AT '=' INTO DATA(fn) filename.
            REPLACE ALL OCCURRENCES OF `"` IN filename WITH space.
            CONDENSE filename NO-GAPS.
            SPLIT filename AT '.' INTO filename fileext.
          ENDIF.
        ENDIF.
        DELETE content FROM 1 TO 4.                                          " Get rid of the first 4 lines
        DELETE content FROM ( lines( content ) - 8 ) TO lines( content ).    " get rid of the last 9 lines
        LOOP AT content REFERENCE INTO content_item.                         " put it all back together again
          filedata = filedata && content_item->*.
        ENDLOOP.

* Unpack input field values such as tablename, dataoption, etc.
        DATA(ui_data) = request->get_form_field(  `filetoupload-data` ).
        DATA(ui_dataref) = /ui2/cl_json=>generate( json = ui_data ).
        IF ui_dataref IS BOUND.
          ASSIGN ui_dataref->* TO FIELD-SYMBOL(<ui_dataref>).
          tablename  = me->get_input_field_value( name = `TABLENAME`  dataref = <ui_dataref> ).
          dataoption = me->get_input_field_value( name = `DATAOPTION` dataref = <ui_dataref> ).
        ENDIF.

* Check table name is valid.
        IF xco_cp_abap_repository=>object->tabl->database_table->for(
                             iv_name =  CONV #( tablename ) )->exists(  ) = abap_false
          OR tablename IS INITIAL.
          response->set_status( i_code = if_web_http_status=>bad_request
                                i_reason = |Table name { tablename } not valid or does not exist| ).
          response->set_text( |Table name { tablename } not valid or does not exist| ).
          RETURN.
        ENDIF.

* Check file extension is valid, only json today.
        IF fileext <> `json`.
          response->set_status( i_code = if_web_http_status=>bad_request
                                i_reason = `File type not supported` ).
          response->set_text( `File type not supported` ).
          RETURN.
        ENDIF.

* Load the data to the table via dynamic internal table
        DATA: dynamic_table TYPE REF TO data.
        FIELD-SYMBOLS: <table_structure> TYPE table.
        TRY.
            CREATE DATA dynamic_table TYPE TABLE OF (tablename).
            ASSIGN dynamic_table->* TO <table_structure>.
          CATCH cx_sy_create_data_error INTO DATA(cd_exception).
            response->set_status( i_code = if_web_http_status=>bad_request
                                 i_reason = cd_exception->get_text(  ) ).
            response->set_text( cd_exception->get_text(  )  ).
            RETURN.
        ENDTRY.

        /ui2/cl_json=>deserialize( EXPORTING json = filedata
                                   pretty_name = /ui2/cl_json=>pretty_mode-none
                                   CHANGING data = <table_structure> ).

* Stop if nothing could be parsed (otherwise "success" would be reported for 0 rows)
        IF lines( <table_structure> ) = 0.
          response->set_status( i_code = if_web_http_status=>bad_request
                                i_reason = `No rows parsed from file` ).
          response->set_text( `No rows parsed from file. Check the JSON format and field names.` ).
          RETURN.
        ENDIF.

* Always assign a fresh UUID to every row (ignore whatever the file contained)
        LOOP AT <table_structure> ASSIGNING FIELD-SYMBOL(<row>).
          ASSIGN COMPONENT 'UUID' OF STRUCTURE <row> TO FIELD-SYMBOL(<uuid>).
          IF sy-subrc = 0.
            DATA(uuid_type) = cl_abap_typedescr=>describe_by_data( <uuid> ).
            IF uuid_type->type_kind = cl_abap_typedescr=>typekind_hex
               AND uuid_type->length = 16.
              TRY.
                  <uuid> = cl_system_uuid=>create_uuid_x16_static( ).
                CATCH cx_uuid_error INTO DATA(uuid_err).
                  response->set_status( i_code = if_web_http_status=>bad_request
                                        i_reason = uuid_err->get_text( ) ).
                  response->set_text( uuid_err->get_text( ) ).
                  RETURN.
              ENDTRY.
            ENDIF.
          ENDIF.
        ENDLOOP.

        TRY.
            CASE dataoption.
              WHEN `1`.   " Replace: clear table, then load fresh data
                DELETE FROM (tablename).
                MODIFY (tablename) FROM TABLE @<table_structure>.
              WHEN `2`.   " Modify: upsert - update existing rows by key, insert new ones
                MODIFY (tablename) FROM TABLE @<table_structure>.
              WHEN OTHERS. " Append (0, default): insert only, fails on duplicate key
                INSERT (tablename) FROM TABLE @<table_structure>.
            ENDCASE.
            IF sy-subrc = 0.
              response->set_status( i_code = if_web_http_status=>ok
                                    i_reason = `Table updated successfully` ).
              response->set_text( |Table updated successfully ({ lines( <table_structure> ) } rows)| ).
            ENDIF.
          CATCH cx_sy_open_sql_db INTO DATA(db_exception).
            response->set_status( i_code = if_web_http_status=>bad_request
                                 i_reason = db_exception->get_text(  ) ).
            response->set_text( db_exception->get_text(  )  ).
            RETURN.
        ENDTRY.

    ENDCASE.
  ENDMETHOD.


  METHOD get_input_field_value.
    FIELD-SYMBOLS: <value> TYPE data,
                   <field> TYPE any.
    ASSIGN COMPONENT name  OF STRUCTURE dataref TO <field>.
    IF <field> IS ASSIGNED.
      ASSIGN <field>->* TO <value>.
      value = condense( <value> ).
    ENDIF.
  ENDMETHOD.


  METHOD get_html.
    ui_html =
    |<!DOCTYPE HTML> \n| &&
     |<html> \n| &&
     |<head> \n| &&
     |    <meta http-equiv="X-UA-Compatible" content="IE=edge"> \n| &&
     |    <meta http-equiv='Content-Type' content='text/html;charset=UTF-8' /> \n| &&
     |    <title>ABAP File Uploader</title> \n| &&
     |    <script id="sap-ui-bootstrap" src="https://sapui5.hana.ondemand.com/resources/sap-ui-core.js" \n| &&
     |        data-sap-ui-theme="sap_fiori_3_dark" data-sap-ui-xx-bindingSyntax="complex" data-sap-ui-compatVersion="edge" \n| &&
     |        data-sap-ui-async="true"> \n| &&
     |    </script> \n| &&
     |    <script> \n| &&
     |        sap.ui.require(['sap/ui/core/Core'], (oCore) => \{ \n| &&
     | \n| &&
     |            sap.ui.getCore().loadLibrary("sap.f", \{ \n| &&
     |                async: true \n| &&
     |            \}).then(() => \{ \n| &&
     |                let shell = new sap.f.ShellBar("shell") \n| &&
     |                shell.setTitle("ABAP File Uploader") \n| &&
     |                shell.setShowCopilot(true) \n| &&
     |                shell.setShowSearch(true) \n| &&
     |                shell.setShowNotifications(true) \n| &&
     |                shell.setShowProductSwitcher(true) \n| &&
     |                shell.placeAt("uiArea") \n| &&
     |                sap.ui.getCore().loadLibrary("sap.ui.layout", \{ \n| &&
     |                    async: true \n| &&
     |                \}).then(() => \{ \n| &&
     |                    let layout = new sap.ui.layout.VerticalLayout("layout") \n| &&
     |                    layout.placeAt("uiArea") \n| &&
     |                    let line2 = new sap.ui.layout.HorizontalLayout("line2") \n| &&
     |                    let line3 = new sap.ui.layout.HorizontalLayout("line3") \n| &&
     |                    let line4 = new sap.ui.layout.HorizontalLayout("line4") \n| &&
     |                    sap.ui.getCore().loadLibrary("sap.m", \{ \n| &&
     |                        async: true \n| &&
     |                    \}).then(() => \{\}) \n| &&
     | \n| &&
     |                    // ---------- Upload button ---------- \n| &&
     |                    let button = new sap.m.Button("button") \n| &&
     |                    button.setText("Upload File") \n| &&
     |                    button.attachPress(function () \{ \n| &&
     |                        let oFileUploader = oCore.byId("fileToUpload") \n| &&
     |                        if (!oFileUploader.getValue()) \{ \n| &&
     |                            sap.m.MessageToast.show("Choose a file first") \n| &&
     |                            return \n| &&
     |                        \} \n| &&
     |                        let oInput = oCore.byId("tablename") \n| &&
     |                        let oGroup = oCore.byId("grpDataOptions") \n| &&
     |                        if (!oInput.getValue())\{ \n| &&
     |                            sap.m.MessageToast.show("Target Table is Required") \n| &&
     |                            return \n| &&
     |                        \} \n| &&
     |                       let param = oCore.byId("uploadParam") \n| &&
     |                       param.setValue( oInput.getValue() ) \n| &&
     |                       oFileUploader.getParameters() \n| &&
     |                       oFileUploader.setAdditionalData(JSON.stringify(\{tablename: oInput.getValue(), \n| &&
     |                           dataOption: oGroup.getSelectedIndex() \})) \n| &&
     |                       oFileUploader.upload() \n| &&
     |                    \}) \n| &&
     | \n| &&
     |                    // ---------- Delete button ---------- \n| &&
     |                    let delButton = new sap.m.Button("deleteButton") \n| &&
     |                    delButton.setText("Delete All Data") \n| &&
     |                    delButton.setType("Reject") \n| &&
     |                    delButton.attachPress(function () \{ \n| &&
     |                        let oTable = oCore.byId("tablename") \n| &&
     |                        if (!oTable.getValue()) \{ \n| &&
     |                            sap.m.MessageToast.show("Target Table is Required") \n| &&
     |                            return \n| &&
     |                        \} \n| &&
     |                        if (!confirm("Delete ALL data from table " + oTable.getValue() + "?")) \{ \n| &&
     |                            return \n| &&
     |                        \} \n| &&
     |                        jQuery.ajax(\{ \n| &&
     |                            method: "POST", \n| &&
     |                            timeout: 30000, \n| &&
     |                            headers: \{ "sap-delete-table": oTable.getValue() \}, \n| &&
     |                            success: function (res) \{ alert(res) \}, \n| &&
     |                            error: function (err) \{ alert(err.responseText) \} \n| &&
     |                        \}) \n| &&
     |                    \}) \n| &&
     | \n| &&
     |                    // ---------- Download logic ---------- \n| &&
     |                    function doDownload(fmt) \{ \n| &&
     |                        let oTable = oCore.byId("tablename") \n| &&
     |                        if (!oTable.getValue()) \{ \n| &&
     |                            sap.m.MessageToast.show("Target Table is Required") \n| &&
     |                            return \n| &&
     |                        \} \n| &&
     |                        let tname = oTable.getValue().toLowerCase() \n| &&
     |                        jQuery.ajax(\{ \n| &&
     |                            method: "GET", \n| &&
     |                            timeout: 120000, \n| &&
     |                            dataType: "text", \n| &&
     |                            headers: \{ "sap-download-table": oTable.getValue(), "sap-download-format": fmt \}, \n| &&
     |                            success: function (res) \{ \n| &&
     |                                let blob \n| &&
     |                                if (fmt === "xlsx") \{ \n| &&
     |                                    let bin = atob(res) \n| &&
     |                                    let bytes = new Uint8Array(bin.length) \n| &&
     |                                    for (let i = 0; i < bin.length; i++) \{ bytes[i] = bin.charCodeAt(i) \} \n| &&
     |                                    blob = new Blob([bytes], \{ type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" \}) \n| &&
     |                                \} else \{ \n| &&
     |                                    blob = new Blob([res], \{ type: "application/json" \}) \n| &&
     |                                \} \n| &&
     |                                let a = document.createElement("a") \n| &&
     |                                a.href = URL.createObjectURL(blob) \n| &&
     |                                a.download = tname + "." + fmt \n| &&
     |                                document.body.appendChild(a) \n| &&
     |                                a.click() \n| &&
     |                                document.body.removeChild(a) \n| &&
     |                                URL.revokeObjectURL(a.href) \n| &&
     |                            \}, \n| &&
     |                            error: function (err) \{ alert(err.responseText) \} \n| &&
     |                        \}) \n| &&
     |                    \} \n| &&
     |                    let dlJsonButton = new sap.m.Button("dlJsonButton") \n| &&
     |                    dlJsonButton.setText("Download JSON") \n| &&
     |                    dlJsonButton.attachPress(function () \{ doDownload("json") \}) \n| &&
     |                    let dlExcelButton = new sap.m.Button("dlExcelButton") \n| &&
     |                    dlExcelButton.setText("Download Excel") \n| &&
     |                    dlExcelButton.attachPress(function () \{ doDownload("xlsx") \}) \n| &&
     | \n| &&
     |                    // ---------- Target table input ---------- \n| &&
     |                    let input = new sap.m.Input("tablename") \n| &&
     |                    input.placeAt("layout") \n| &&
     |                    input.setRequired(true) \n| &&
     |                    input.setWidth("600px") \n| &&
     |                    input.setPlaceholder("Target ABAP Table") \n| &&
     |                    input.setShowSuggestion(true) \n| &&
     |                    input.attachSuggest(function (oEvent)\{ \n| &&
     |                      jQuery.ajax(\{headers: \{ "sap-table-request": oEvent.getParameter("suggestValue") \n| &&
     |                          \}, \n| &&
     |                         error: function(oErr)\{ alert( JSON.stringify(oErr))\}, timeout: 30000, method:"GET",dataType: "json",success: function(myJSON) \{ \n| &&
     |                      let input = oCore.byId("tablename") \n| &&
     |                      input.destroySuggestionItems() \n| &&
     |                      for (var i = 0; i < myJSON.length; i++) \{ \n| &&
     |                          input.addSuggestionItem(new sap.ui.core.Item(\{ \n| &&
     |                              text: myJSON[i].TABLE_NAME  \n| &&
     |                          \})); \n| &&
     |                      \} \n| &&
     |                    \} \}) \n| &&
     |                    \}) \n| &&
     |                    line2.placeAt("layout") \n| &&
     |                    line3.placeAt("layout") \n| &&
     |                    line4.placeAt("layout") \n| &&
     | \n| &&
     |                    // ---------- Data upload options ---------- \n| &&
     |                    let groupDataOptions = new sap.m.RadioButtonGroup("grpDataOptions") \n| &&
     |                    let lblGroupDataOptions = new sap.m.Label("lblDataOptions") \n| &&
     |                    lblGroupDataOptions.setLabelFor(groupDataOptions) \n| &&
     |                    lblGroupDataOptions.setText("Data Upload Options") \n| &&
     |                    lblGroupDataOptions.placeAt("line3") \n| &&
     |                    groupDataOptions.placeAt("line4") \n| &&
     |                    rbAppend = new sap.m.RadioButton("rbAppend") \n| &&
     |                    rbReplace = new sap.m.RadioButton("rbReplace") \n| &&
     |                    rbModify = new sap.m.RadioButton("rbModify") \n| &&
     |                    rbAppend.setText("Append") \n| &&
     |                    rbReplace.setText("Replace") \n| &&
     |                    rbModify.setText("Modify") \n| &&
     |                    groupDataOptions.addButton(rbAppend) \n| &&
     |                    groupDataOptions.addButton(rbReplace) \n| &&
     |                    groupDataOptions.addButton(rbModify) \n| &&
     |                    rbAppend.setGroupName("grpDataOptions") \n| &&
     |                    rbReplace.setGroupName("grpDataOptions") \n| &&
     |                    rbModify.setGroupName("grpDataOptions") \n| &&
     | \n| &&
     |                    // ---------- File uploader ---------- \n| &&
     |                    sap.ui.getCore().loadLibrary("sap.ui.unified", \{ \n| &&
     |                        async: true \n| &&
     |                    \}).then(() => \{ \n| &&
     |                        var fileUploader = new sap.ui.unified.FileUploader( \n| &&
     |                            "fileToUpload") \n| &&
     |                        fileUploader.setFileType("json") \n| &&
     |                        fileUploader.setWidth("400px") \n| &&
     |                        let param = new sap.ui.unified.FileUploaderParameter("uploadParam") \n| &&
     |                        param.setName("tablename") \n| &&
     |                        fileUploader.addParameter(param) \n| &&
     |                        fileUploader.placeAt("line2") \n| &&
     |                        button.placeAt("line2") \n| &&
     |                        delButton.placeAt("line2") \n| &&
     |                        dlJsonButton.placeAt("line2") \n| &&
     |                        dlExcelButton.placeAt("line2") \n| &&
     |                        fileUploader.setPlaceholder( \n| &&
     |                            "Choose File for Upload...") \n| &&
     |                        fileUploader.attachUploadComplete(function (oEvent) \{ \n| &&
     |                           alert(oEvent.getParameters().response)  \n| &&
     |                       \})   \n| &&
     | \n| &&
     |                    \}) \n| &&
     |                \}) \n| &&
     |            \}) \n| &&
     |        \}) \n| &&
     |    </script> \n| &&
     |</head> \n| &&
     |<body class="sapUiBody"> \n| &&
     |    <div id="uiArea"></div> \n| &&
     |</body> \n| &&
     | \n| &&
     |</html> |.
  ENDMETHOD.
    METHOD get_col_letter.
    CONSTANTS letters TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.
    letter = COND string(
      WHEN idx <= 26
      THEN substring( val = letters off = idx - 1 len = 1 )
      ELSE substring( val = letters off = ( idx - 1 ) DIV 26 - 1 len = 1 ) &&
           substring( val = letters off = ( idx - 1 ) MOD 26 len = 1 ) ).
  ENDMETHOD.


  METHOD download_table.
    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.
    DATA dyn TYPE REF TO data.
    CLEAR: content, error.

    " ---- read all rows of the table ----
    TRY.
        CREATE DATA dyn TYPE TABLE OF (table_name).
        ASSIGN dyn->* TO <tab>.
        SELECT * FROM (table_name) INTO TABLE @<tab>.
      CATCH cx_root INTO DATA(lx_read).
        error = lx_read->get_text( ).
        RETURN.
    ENDTRY.

    " ---- JSON ----
    IF format = `json`.
      content = /ui2/cl_json=>serialize( data        = <tab>
                                         pretty_name = /ui2/cl_json=>pretty_mode-low_case ).
      RETURN.
    ENDIF.

    " ---- XLSX (returned base64 encoded) ----
    TRY.
        DATA(comps) = CAST cl_abap_structdescr(
                        CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data( <tab> )
                        )->get_table_line_type( ) )->get_components( ).

        DATA(xlsx)      = xco_cp_xlsx=>document->empty( )->write_access( ).
        DATA(worksheet) = xlsx->get_workbook( )->worksheet->at_position( 1 ).

        " header row = field names
        DATA col TYPE i.
        LOOP AT comps INTO DATA(comp).
          col = sy-tabix.
          worksheet->cursor(
            io_column = xco_cp_xlsx=>coordinate->for_alphabetic_value( get_col_letter( col ) )
            io_row    = xco_cp_xlsx=>coordinate->for_numeric_value( 1 )
            )->get_cell( )->value->write_from( CONV string( comp-name ) ).
        ENDLOOP.

        " data rows
        DATA row_no TYPE i VALUE 1.
        LOOP AT <tab> ASSIGNING FIELD-SYMBOL(<row>).
          row_no = row_no + 1.
          LOOP AT comps INTO comp.
            col = sy-tabix.
            ASSIGN COMPONENT comp-name OF STRUCTURE <row> TO FIELD-SYMBOL(<fld>).
            IF sy-subrc <> 0.
              CONTINUE.
            ENDIF.

            " leave empty cells blank, but always write numbers (0.00 stays 0.00)
            DATA(kind) = cl_abap_typedescr=>describe_by_data( <fld> )->type_kind.
            IF <fld> IS INITIAL
               AND kind <> cl_abap_typedescr=>typekind_packed
               AND kind <> cl_abap_typedescr=>typekind_int.
              CONTINUE.
            ENDIF.

            DATA(cell_value) = |{ <fld> }|.
            worksheet->cursor(
              io_column = xco_cp_xlsx=>coordinate->for_alphabetic_value( get_col_letter( col ) )
              io_row    = xco_cp_xlsx=>coordinate->for_numeric_value( row_no )
              )->get_cell( )->value->write_from( cell_value ).
          ENDLOOP.
        ENDLOOP.

        content = cl_web_http_utility=>encode_x_base64( xlsx->get_file_content( ) ).

      CATCH cx_root INTO DATA(lx_xlsx).
        error = lx_xlsx->get_text( ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
