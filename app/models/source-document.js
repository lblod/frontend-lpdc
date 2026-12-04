import Model, { attr, belongsTo, hasMany } from '@warp-drive/legacy/model';

export default class SourceDocumentModel extends Model {
  @attr uri;
  @attr title;
  @attr extractedHtml;

  @belongsTo('file', { async: true, inverse: null }) file;
  @hasMany('public-service', {
    async: true,
    inverse: 'sourceDocuments',
    as: 'source-document',
  })
  instances;

  // Besluit fields, empty for uploaded documents (needed here otherwise filtering/sorting is broken)
  @belongsTo('agenda-item-handling', { async: true, inverse: null })
  generatedBy;
  @belongsTo('governing-body', { async: true, inverse: null }) passedBy;
}
