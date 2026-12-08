@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Blinkit Export Header - Interface View'
define root view entity ZI_BLINKIT_HDR
  as select from zdb_zepto_hdr
  composition [0..*] of ZI_BLINKIT_ITEM as _Items
{
  key export_id   as ExportId,
      description as Description,

      @Semantics.largeObject: {
        mimeType: 'MimeType',
        fileName: 'FileName',
        contentDispositionPreference: #ATTACHMENT
      }
      attachment  as Attachment,

      @Semantics.mimeType: true
      mimetype    as MimeType,

      filename    as FileName,
      last_generated_at as LastGeneratedAt,

      _Items
}
where
  export_id = 'BLINKIT'
