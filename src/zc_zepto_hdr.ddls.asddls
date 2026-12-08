@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Zepto Export Header - Consumption View'
@Metadata.allowExtensions: true
define root view entity ZC_ZEPTO_HDR
  provider contract transactional_query
  as projection on ZI_ZEPTO_HDR
{
  key ExportId,
      Description,
      Attachment,
      MimeType,
      FileName,
      LastGeneratedAt,

      _Items : redirected to composition child ZC_ZEPTO_ITEM
}
