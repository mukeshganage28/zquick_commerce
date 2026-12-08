@EndUserText.label: 'Zepto Sales Order Import Excel Output'
define abstract entity ZA_ZEPTO_EXCEL_OUT
{
  @Semantics.largeObject: {
    mimeType: 'MimeType',
    fileName: 'FileName',
    contentDispositionPreference: #ATTACHMENT
  }
  FileContent : abap.rawstring(0);

  @Semantics.mimeType: true
  MimeType    : abap.char(128);

  FileName    : abap.char(128);
}
