@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit Export Header - Consumption View'
@Metadata.allowExtensions: true
define root view entity ZC_BLINKIT_HDR
  provider contract transactional_query
  as projection on ZI_BLINKIT_HDR
{
  key ExportId,
      Description,
      Attachment,
      MimeType,
      FileName,
      LastGeneratedAt,

      _Items : redirected to composition child ZC_BLINKIT_ITEM
}
