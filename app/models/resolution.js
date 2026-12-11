import { attr, hasMany } from '@warp-drive/legacy/model';
import SourceDocumentModel from './source-document';

export default class ResolutionModel extends SourceDocumentModel {
  @attr description;
  @attr motivation;
  @attr value;
  @attr language;
  @attr('date') publicationDate;
  @attr alternateLink;
  @hasMany('concept', { async: true, inverse: null }) types;
}
